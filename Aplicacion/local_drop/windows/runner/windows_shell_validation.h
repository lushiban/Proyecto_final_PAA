#ifndef RUNNER_WINDOWS_SHELL_VALIDATION_H_
#define RUNNER_WINDOWS_SHELL_VALIDATION_H_

#include <string>
#include <vector>

constexpr size_t kShellMaxMessageBytes = 65536;
constexpr size_t kShellMaxItems = 100;

inline bool SerializeShellPipeMessage(
    const std::vector<std::string>& paths,
    std::string& out_payload,
    size_t max_items = kShellMaxItems,
    size_t max_bytes = kShellMaxMessageBytes) {
  out_payload.clear();
  if (paths.empty()) {
    out_payload = "ACTIVATE\n";
    return true;
  }
  std::string buffer = "PATHS\n";
  size_t count = 0;
  for (const auto& path : paths) {
    if (count >= max_items) break;
    if (path.empty()) continue;
    for (unsigned char ch : path) {
      if (ch < 0x20 || ch == 0x7f) {
        return false;
      }
    }
    if (buffer.size() + path.size() + 1 > max_bytes) {
      return false;
    }
    buffer.append(path);
    buffer.push_back('\n');
    count++;
  }
  out_payload = std::move(buffer);
  return true;
}

inline bool ParseShellPipeMessage(
    const std::string& raw,
    std::vector<std::string>& out_paths,
    bool& out_activate_only,
    size_t max_items = kShellMaxItems,
    size_t max_bytes = kShellMaxMessageBytes) {
  out_paths.clear();
  out_activate_only = false;
  if (raw.empty() || raw.size() > max_bytes) {
    return false;
  }
  std::vector<std::string> lines;
  size_t start = 0;
  while (start < raw.size()) {
    size_t end = raw.find('\n', start);
    if (end == std::string::npos) end = raw.size();
    std::string line = raw.substr(start, end - start);
    if (!line.empty() && line.back() == '\r') {
      line.pop_back();
    }
    for (unsigned char ch : line) {
      if (ch < 0x20 || ch == 0x7f) {
        return false;
      }
    }
    lines.push_back(std::move(line));
    start = end + 1;
  }
  if (lines.empty()) return false;
  if (lines[0] == "ACTIVATE") {
    out_activate_only = true;
    return true;
  }
  if (lines[0] != "PATHS") {
    return false;
  }
  for (size_t i = 1; i < lines.size() && out_paths.size() < max_items; i++) {
    if (!lines[i].empty()) {
      out_paths.push_back(lines[i]);
    }
  }
  return true;
}

#endif  // RUNNER_WINDOWS_SHELL_VALIDATION_H_
