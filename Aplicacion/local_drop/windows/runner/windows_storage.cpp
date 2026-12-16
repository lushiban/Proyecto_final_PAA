#include "windows_storage.h"
#include "storage_crypto.h"
#include <flutter/standard_method_codec.h>

std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> RegisterWindowsStorage(flutter::BinaryMessenger* messenger) {
  using flutter::EncodableValue;
  using flutter::EncodableMap;
  auto channel = std::make_unique<flutter::MethodChannel<EncodableValue>>(messenger,
      "localdrop/storage", &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler([](const auto& call, auto result) {
    try {
      if (!call.arguments()) {
        result->Error("invalid_args", "Missing arguments");
        return;
      }
      const auto& arguments = std::get<EncodableMap>(*call.arguments());
      if (call.method_name() == "freeBytes") {
        const auto& path = std::get<std::string>(arguments.at(EncodableValue("path")));
        const int size = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path.data(), static_cast<int>(path.size()), nullptr, 0);
        if (!size || size > 32767) throw std::runtime_error("Invalid path");
        std::wstring wide(size, L'\0');
        MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path.data(), static_cast<int>(path.size()), wide.data(), size);
        ULARGE_INTEGER available{};
        if (!GetDiskFreeSpaceExW(wide.c_str(), &available, nullptr, nullptr)) throw std::runtime_error("Disk unavailable");
        result->Success(EncodableValue(static_cast<int64_t>(available.QuadPart)));
      } else if (call.method_name() == "seal" || call.method_name() == "open") {
        const auto& id = std::get<std::string>(arguments.at(EncodableValue("id")));
        const auto& bytes = std::get<std::vector<uint8_t>>(arguments.at(EncodableValue("data")));
        result->Success(EncodableValue(ProtectRecovery(id, bytes, call.method_name() == "seal")));
      } else result->NotImplemented();
    } catch (const std::exception&) {
      result->Error("secure_storage", "Protected storage is unavailable");
    }
  });
  return channel;
}
