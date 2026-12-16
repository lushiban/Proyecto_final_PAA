#include "windows_pairing.h"

#include <winsock2.h>
#include <ws2tcpip.h>
#include <iphlpapi.h>
#include <windows.h>
#include <dpapi.h>
#include <ncrypt.h>
#include <netlistmgr.h>
#include <objbase.h>
#include <wincrypt.h>
#include <wrl/client.h>

#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstring>
#include <memory>
#include <optional>
#include <stdexcept>
#include <vector>

namespace {

using Bytes = std::vector<uint8_t>;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Microsoft::WRL::ComPtr;

constexpr wchar_t kStore[] = L"Software\\LocalDrop\\Pairing";
constexpr wchar_t kIdentity[] = L"IdentityV1";
constexpr size_t kMaxIdentityBytes = 8192;
constexpr uint64_t kUnixEpochTicks = 116444736000000000ULL;
constexpr uint64_t kTicksPerDay = 864000000000ULL;

struct CngHandle {
  NCRYPT_HANDLE value = 0;
  ~CngHandle() { if (value) NCryptFreeObject(value); }
};

struct LocalBufferDeleter {
  void operator()(void* value) const { if (value) LocalFree(value); }
};

struct CertDeleter {
  void operator()(const CERT_CONTEXT* cert) const {
    if (cert) CertFreeCertificateContext(cert);
  }
};

struct Plaintext {
  DATA_BLOB blob = {};
  ~Plaintext() {
    if (blob.pbData) {
      SecureZeroMemory(blob.pbData, blob.cbData);
      LocalFree(blob.pbData);
    }
  }
};

using Certificate = std::unique_ptr<const CERT_CONTEXT, CertDeleter>;

void Require(bool ok) {
  if (!ok) throw std::runtime_error("Windows pairing operation failed");
}

FILETIME ToFileTime(uint64_t ticks) {
  return {static_cast<DWORD>(ticks), static_cast<DWORD>(ticks >> 32)};
}

uint64_t Ticks(FILETIME time) {
  return (static_cast<uint64_t>(time.dwHighDateTime) << 32) | time.dwLowDateTime;
}

Bytes Encode(LPCSTR format, const void* data) {
  DWORD size = 0;
  Require(CryptEncodeObject(X509_ASN_ENCODING, format, data, nullptr, &size));
  Bytes result(size);
  Require(CryptEncodeObject(X509_ASN_ENCODING, format, data, result.data(), &size));
  result.resize(size);
  return result;
}

std::optional<int64_t> CertificateExpiry(const Bytes& der, const Bytes& ipv4) {
  if (der.empty() || der.size() > kMaxIdentityBytes) return {};
  Certificate certificate(CertCreateCertificateContext(
      X509_ASN_ENCODING, der.data(), static_cast<DWORD>(der.size())));
  if (!certificate || CertVerifyTimeValidity(nullptr, certificate->pCertInfo)) return {};

  auto* info = certificate->pCertInfo;
  auto* san = CertFindExtension(szOID_SUBJECT_ALT_NAME2, info->cExtension, info->rgExtension);
  if (!san) return {};
  CERT_ALT_NAME_INFO* names = nullptr;
  DWORD size = 0;
  if (!CryptDecodeObjectEx(X509_ASN_ENCODING, X509_ALTERNATE_NAME,
                           san->Value.pbData, san->Value.cbData,
                           CRYPT_DECODE_ALLOC_FLAG, nullptr, &names, &size)) return {};
  std::unique_ptr<void, LocalBufferDeleter> storage(names);
  for (DWORD i = 0; i < names->cAltEntry; i++) {
    const auto& name = names->rgAltEntry[i];
    if (name.dwAltNameChoice == CERT_ALT_NAME_IP_ADDRESS &&
        name.IPAddress.cbData == ipv4.size() &&
        std::equal(ipv4.begin(), ipv4.end(), name.IPAddress.pbData)) {
      return static_cast<int64_t>((Ticks(info->NotAfter) - kUnixEpochTicks) / 10000);
    }
  }
  return {};
}

EncodableValue Identity(const Bytes& cert, Bytes key, int64_t expiry) {
  return EncodableValue(EncodableMap{
      {EncodableValue("certificate"), EncodableValue(cert)},
      {EncodableValue("privateKey"), EncodableValue(std::move(key))},
      {EncodableValue("expires"), EncodableValue(expiry)},
  });
}

std::optional<EncodableValue> ReadIdentity(const Bytes& ipv4) {
  std::array<uint8_t, kMaxIdentityBytes> stored = {};
  DWORD size = static_cast<DWORD>(stored.size());
  const auto read = RegGetValueW(HKEY_CURRENT_USER, kStore, kIdentity,
                                RRF_RT_REG_BINARY, nullptr, stored.data(), &size);
  if (read == ERROR_FILE_NOT_FOUND || read == ERROR_MORE_DATA ||
      read == ERROR_UNSUPPORTED_TYPE) return {};
  Require(read == ERROR_SUCCESS);
  DATA_BLOB input{size, stored.data()};
  Plaintext plaintext;
  if (!CryptUnprotectData(&input, nullptr, nullptr, nullptr, nullptr,
                          CRYPTPROTECT_UI_FORBIDDEN, &plaintext.blob)) return {};
  if (plaintext.blob.cbData < 4) return {};
  const auto* data = plaintext.blob.pbData;
  const size_t cert_size = (static_cast<size_t>(data[0]) << 8) | data[1];
  if (cert_size == 0 || cert_size + 2 >= plaintext.blob.cbData) return {};
  const Bytes cert(data + 2, data + 2 + cert_size);
  const auto expiry = CertificateExpiry(cert, ipv4);
  if (!expiry) return {};
  return Identity(cert, Bytes(data + 2 + cert_size, data + plaintext.blob.cbData), *expiry);
}

void SaveIdentity(const Bytes& certificate, const Bytes& key) {
  Require(certificate.size() + key.size() + 2 <= kMaxIdentityBytes);
  std::array<uint8_t, kMaxIdentityBytes> data = {};
  data[0] = static_cast<uint8_t>(certificate.size() >> 8);
  data[1] = static_cast<uint8_t>(certificate.size());
  std::copy(certificate.begin(), certificate.end(), data.begin() + 2);
  std::copy(key.begin(), key.end(), data.begin() + 2 + certificate.size());
  DATA_BLOB secret{static_cast<DWORD>(certificate.size() + key.size() + 2), data.data()};
  DATA_BLOB encrypted = {};
  const BOOL protected_ok = CryptProtectData(
      &secret, L"LocalDrop host identity", nullptr, nullptr, nullptr,
      CRYPTPROTECT_UI_FORBIDDEN, &encrypted);
  SecureZeroMemory(data.data(), data.size());
  std::unique_ptr<void, LocalBufferDeleter> protected_data(encrypted.pbData);
  Require(protected_ok && encrypted.cbData <= kMaxIdentityBytes);

  HKEY store = nullptr;
  Require(RegCreateKeyExW(HKEY_CURRENT_USER, kStore, 0, nullptr, REG_OPTION_NON_VOLATILE,
                         KEY_SET_VALUE, nullptr, &store, nullptr) == ERROR_SUCCESS);
  const auto saved = RegSetValueExW(store, kIdentity, 0, REG_BINARY,
                                   encrypted.pbData, encrypted.cbData);
  RegCloseKey(store);
  Require(saved == ERROR_SUCCESS);
}

EncodableValue ReadOrCreateIdentity(Bytes ipv4) {
  if (auto old = ReadIdentity(ipv4)) return std::move(*old);

  CngHandle provider;
  CngHandle key;
  Require(NCryptOpenStorageProvider(&provider.value, MS_KEY_STORAGE_PROVIDER, 0) == ERROR_SUCCESS);
  Require(NCryptCreatePersistedKey(provider.value, &key.value,
                                  NCRYPT_ECDSA_P256_ALGORITHM, nullptr, 0, 0) == ERROR_SUCCESS);
  DWORD export_policy = NCRYPT_ALLOW_EXPORT_FLAG | NCRYPT_ALLOW_PLAINTEXT_EXPORT_FLAG;
  Require(NCryptSetProperty(key.value, NCRYPT_EXPORT_POLICY_PROPERTY,
                            reinterpret_cast<PBYTE>(&export_policy), sizeof(export_policy),
                            0) == ERROR_SUCCESS);
  Require(NCryptFinalizeKey(key.value, 0) == ERROR_SUCCESS);

  std::array<uint8_t, 128> name_bytes{};
  DWORD name_size = static_cast<DWORD>(name_bytes.size());
  Require(CertStrToNameW(X509_ASN_ENCODING, L"CN=LocalDrop", CERT_X500_NAME_STR,
                        nullptr, name_bytes.data(), &name_size, nullptr));
  CERT_NAME_BLOB name{name_size, name_bytes.data()};
  CERT_ALT_NAME_ENTRY ip_name = {};
  ip_name.dwAltNameChoice = CERT_ALT_NAME_IP_ADDRESS;
  ip_name.IPAddress = {static_cast<DWORD>(ipv4.size()), ipv4.data()};
  CERT_ALT_NAME_INFO alt_names{1, &ip_name};
  auto san = Encode(X509_ALTERNATE_NAME, &alt_names);
  CERT_BASIC_CONSTRAINTS2_INFO constraints{};
  auto basic = Encode(X509_BASIC_CONSTRAINTS2, &constraints);
  LPSTR server_auth = const_cast<LPSTR>(szOID_PKIX_KP_SERVER_AUTH);
  CERT_ENHKEY_USAGE usage{1, &server_auth};
  auto eku = Encode(X509_ENHANCED_KEY_USAGE, &usage);
  BYTE digital_signature = CERT_DIGITAL_SIGNATURE_KEY_USAGE;
  CRYPT_BIT_BLOB key_usage{1, &digital_signature, 0};
  auto ku = Encode(X509_KEY_USAGE, &key_usage);
  CERT_EXTENSION entries[] = {
      {const_cast<LPSTR>(szOID_SUBJECT_ALT_NAME2), FALSE, {static_cast<DWORD>(san.size()), san.data()}},
      {const_cast<LPSTR>(szOID_BASIC_CONSTRAINTS2), TRUE, {static_cast<DWORD>(basic.size()), basic.data()}},
      {const_cast<LPSTR>(szOID_ENHANCED_KEY_USAGE), FALSE, {static_cast<DWORD>(eku.size()), eku.data()}},
      {const_cast<LPSTR>(szOID_KEY_USAGE), TRUE, {static_cast<DWORD>(ku.size()), ku.data()}},
  };
  CERT_EXTENSIONS extensions{ARRAYSIZE(entries), entries};
  CRYPT_ALGORITHM_IDENTIFIER algorithm{const_cast<LPSTR>(szOID_ECDSA_SHA256), {}};
  FILETIME now{};
  GetSystemTimeAsFileTime(&now);
  const FILETIME from = ToFileTime(Ticks(now) - 5 * 60 * 10000000ULL);
  const FILETIME until = ToFileTime(Ticks(now) + 30 * kTicksPerDay);
  SYSTEMTIME start{}, end{};
  Require(FileTimeToSystemTime(&from, &start) && FileTimeToSystemTime(&until, &end));
  Certificate cert(CertCreateSelfSignCertificate(
      key.value, &name, CERT_CREATE_SELFSIGN_NO_KEY_INFO, nullptr, &algorithm,
      &start, &end, &extensions));
  Require(cert != nullptr);

  DWORD key_size = 0;
  Require(NCryptExportKey(key.value, 0, NCRYPT_PKCS8_PRIVATE_KEY_BLOB,
                          nullptr, nullptr, 0, &key_size, 0) == ERROR_SUCCESS);
  Bytes private_key(key_size);
  if (NCryptExportKey(key.value, 0, NCRYPT_PKCS8_PRIVATE_KEY_BLOB, nullptr,
                      private_key.data(), key_size, &key_size, 0) != ERROR_SUCCESS) {
    SecureZeroMemory(private_key.data(), private_key.size());
    Require(false);
  }
  private_key.resize(key_size);
  const Bytes public_cert(cert->pbCertEncoded, cert->pbCertEncoded + cert->cbCertEncoded);
  const auto expiry = CertificateExpiry(public_cert, ipv4);
  try {
    Require(expiry.has_value());
    SaveIdentity(public_cert, private_key);
  } catch (...) {
    SecureZeroMemory(private_key.data(), private_key.size());
    throw;
  }
  return Identity(public_cert, std::move(private_key), *expiry);
}

std::optional<GUID> AdapterGuidForIpv4(const Bytes& ipv4) {
  if (ipv4.size() != 4) return {};
  ULONG length = 16 * 1024;
  std::vector<unsigned char> buffer(length);
  ULONG status = GetAdaptersAddresses(
      AF_INET,
      GAA_FLAG_SKIP_ANYCAST | GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER,
      nullptr,
      reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data()),
      &length);
  if (status == ERROR_BUFFER_OVERFLOW && length <= 1024 * 1024) {
    buffer.resize(length);
    status = GetAdaptersAddresses(
        AF_INET,
        GAA_FLAG_SKIP_ANYCAST | GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER,
        nullptr,
        reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data()),
        &length);
  }
  if (status != NO_ERROR) return {};
  for (auto* adapter = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data());
       adapter; adapter = adapter->Next) {
    if (adapter->OperStatus != IfOperStatusUp || !adapter->AdapterName) continue;
    for (auto* ip = adapter->FirstUnicastAddress; ip; ip = ip->Next) {
      if (ip->Address.lpSockaddr &&
          ip->Address.lpSockaddr->sa_family == AF_INET) {
        const auto* addr =
            reinterpret_cast<const sockaddr_in*>(ip->Address.lpSockaddr);
        const auto* bytes = reinterpret_cast<const uint8_t*>(&addr->sin_addr);
        if (std::equal(ipv4.begin(), ipv4.end(), bytes)) {
          const int wide_len = MultiByteToWideChar(
              CP_UTF8, 0, adapter->AdapterName, -1, nullptr, 0);
          if (wide_len <= 0) return {};
          std::wstring wide(static_cast<size_t>(wide_len), L'\0');
          MultiByteToWideChar(CP_UTF8, 0, adapter->AdapterName, -1,
                              wide.data(), wide_len);
          GUID guid{};
          if (SUCCEEDED(CLSIDFromString(wide.c_str(), &guid))) {
            return guid;
          }
          return {};
        }
      }
    }
  }
  return {};
}

Bytes ConnectedProfiles(const std::optional<Bytes>& target_ipv4) {
  ComPtr<INetworkListManager> manager;
  Require(SUCCEEDED(CoCreateInstance(CLSID_NetworkListManager, nullptr,
                                     CLSCTX_ALL, IID_PPV_ARGS(&manager))));
  std::vector<std::array<uint8_t, sizeof(GUID)>> profiles;
  if (target_ipv4.has_value()) {
    const auto adapter_guid = AdapterGuidForIpv4(*target_ipv4);
    if (!adapter_guid.has_value()) return {};
    ComPtr<IEnumNetworkConnections> connections;
    Require(SUCCEEDED(manager->GetNetworkConnections(&connections)));
    for (;;) {
      ComPtr<INetworkConnection> conn;
      const HRESULT next = connections->Next(1, &conn, nullptr);
      if (next == S_FALSE) break;
      Require(next == S_OK);
      GUID conn_adapter{};
      if (FAILED(conn->GetAdapterId(&conn_adapter)) ||
          !IsEqualGUID(conn_adapter, *adapter_guid)) {
        continue;
      }
      ComPtr<INetwork> network;
      if (FAILED(conn->GetNetwork(&network)) || !network) continue;
      GUID id{};
      if (FAILED(network->GetNetworkId(&id))) continue;
      std::array<uint8_t, sizeof(GUID)> bytes{};
      std::memcpy(bytes.data(), &id, bytes.size());
      profiles.push_back(bytes);
    }
  } else {
    ComPtr<IEnumNetworks> networks;
    Require(SUCCEEDED(manager->GetNetworks(NLM_ENUM_NETWORK_CONNECTED, &networks)));
    for (;;) {
      ComPtr<INetwork> network;
      const HRESULT next = networks->Next(1, &network, nullptr);
      if (next == S_FALSE) break;
      Require(next == S_OK);
      GUID id{};
      Require(SUCCEEDED(network->GetNetworkId(&id)));
      std::array<uint8_t, sizeof(GUID)> bytes{};
      std::memcpy(bytes.data(), &id, bytes.size());
      profiles.push_back(bytes);
    }
  }
  std::sort(profiles.begin(), profiles.end());
  profiles.erase(std::unique(profiles.begin(), profiles.end()), profiles.end());
  Bytes joined;
  for (const auto& profile : profiles) {
    joined.insert(joined.end(), profile.begin(), profile.end());
  }
  return joined;
}

}  // namespace

std::unique_ptr<flutter::MethodChannel<EncodableValue>>
RegisterWindowsPairing(flutter::BinaryMessenger* messenger) {
  auto channel = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "localdrop/windows_pairing",
      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([](const auto& call, auto result) {
    try {
      if (call.method_name() == "connectedProfiles") {
        std::optional<Bytes> ipv4;
        if (call.arguments()) {
          if (const auto* bytes = std::get_if<Bytes>(call.arguments())) {
            Require(bytes->size() == 4);
            ipv4 = *bytes;
          }
        }
        result->Success(EncodableValue(ConnectedProfiles(ipv4)));
      } else if (call.method_name() == "hostIdentity") {
        const auto* address = std::get_if<Bytes>(call.arguments());
        Require(address && address->size() == 4);
        result->Success(ReadOrCreateIdentity(*address));
      } else if (call.method_name() == "certificateExpiry") {
        const auto* args = std::get_if<flutter::EncodableList>(call.arguments());
        Require(args && args->size() == 2);
        const auto* ip = std::get_if<Bytes>(&(*args)[0]);
        const auto* cert = std::get_if<Bytes>(&(*args)[1]);
        Require(ip && ip->size() == 4 && cert);
        const auto expiry = CertificateExpiry(*cert, *ip);
        if (expiry) result->Success(EncodableValue(*expiry)); else result->Success();
      } else {
        result->NotImplemented();
      }
    } catch (const std::exception&) {
      // Never put material from the identity in a diagnostic or channel error.
      result->Error("windows_pairing", "Windows no pudo preparar el emparejamiento.");
    }
  });
  return channel;
}
