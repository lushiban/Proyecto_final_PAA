#include <winsock2.h>
#include <ws2tcpip.h>
#include <iphlpapi.h>
#include <windns.h>
#include "windows_discovery.h"
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <algorithm>
#include <mutex>
#include <string>
#include <vector>

namespace {
using Value = flutter::EncodableValue;
using Map = flutter::EncodableMap;
using Result = flutter::MethodResult<Value>;
constexpr UINT kComplete = WM_APP + 102;

// The callback owns a shared reference until the DNS operation completes.
// Neither the request nor its instance may be released while DNS uses them.
struct Registration {
  std::mutex mutex;
  HWND window = nullptr;
  bool closed = false, pending = false, removing = false, registered = false;
  DWORD status = ERROR_SUCCESS;
  DNS_SERVICE_REGISTER_REQUEST request{};
  DNS_SERVICE_CANCEL cancel{};
  ~Registration() {
    if (request.pServiceInstance) DnsServiceFreeInstance(request.pServiceInstance);
  }
};
void Remove(const std::shared_ptr<Registration>& registration);

void WINAPI Complete(DWORD status, PVOID context, PDNS_SERVICE_INSTANCE instance) {
  std::unique_ptr<std::shared_ptr<Registration>> owner(
      static_cast<std::shared_ptr<Registration>*>(context));
  auto registration = *owner;
  if (instance) DnsServiceFreeInstance(instance);
  bool remove = false;
  {
    std::lock_guard<std::mutex> lock(registration->mutex);
    registration->pending = false;
    registration->status = status;
    registration->registered = registration->removing
        ? status != ERROR_SUCCESS : status == ERROR_SUCCESS;
    // Closing during registration must not leave a late successful advert.
    remove = registration->closed && registration->registered && !registration->removing;
    if (!registration->closed) PostMessage(registration->window, kComplete, 0, 0);
  }
  if (remove) Remove(registration);
}

void Remove(const std::shared_ptr<Registration>& registration) {
  PVOID context;
  {
    std::lock_guard<std::mutex> lock(registration->mutex);
    registration->pending = true;
    registration->removing = true;
    context = new std::shared_ptr<Registration>(registration);
    registration->request.pQueryContext = context;
  }
  const DWORD status = DnsServiceDeRegister(&registration->request, nullptr);
  if (status != DNS_REQUEST_PENDING) Complete(status, context, nullptr);
}

bool ValidCaps(const std::string& caps) {
  if (caps.empty() || caps.size() > 256) return false;
  size_t start = 0;
  while (start <= caps.size()) {
    const size_t comma = caps.find(',', start);
    const std::string token = comma == std::string::npos
        ? caps.substr(start) : caps.substr(start, comma - start);
    if (token != "content50" && token != "events" && token != "receipts" &&
        token != "chunks2" && token != "recovery" && token != "queue100") {
      return false;
    }
    if (comma == std::string::npos) break;
    start = comma + 1;
  }
  return true;
}

std::string String(const Map& map, const char* key) {
  const auto it = map.find(Value(key));
  if (it == map.end()) return {};
  const auto value = std::get_if<std::string>(&it->second);
  return value ? *value : std::string();
}
std::wstring Wide(const std::string& value) {
  const int length = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
      value.data(), static_cast<int>(value.size()), nullptr, 0);
  if (!length) return {};
  std::wstring wide(length, L'\0');
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value.data(),
      static_cast<int>(value.size()), wide.data(), length);
  return wide;
}
ULONG InterfaceFor(IN_ADDR address) {
  ULONG length = 16 * 1024;
  std::vector<unsigned char> buffer(length);
  ULONG status = GetAdaptersAddresses(AF_INET, GAA_FLAG_SKIP_ANYCAST |
      GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER, nullptr,
      reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data()), &length);
  if (status == ERROR_BUFFER_OVERFLOW && length <= 1024 * 1024) {
    buffer.resize(length);
    status = GetAdaptersAddresses(AF_INET, GAA_FLAG_SKIP_ANYCAST |
        GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER, nullptr,
        reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data()), &length);
  }
  if (status != NO_ERROR) return 0;
  for (auto adapter = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data());
       adapter; adapter = adapter->Next) {
    if (adapter->OperStatus != IfOperStatusUp) continue;
    for (auto ip = adapter->FirstUnicastAddress; ip; ip = ip->Next) {
      if (ip->Address.lpSockaddr->sa_family == AF_INET &&
          reinterpret_cast<sockaddr_in*>(ip->Address.lpSockaddr)->sin_addr.S_un.S_addr == address.S_un.S_addr)
        return adapter->IfIndex;
    }
  }
  return 0;
}
}  // namespace

struct WindowsDiscovery::Impl {
  HWND window;
  flutter::MethodChannel<Value> channel;
  std::shared_ptr<Registration> registration;
  std::unique_ptr<Result> publish_result, withdraw_result;
  bool stopping = false;

  Impl(flutter::BinaryMessenger* messenger, HWND handle)
      : window(handle), channel(messenger, "localdrop/discovery",
          &flutter::StandardMethodCodec::GetInstance()) {
    channel.SetMethodCallHandler([this](const auto& call, auto result) {
      if (call.method_name() == "publish") Publish(call.arguments(), std::move(result));
      else if (call.method_name() == "withdraw") Withdraw(std::move(result));
      else result->NotImplemented();
    });
  }
  ~Impl() {
    channel.SetMethodCallHandler(nullptr);
    if (!registration) return;
    bool remove, cancel;
    {
      std::lock_guard<std::mutex> lock(registration->mutex);
      registration->closed = true;
      remove = !registration->pending && registration->registered;
      cancel = registration->pending && !registration->removing;
    }
    if (cancel) DnsServiceRegisterCancel(&registration->cancel);
    if (remove) Remove(registration);
  }
  void Publish(const Value* arguments, std::unique_ptr<Result> result) {
    if (registration) { result->Error("busy", "An announcement is already active"); return; }
    const auto map = arguments ? std::get_if<Map>(arguments) : nullptr;
    if (!map) { result->Error("invalid", "Invalid announcement"); return; }
    const auto ip = String(*map, "ip"), id = String(*map, "id"), name = String(*map, "name"), caps = String(*map, "caps");
    const auto it = map->find(Value("port"));
    const auto port = it == map->end() ? nullptr : std::get_if<int32_t>(&it->second);
    IN_ADDR address{};
    const auto wide_name = Wide(name), wide_caps = Wide(caps);
    if (!port || *port < 1 || *port > 65535 || InetPtonA(AF_INET, ip.c_str(), &address) != 1 ||
        address.S_un.S_un_b.s_b1 == 0 || address.S_un.S_un_b.s_b1 == 127 || address.S_un.S_un_b.s_b1 >= 224 ||
        id.size() != 32 || id.find_first_not_of("0123456789abcdef") != std::string::npos ||
        wide_name.empty() || wide_name.size() > 128 || name.size() > 240 ||
        std::any_of(wide_name.begin(), wide_name.end(), [](wchar_t c) { return c < 32 || c == 127; }) ||
        !ValidCaps(caps)) {
      result->Error("invalid", "Invalid announcement"); return;
    }
    const ULONG interface_index = InterfaceFor(address);
    if (!interface_index) { result->Error("network", "Selected interface is unavailable"); return; }
    const auto service = Wide("LocalDrop-" + id + "._localdrop._tcp.local");
    wchar_t computer_name[256]{};
    DWORD computer_len = sizeof(computer_name) / sizeof(computer_name[0]);
    const std::wstring host =
        (GetComputerNameExW(ComputerNameDnsHostname, computer_name, &computer_len) &&
         computer_len > 0)
            ? (std::wstring(computer_name, computer_len) + L".local")
            : Wide("localdrop-" + id + ".local");
    const auto wide_id = Wide(id);
    PCWSTR keys[] = {L"v", L"id", L"name", L"caps"};
    PCWSTR values[] = {L"2", wide_id.c_str(), wide_name.c_str(), wide_caps.c_str()};
    auto current = std::make_shared<Registration>();
    current->request.pServiceInstance = DnsServiceConstructInstance(service.c_str(), host.c_str(),
        &address.S_un.S_addr, nullptr, static_cast<WORD>(*port), 0, 0, 4, keys, values);
    if (!current->request.pServiceInstance) { result->Error("dns", "Could not create announcement"); return; }
    current->window = window;
    current->pending = true;
    current->request.Version = DNS_QUERY_REQUEST_VERSION1;
    current->request.InterfaceIndex = interface_index;
    current->request.pRegisterCompletionCallback = Complete;
    const auto context = new std::shared_ptr<Registration>(current);
    current->request.pQueryContext = context;
    current->request.unicastEnabled = FALSE;
    registration = current;
    stopping = false;
    publish_result = std::move(result);
    const DWORD status = DnsServiceRegister(&current->request, &current->cancel);
    if (status != DNS_REQUEST_PENDING) Complete(status, context, nullptr);
  }
  void Withdraw(std::unique_ptr<Result> result) {
    if (!registration) { result->Success(); return; }
    if (withdraw_result) { result->Error("busy", "Withdrawal is already in progress"); return; }
    stopping = true;
    withdraw_result = std::move(result);
    bool pending, cancel;
    {
      std::lock_guard<std::mutex> lock(registration->mutex);
      pending = registration->pending;
      cancel = pending && !registration->removing;
    }
    if (cancel) DnsServiceRegisterCancel(&registration->cancel);
    if (!pending) OnComplete();
  }
  void OnComplete() {
    if (!registration) return;
    DWORD status;
    bool registered, removing;
    {
      std::lock_guard<std::mutex> lock(registration->mutex);
      if (registration->pending) return;
      status = registration->status;
      registered = registration->registered;
      removing = registration->removing;
    }
    if (publish_result) {
      if (status == ERROR_SUCCESS && !stopping) publish_result->Success(Value(Map{{Value("published"), Value(true)}}));
      else publish_result->Error("dns", "Announcement unavailable");
      publish_result.reset();
    }
    if (stopping && registered && !removing) { Remove(registration); return; }
    if (withdraw_result) {
      if (!registered) withdraw_result->Success();
      else withdraw_result->Error("dns", "Announcement withdrawal failed");
      withdraw_result.reset();
    }
    if (!registered) registration.reset();
    else if (removing) { // Permit an explicit retry after a failed withdrawal.
      std::lock_guard<std::mutex> lock(registration->mutex);
      registration->removing = false;
    }
  }
};

WindowsDiscovery::WindowsDiscovery(flutter::BinaryMessenger* messenger, HWND window)
    : impl_(std::make_unique<Impl>(messenger, window)) {}
WindowsDiscovery::~WindowsDiscovery() = default;
bool WindowsDiscovery::HandleMessage(UINT message) {
  if (message != kComplete) return false;
  impl_->OnComplete();
  return true;
}
