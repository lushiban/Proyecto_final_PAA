#ifndef RUNNER_STORAGE_CRYPTO_H_
#define RUNNER_STORAGE_CRYPTO_H_
#include <windows.h>
#include <dpapi.h>
#include <string>
#include <vector>
#include <stdexcept>

inline std::vector<uint8_t> ProtectRecovery(const std::string& id,
    const std::vector<uint8_t>& data, bool seal) {
  if (id.size() != 32 || id.find_first_not_of("0123456789abcdef") != std::string::npos ||
      (seal ? data.size() != 32 : (data.size() < 32 || data.size() > 4096)))
    throw std::runtime_error("Invalid protected value");
  DATA_BLOB input{static_cast<DWORD>(data.size()), const_cast<BYTE*>(data.data())};
  const std::string binding = "LocalDrop.Recovery.v2:" + id;
  DATA_BLOB entropy{static_cast<DWORD>(binding.size()),
      reinterpret_cast<BYTE*>(const_cast<char*>(binding.data()))};
  DATA_BLOB output{};
  const BOOL ok = seal
      ? CryptProtectData(&input, nullptr, &entropy, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &output)
      : CryptUnprotectData(&input, nullptr, &entropy, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &output);
  if (!ok) throw std::runtime_error("Protected storage unavailable");
  std::vector<uint8_t> value(output.pbData, output.pbData + output.cbData);
  SecureZeroMemory(output.pbData, output.cbData);
  LocalFree(output.pbData);
  if (!seal && value.size() != 32) {
    SecureZeroMemory(value.data(), value.size());
    throw std::runtime_error("Invalid protected value");
  }
  return value;
}
#endif
