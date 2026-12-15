#include "storage_crypto.h"
#include <iostream>
int main() {
  const std::string id(32, 'a');
  const std::vector<uint8_t> plain(32, 42);
  auto sealed = ProtectRecovery(id, plain, true);
  if (sealed == plain || ProtectRecovery(id, sealed, false) != plain) return 1;
  bool rejected = false;
  try { ProtectRecovery(std::string(32, 'b'), sealed, false); }
  catch (const std::exception&) { rejected = true; }
  if (!rejected) return 2;
  sealed[sealed.size() / 2] ^= 1;
  rejected = false;
  try { ProtectRecovery(id, sealed, false); }
  catch (const std::exception&) { rejected = true; }
  if (!rejected) return 3;
  std::cout << "PASS: DPAPI roundtrip, operation binding and tamper rejection\n";
  return 0;
}
