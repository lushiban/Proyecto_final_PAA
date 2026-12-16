#ifndef RUNNER_WINDOWS_SHELL_INTEGRATION_H_
#define RUNNER_WINDOWS_SHELL_INTEGRATION_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <atomic>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

class SingleInstanceGuard {
 public:
  SingleInstanceGuard() = default;
  ~SingleInstanceGuard();
  SingleInstanceGuard(const SingleInstanceGuard&) = delete;
  SingleInstanceGuard& operator=(const SingleInstanceGuard&) = delete;

  /// Returns true if this process is the primary instance; false if the args
  /// were forwarded to an existing primary instance and this process should exit.
  bool AcquireOrForward(const std::vector<std::string>& args);

 private:
  HANDLE mutex_ = nullptr;
};

class WindowsShellIntegration {
 public:
  static constexpr UINT kPipeWakeMessage = WM_APP + 2;

  WindowsShellIntegration(
      flutter::BinaryMessenger* messenger,
      HWND hwnd,
      const std::vector<std::string>& initial_args);
  ~WindowsShellIntegration();

  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  void StartPipeServer();
  void StopPipeServer();
  void DrainPipeQueue();
  void EmitSelection(
      const std::string& origin,
      const std::vector<std::string>& paths,
      int overflow_count);

  HWND hwnd_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::atomic<bool> stopping_{false};
  HANDLE stop_event_ = nullptr;
  std::thread pipe_thread_;
  std::mutex queue_mutex_;
  std::vector<std::vector<std::string>> queued_batches_;
  std::mutex initial_mutex_;
  flutter::EncodableValue pending_initial_;
  bool has_pending_initial_ = false;
  int import_counter_ = 0;
};

#endif  // RUNNER_WINDOWS_SHELL_INTEGRATION_H_
