#include "windows_shell_integration.h"

#include <aclapi.h>
#include <flutter/standard_method_codec.h>
#include <sddl.h>
#include <shellapi.h>
#include <shlobj.h>

#include <algorithm>
#include <memory>

#include "windows_shell_validation.h"

namespace {

std::wstring Utf8ToWide(const std::string& input) {
  if (input.empty()) return std::wstring();
  int size = MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, input.data(), static_cast<int>(input.size()),
      nullptr, 0);
  if (size <= 0) return std::wstring();
  std::wstring output(size, L'\0');
  MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, input.data(), static_cast<int>(input.size()),
      output.data(), size);
  return output;
}

std::string WideToUtf8(const std::wstring& input) {
  if (input.empty()) return std::string();
  int size = WideCharToMultiByte(
      CP_UTF8, 0, input.data(), static_cast<int>(input.size()),
      nullptr, 0, nullptr, nullptr);
  if (size <= 0) return std::string();
  std::string output(size, '\0');
  WideCharToMultiByte(
      CP_UTF8, 0, input.data(), static_cast<int>(input.size()),
      output.data(), size, nullptr, nullptr);
  return output;
}

bool GetCurrentUserSid(std::vector<BYTE>& sid_buffer, std::wstring& sid_text) {
  HANDLE token = nullptr;
  if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) {
    return false;
  }
  DWORD len = 0;
  GetTokenInformation(token, TokenUser, nullptr, 0, &len);
  if (GetLastError() != ERROR_INSUFFICIENT_BUFFER || len == 0) {
    CloseHandle(token);
    return false;
  }
  std::vector<BYTE> token_info(len);
  if (!GetTokenInformation(token, TokenUser, token_info.data(), len, &len)) {
    CloseHandle(token);
    return false;
  }
  CloseHandle(token);

  auto* user = reinterpret_cast<TOKEN_USER*>(token_info.data());
  DWORD sid_len = GetLengthSid(user->User.Sid);
  sid_buffer.resize(sid_len);
  if (!CopySid(sid_len, sid_buffer.data(), user->User.Sid)) {
    return false;
  }
  LPWSTR raw_sid = nullptr;
  if (!ConvertSidToStringSidW(user->User.Sid, &raw_sid)) {
    return false;
  }
  sid_text = raw_sid;
  LocalFree(raw_sid);
  return true;
}

std::wstring SanitizeIdentifier(const std::wstring& sid) {
  std::wstring out;
  for (wchar_t ch : sid) {
    if ((ch >= L'0' && ch <= L'9') || (ch >= L'A' && ch <= L'Z') ||
        (ch >= L'a' && ch <= L'z') || ch == L'-' || ch == L'_') {
      out.push_back(ch);
    }
  }
  return out;
}

std::wstring MutexNameForUser(const std::wstring& sid_text) {
  return L"Local\\LocalDrop.SingleInstance." + SanitizeIdentifier(sid_text);
}

std::wstring PipeNameForUser(const std::wstring& sid_text) {
  return L"\\\\.\\pipe\\LocalDrop.Shell." + SanitizeIdentifier(sid_text);
}

struct UserOnlySecurity {
  SECURITY_ATTRIBUTES sa{};
  SECURITY_DESCRIPTOR sd{};
  PACL acl = nullptr;
  ~UserOnlySecurity() {
    if (acl) LocalFree(acl);
  }
};

bool BuildUserOnlySecurity(std::vector<BYTE>& sid_buffer, UserOnlySecurity& out) {
  if (!InitializeSecurityDescriptor(&out.sd, SECURITY_DESCRIPTOR_REVISION)) {
    return false;
  }
  EXPLICIT_ACCESSW ea{};
  ea.grfAccessPermissions = GENERIC_ALL;
  ea.grfAccessMode = SET_ACCESS;
  ea.grfInheritance = NO_INHERITANCE;
  ea.Trustee.TrusteeForm = TRUSTEE_IS_SID;
  ea.Trustee.TrusteeType = TRUSTEE_IS_USER;
  ea.Trustee.ptstrName = reinterpret_cast<LPWSTR>(sid_buffer.data());

  if (SetEntriesInAclW(1, &ea, nullptr, &out.acl) != ERROR_SUCCESS) {
    return false;
  }
  if (!SetSecurityDescriptorDacl(&out.sd, TRUE, out.acl, FALSE)) {
    return false;
  }
  out.sa.nLength = sizeof(SECURITY_ATTRIBUTES);
  out.sa.lpSecurityDescriptor = &out.sd;
  out.sa.bInheritHandle = FALSE;
  return true;
}

std::string FileNameFromWidePath(const std::wstring& path) {
  size_t pos = path.find_last_of(L"\\/");
  std::wstring base = (pos == std::wstring::npos) ? path : path.substr(pos + 1);
  return WideToUtf8(base);
}

flutter::EncodableMap ValidatePathItem(const std::string& raw_utf8, int index) {
  using flutter::EncodableMap;
  using flutter::EncodableValue;
  const std::string id = "win_" + std::to_string(index) + "_" +
      std::to_string(GetTickCount64());
  std::wstring wide = Utf8ToWide(raw_utf8);
  if (wide.empty()) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(raw_utf8)},
        {EncodableValue("name"), EncodableValue("archivo")},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("invalid_path")},
    };
  }
  DWORD full_len = GetFullPathNameW(wide.c_str(), 0, nullptr, nullptr);
  std::wstring canonical = wide;
  if (full_len > 0 && full_len <= 32767) {
    std::wstring buf(full_len, L'\0');
    DWORD written = GetFullPathNameW(wide.c_str(), full_len, buf.data(), nullptr);
    if (written > 0 && written < full_len) {
      buf.resize(written);
      canonical = std::move(buf);
    }
  }
  const std::string canonical_utf8 = WideToUtf8(canonical);
  const std::string base_name = FileNameFromWidePath(canonical);
  DWORD attrs = GetFileAttributesW(canonical.c_str());
  if (attrs == INVALID_FILE_ATTRIBUTES) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(canonical_utf8)},
        {EncodableValue("name"), EncodableValue(base_name)},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("provider_unavailable")},
    };
  }
  if ((attrs & FILE_ATTRIBUTE_DIRECTORY) != 0) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(canonical_utf8)},
        {EncodableValue("name"), EncodableValue(base_name)},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("directory_not_supported")},
    };
  }
  if ((attrs & FILE_ATTRIBUTE_REPARSE_POINT) != 0) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(canonical_utf8)},
        {EncodableValue("name"), EncodableValue(base_name)},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("link_not_supported")},
    };
  }
  constexpr DWORD kVirtualFlags = FILE_ATTRIBUTE_OFFLINE |
      FILE_ATTRIBUTE_RECALL_ON_OPEN | FILE_ATTRIBUTE_RECALL_ON_DATA_ACCESS;
  if ((attrs & kVirtualFlags) != 0) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(canonical_utf8)},
        {EncodableValue("name"), EncodableValue(base_name)},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("virtual_file_not_supported")},
    };
  }
  HANDLE h = CreateFileW(
      canonical.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE,
      nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (h == INVALID_HANDLE_VALUE) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(canonical_utf8)},
        {EncodableValue("name"), EncodableValue(base_name)},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("provider_unavailable")},
    };
  }
  DWORD file_type = GetFileType(h);
  LARGE_INTEGER file_size{};
  BOOL sized = GetFileSizeEx(h, &file_size);
  CloseHandle(h);
  if (file_type != FILE_TYPE_DISK || !sized || file_size.QuadPart < 0) {
    return EncodableMap{
        {EncodableValue("id"), EncodableValue(id)},
        {EncodableValue("reference"), EncodableValue(canonical_utf8)},
        {EncodableValue("name"), EncodableValue(base_name)},
        {EncodableValue("valid"), EncodableValue(false)},
        {EncodableValue("errorCode"), EncodableValue("virtual_file_not_supported")},
    };
  }
  return EncodableMap{
      {EncodableValue("id"), EncodableValue(id)},
      {EncodableValue("reference"), EncodableValue(canonical_utf8)},
      {EncodableValue("name"), EncodableValue(base_name)},
      {EncodableValue("size"), EncodableValue(static_cast<int64_t>(file_size.QuadPart))},
      {EncodableValue("valid"), EncodableValue(true)},
  };
}

std::wstring SendToShortcutPath() {
  wchar_t folder[MAX_PATH]{};
  if (FAILED(SHGetFolderPathW(nullptr, CSIDL_SENDTO, nullptr, 0, folder))) {
    return std::wstring();
  }
  return std::wstring(folder) + L"\\LocalDrop.lnk";
}

bool CreateSendToShortcut() {
  const std::wstring shortcut_path = SendToShortcutPath();
  if (shortcut_path.empty()) return false;
  wchar_t exe_path[MAX_PATH]{};
  DWORD len = GetModuleFileNameW(nullptr, exe_path, MAX_PATH);
  if (len == 0 || len >= MAX_PATH) return false;

  IShellLinkW* link = nullptr;
  HRESULT hr = CoCreateInstance(
      CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_IShellLinkW,
      reinterpret_cast<void**>(&link));
  if (FAILED(hr) || !link) return false;
  link->SetPath(exe_path);
  link->SetDescription(L"Enviar con LocalDrop");

  IPersistFile* persist = nullptr;
  hr = link->QueryInterface(IID_IPersistFile, reinterpret_cast<void**>(&persist));
  bool ok = false;
  if (SUCCEEDED(hr) && persist) {
    ok = SUCCEEDED(persist->Save(shortcut_path.c_str(), TRUE));
    persist->Release();
  }
  link->Release();
  return ok;
}

bool ShowFileInExplorer(const std::string& utf8_path) {
  std::wstring wide = Utf8ToWide(utf8_path);
  if (wide.empty()) return false;
  DWORD attrs = GetFileAttributesW(wide.c_str());
  if (attrs == INVALID_FILE_ATTRIBUTES || (attrs & FILE_ATTRIBUTE_DIRECTORY) != 0) {
    return false;
  }
  PIDLIST_ABSOLUTE pidl = ILCreateFromPathW(wide.c_str());
  if (!pidl) return false;
  HRESULT hr = SHOpenFolderAndSelectItems(pidl, 0, nullptr, 0);
  ILFree(pidl);
  return SUCCEEDED(hr);
}

}  // namespace

SingleInstanceGuard::~SingleInstanceGuard() {
  if (mutex_) {
    CloseHandle(mutex_);
    mutex_ = nullptr;
  }
}

bool SingleInstanceGuard::AcquireOrForward(const std::vector<std::string>& args) {
  std::vector<BYTE> sid_buffer;
  std::wstring sid_text;
  if (!GetCurrentUserSid(sid_buffer, sid_text)) {
    return true;
  }
  UserOnlySecurity security;
  LPSECURITY_ATTRIBUTES sa =
      BuildUserOnlySecurity(sid_buffer, security) ? &security.sa : nullptr;
  const std::wstring mutex_name = MutexNameForUser(sid_text);
  mutex_ = CreateMutexW(sa, FALSE, mutex_name.c_str());
  if (mutex_ && GetLastError() != ERROR_ALREADY_EXISTS) {
    return true;
  }
  if (mutex_) {
    CloseHandle(mutex_);
    mutex_ = nullptr;
  }

  std::string payload;
  if (!SerializeShellPipeMessage(args, payload)) {
    return false;
  }
  const std::wstring pipe_name = PipeNameForUser(sid_text);
  for (int attempt = 0; attempt < 5; attempt++) {
    WaitNamedPipeW(pipe_name.c_str(), 400);
    HANDLE pipe = CreateFileW(
        pipe_name.c_str(), GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, 0, nullptr);
    if (pipe != INVALID_HANDLE_VALUE) {
      DWORD written = 0;
      WriteFile(pipe, payload.data(), static_cast<DWORD>(payload.size()), &written, nullptr);
      FlushFileBuffers(pipe);
      CloseHandle(pipe);
      return false;
    }
    Sleep(100);
  }
  return false;
}

WindowsShellIntegration::WindowsShellIntegration(
    flutter::BinaryMessenger* messenger,
    HWND hwnd,
    const std::vector<std::string>& initial_args)
    : hwnd_(hwnd) {
  using flutter::EncodableValue;
  using flutter::EncodableMap;
  DragAcceptFiles(hwnd_, TRUE);
  stop_event_ = CreateEventW(nullptr, TRUE, FALSE, nullptr);

  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "localdrop/shell",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    try {
      if (call.method_name() == "takeInitialSelection") {
        std::lock_guard<std::mutex> lock(initial_mutex_);
        if (has_pending_initial_) {
          has_pending_initial_ = false;
          result->Success(pending_initial_);
          pending_initial_ = EncodableValue();
        } else {
          result->Success(EncodableValue());
        }
      } else if (call.method_name() == "showInExplorer") {
        const auto& args = std::get<EncodableMap>(*call.arguments());
        const auto& path = std::get<std::string>(args.at(EncodableValue("path")));
        result->Success(EncodableValue(ShowFileInExplorer(path)));
      } else if (call.method_name() == "registerSendTo") {
        result->Success(EncodableValue(CreateSendToShortcut()));
      } else if (call.method_name() == "unregisterSendTo") {
        const std::wstring shortcut = SendToShortcutPath();
        if (shortcut.empty()) {
          result->Success(EncodableValue(false));
        } else if (GetFileAttributesW(shortcut.c_str()) == INVALID_FILE_ATTRIBUTES) {
          result->Success(EncodableValue(true));
        } else {
          result->Success(EncodableValue(DeleteFileW(shortcut.c_str()) != 0));
        }
      } else if (call.method_name() == "isSendToRegistered") {
        const std::wstring shortcut = SendToShortcutPath();
        bool exists = !shortcut.empty() &&
            GetFileAttributesW(shortcut.c_str()) != INVALID_FILE_ATTRIBUTES;
        result->Success(EncodableValue(exists));
      } else {
        result->NotImplemented();
      }
    } catch (const std::exception&) {
      result->Error("shell_error", "No se pudo completar la acción del sistema.");
    }
  });

  if (!initial_args.empty()) {
    int overflow = initial_args.size() > kShellMaxItems
        ? static_cast<int>(initial_args.size() - kShellMaxItems)
        : 0;
    std::vector<std::string> capped(
        initial_args.begin(),
        initial_args.begin() + std::min(initial_args.size(), kShellMaxItems));
    EmitSelection("windowsSendTo", capped, overflow);
  }
  StartPipeServer();
}

WindowsShellIntegration::~WindowsShellIntegration() {
  StopPipeServer();
  if (channel_) {
    channel_->SetMethodCallHandler(nullptr);
  }
  if (stop_event_) {
    CloseHandle(stop_event_);
    stop_event_ = nullptr;
  }
}

void WindowsShellIntegration::StartPipeServer() {
  pipe_thread_ = std::thread([this]() {
    std::vector<BYTE> sid_buffer;
    std::wstring sid_text;
    if (!GetCurrentUserSid(sid_buffer, sid_text)) return;
    UserOnlySecurity security;
    if (!BuildUserOnlySecurity(sid_buffer, security)) return;
    const std::wstring pipe_name = PipeNameForUser(sid_text);

    while (!stopping_.load()) {
      HANDLE pipe = CreateNamedPipeW(
          pipe_name.c_str(),
          PIPE_ACCESS_INBOUND | FILE_FLAG_OVERLAPPED,
          PIPE_TYPE_MESSAGE | PIPE_READMODE_MESSAGE | PIPE_WAIT | PIPE_REJECT_REMOTE_CLIENTS,
          4,
          kShellMaxMessageBytes,
          kShellMaxMessageBytes,
          0,
          &security.sa);
      if (pipe == INVALID_HANDLE_VALUE) break;

      OVERLAPPED ov{};
      ov.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
      BOOL connected = ConnectNamedPipe(pipe, &ov);
      if (!connected) {
        DWORD err = GetLastError();
        if (err == ERROR_IO_PENDING) {
          HANDLE waits[2] = {stop_event_, ov.hEvent};
          DWORD wait_res = WaitForMultipleObjects(2, waits, FALSE, INFINITE);
          if (wait_res == WAIT_OBJECT_0) {
            CancelIo(pipe);
            CloseHandle(ov.hEvent);
            CloseHandle(pipe);
            break;
          }
          DWORD transferred = 0;
          connected = GetOverlappedResult(pipe, &ov, &transferred, FALSE);
        } else if (err == ERROR_PIPE_CONNECTED) {
          connected = TRUE;
        }
      }
      CloseHandle(ov.hEvent);

      if (connected && !stopping_.load()) {
        std::string raw;
        char buf[4096];
        DWORD read_bytes = 0;
        while (raw.size() <= kShellMaxMessageBytes) {
          if (!ReadFile(pipe, buf, sizeof(buf), &read_bytes, nullptr) || read_bytes == 0) {
            break;
          }
          raw.append(buf, read_bytes);
        }
        std::vector<std::string> paths;
        bool activate_only = false;
        if (ParseShellPipeMessage(raw, paths, activate_only)) {
          {
            std::lock_guard<std::mutex> lock(queue_mutex_);
            queued_batches_.push_back(std::move(paths));
          }
          PostMessageW(hwnd_, kPipeWakeMessage, 0, 0);
        }
      }
      DisconnectNamedPipe(pipe);
      CloseHandle(pipe);
    }
  });
}

void WindowsShellIntegration::StopPipeServer() {
  stopping_.store(true);
  if (stop_event_) SetEvent(stop_event_);
  if (pipe_thread_.joinable()) pipe_thread_.join();
}

void WindowsShellIntegration::DrainPipeQueue() {
  ShowWindow(hwnd_, SW_RESTORE);
  SetForegroundWindow(hwnd_);
  std::vector<std::vector<std::string>> batches;
  {
    std::lock_guard<std::mutex> lock(queue_mutex_);
    batches.swap(queued_batches_);
  }
  for (const auto& batch : batches) {
    if (!batch.empty()) {
      EmitSelection("windowsSendTo", batch, 0);
    }
  }
}

void WindowsShellIntegration::EmitSelection(
    const std::string& origin,
    const std::vector<std::string>& paths,
    int overflow_count) {
  using flutter::EncodableList;
  using flutter::EncodableMap;
  using flutter::EncodableValue;
  if (paths.empty()) return;
  import_counter_++;
  const std::string import_id = "win_" + std::to_string(GetCurrentProcessId()) +
      "_" + std::to_string(import_counter_);
  EncodableList items;
  for (size_t i = 0; i < paths.size() && i < kShellMaxItems; i++) {
    items.push_back(EncodableValue(ValidatePathItem(paths[i], static_cast<int>(i))));
  }
  EncodableMap payload{
      {EncodableValue("importId"), EncodableValue(import_id)},
      {EncodableValue("origin"), EncodableValue(origin)},
      {EncodableValue("overflowCount"), EncodableValue(overflow_count)},
      {EncodableValue("items"), EncodableValue(std::move(items))},
  };
  if (origin == "windowsSendTo" && import_counter_ == 1) {
    std::lock_guard<std::mutex> lock(initial_mutex_);
    pending_initial_ = EncodableValue(payload);
    has_pending_initial_ = true;
  }
  if (channel_) {
    channel_->InvokeMethod(
        "onIncomingSelection",
        std::make_unique<EncodableValue>(std::move(payload)));
  }
}

bool WindowsShellIntegration::HandleMessage(
    UINT message,
    WPARAM wparam,
    LPARAM lparam) {
  if (message == kPipeWakeMessage) {
    DrainPipeQueue();
    return true;
  }
  if (message == WM_DROPFILES) {
    HDROP hdrop = reinterpret_cast<HDROP>(wparam);
    UINT total = DragQueryFileW(hdrop, 0xFFFFFFFF, nullptr, 0);
    int overflow = total > kShellMaxItems ? static_cast<int>(total - kShellMaxItems) : 0;
    UINT capped = std::min<UINT>(total, static_cast<UINT>(kShellMaxItems));
    std::vector<std::string> paths;
    paths.reserve(capped);
    for (UINT i = 0; i < capped; i++) {
      UINT len = DragQueryFileW(hdrop, i, nullptr, 0);
      if (len > 0 && len < 32767) {
        std::wstring wide(len + 1, L'\0');
        UINT copied = DragQueryFileW(hdrop, i, wide.data(), len + 1);
        if (copied > 0) {
          wide.resize(copied);
          paths.push_back(WideToUtf8(wide));
        }
      }
    }
    DragFinish(hdrop);
    EmitSelection("windowsDrop", paths, overflow);
    return true;
  }
  return false;
}
