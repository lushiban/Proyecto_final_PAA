"""Read-only LocalDrop diagnostic MCP server for synthetic fixtures."""
import hashlib
import re
from pathlib import Path

from mcp.server import MCPServer
from mcp.types import ToolAnnotations

REPO = Path(__file__).resolve().parents[2]
FIXTURE_ROOT = REPO / "evidencias" / "mcp" / "fixtures"
CASES = {"demo": "demo.txt"}
MAX_BYTES = 50 * 1024 * 1024
mcp = MCPServer("localdrop_diagnostics", version="0.1.0")


@mcp.tool(annotations=ToolAnnotations(read_only_hint=True, open_world_hint=False))
def verify_file_integrity(case_id: str, expected_sha256: str) -> dict:
    """Compare SHA-256 of an allowlisted synthetic case with an expected digest."""
    if case_id not in CASES or not re.fullmatch(r"[0-9a-f]{64}", expected_sha256):
        return {"status": "ERROR", "reason": "Unknown case or invalid SHA-256"}
    root = FIXTURE_ROOT.resolve(strict=True)
    fixture = FIXTURE_ROOT / CASES[case_id]
    if fixture.is_symlink() or not fixture.is_file():
        return {"status": "ERROR", "reason": "Fixture unavailable"}
    resolved = fixture.resolve(strict=True)
    if resolved.parent != root:
        return {"status": "ERROR", "reason": "Fixture outside allowlist"}
    size = resolved.stat().st_size
    if size > MAX_BYTES:
        return {"status": "ERROR", "reason": "Fixture too large"}
    digest = hashlib.sha256()
    with resolved.open("rb") as source:
        while chunk := source.read(1024 * 1024):
            digest.update(chunk)
    actual = digest.hexdigest()
    return {"case_id": case_id, "size": size, "sha256": actual,
            "status": "PASS" if actual == expected_sha256 else "FAIL"}


if __name__ == "__main__":
    mcp.run()
