#include "windows_shell_validation.h"

#include <iostream>
#include <string>
#include <vector>

int main() {
  std::string payload;
  std::vector<std::string> out;
  bool activate = false;

  // Empty args serialize as ACTIVATE signal.
  if (!SerializeShellPipeMessage({}, payload)) return 1;
  if (!ParseShellPipeMessage(payload, out, activate) || !activate || !out.empty()) {
    return 2;
  }

  // Unicode & spaces paths round-trip cleanly.
  const std::vector<std::string> paths = {
      "C:\\Users\\Test\\Mi Archivo (1).txt",
      "D:\\Datos\\informe-ñá€-2026.pdf",
  };
  if (!SerializeShellPipeMessage(paths, payload)) return 3;
  if (!ParseShellPipeMessage(payload, out, activate) || activate || out != paths) {
    return 4;
  }

  // Oversized message rejected.
  const std::string huge(kShellMaxMessageBytes + 1, 'a');
  if (ParseShellPipeMessage("PATHS\n" + huge, out, activate)) return 5;

  // Control characters rejected.
  if (ParseShellPipeMessage("PATHS\nC:\\bad\x07path.txt\n", out, activate)) return 6;

  // Cap at 100 items.
  std::vector<std::string> many(120, "C:\\temp\\item.bin");
  if (!SerializeShellPipeMessage(many, payload)) return 7;
  if (!ParseShellPipeMessage(payload, out, activate) || out.size() != kShellMaxItems) {
    return 8;
  }

  std::cout << "PASS: Windows shell pipe message serialization, bounds and control validation\n";
  return 0;
}
