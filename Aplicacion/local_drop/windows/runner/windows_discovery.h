#ifndef RUNNER_WINDOWS_DISCOVERY_H_
#define RUNNER_WINDOWS_DISCOVERY_H_
#include <windows.h>
#include <flutter/binary_messenger.h>
#include <memory>

class WindowsDiscovery {
 public:
  WindowsDiscovery(flutter::BinaryMessenger* messenger, HWND window);
  ~WindowsDiscovery();
  bool HandleMessage(UINT message);
 private:
  struct Impl;
  std::unique_ptr<Impl> impl_;
};
#endif
