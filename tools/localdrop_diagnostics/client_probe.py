"""Real stdio MCP client probe; prints sanitized protocol evidence."""
import asyncio
import hashlib
import json
import sys
from pathlib import Path

from mcp import Client, StdioServerParameters

HERE = Path(__file__).resolve().parent
FIXTURE = HERE.parents[1] / "evidencias" / "mcp" / "fixtures" / "demo.txt"


async def main() -> None:
    expected = hashlib.sha256(FIXTURE.read_bytes()).hexdigest()
    params = StdioServerParameters(command=sys.executable, args=[str(HERE / "server.py")])
    async with Client(params) as client:
        print(f"initialize: {client.server_info.name} {client.protocol_version}")
        tools = await client.list_tools()
        print("tools/list:", [tool.name for tool in tools.tools])
        assert [tool.name for tool in tools.tools] == ["verify_file_integrity"]
        for label, arguments, required_status in (
            ("positive", {"case_id": "demo", "expected_sha256": expected}, "PASS"),
            ("mismatch", {"case_id": "demo", "expected_sha256": "0" * 64}, "FAIL"),
            ("unknown", {"case_id": "../demo", "expected_sha256": expected}, "ERROR"),
        ):
            result = await client.call_tool("verify_file_integrity", arguments)
            assert not result.is_error and len(result.content) == 1
            payload = json.loads(result.content[0].text)
            assert payload["status"] == required_status
            print(f"tools/call {label}: {payload}")


if __name__ == "__main__":
    asyncio.run(main())
