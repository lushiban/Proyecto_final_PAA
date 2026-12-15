"""Sesion MCP real por stdio contra localdrop_diagnostics.

Lanza el servidor como subproceso y habla el protocolo con el cliente
oficial del SDK (no llama funciones Python directamente). Registra un
transcrito JSON con:

1. initialize (handshake + serverInfo + capacidades),
2. tools/list,
3. invocaciones reales de las cinco herramientas,
4. verificacion del sobre estructurado,
5. rechazos (caso inexistente, traversal, tipo invalido, herramienta
   inexistente).

Uso:

    python scripts/mcp_client_probe.py --fixture-root fixtures --output evidence/sesion.json
"""

from __future__ import annotations

import argparse
import asyncio
import hashlib
import json
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from mcp import ClientSession
from mcp.client.stdio import StdioServerParameters, stdio_client
from mcp.shared.exceptions import MCPError

ENVELOPE_KEYS = {"schema_version", "tool", "case_id", "status", "code", "data", "limitations"}
VALID_STATUS = {"PASS", "FAIL", "INCONCLUSIVE", "ERROR"}


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds")


def _payload(result: Any) -> tuple[dict | None, str]:
    """Extrae el sobre estructurado y comprueba que el texto coincide."""

    structured = getattr(result, "structured_content", None) or getattr(result, "structuredContent", None)
    text_blocks = [block for block in (getattr(result, "content", None) or []) if getattr(block, "type", "") == "text"]
    text_payload = None
    if text_blocks:
        try:
            text_payload = json.loads(text_blocks[0].text)
        except json.JSONDecodeError:
            text_payload = None
    if structured is not None and text_payload is not None and structured != text_payload:
        return structured, "MISMATCH_TEXTO_VS_ESTRUCTURADO"
    return structured, "OK"


def _check_envelope(name: str, payload: dict | None, expected_code: str | None) -> list[str]:
    problems: list[str] = []
    if payload is None:
        return ["sin sobre estructurado"]
    if set(payload) != ENVELOPE_KEYS:
        problems.append(f"claves del sobre inesperadas: {sorted(set(payload) ^ ENVELOPE_KEYS)}")
    if payload.get("schema_version") != "1.0":
        problems.append("schema_version distinto de 1.0")
    if payload.get("tool") != name:
        problems.append("el campo tool no coincide con la herramienta invocada")
    if payload.get("status") not in VALID_STATUS:
        problems.append("status fuera de PASS/FAIL/INCONCLUSIVE/ERROR")
    if expected_code is not None and payload.get("code") != expected_code:
        problems.append(f"code esperado {expected_code}, obtenido {payload.get('code')}")
    if not isinstance(payload.get("limitations"), list) or not payload["limitations"]:
        problems.append("limitations vacio")
    return problems


async def run(fixture_root: Path, output: Path) -> int:
    project = Path(__file__).resolve().parents[1]
    params = StdioServerParameters(
        command=sys.executable,
        args=["-B", "-m", "localdrop_mcp.server", "--fixture-root", str(fixture_root.resolve())],
        env={"PYTHONPATH": str(project / "src")},
        cwd=str(project),
    )

    transcript: dict[str, Any] = {
        "kind": "localdrop_mcp_protocol_session",
        "started_at": _now(),
        "client": f"mcp SDK {_sdk_version()} ClientSession",
        "transport": "stdio",
        "command": {"executable": Path(sys.executable).name, "transport": "stdio", "module": "localdrop_mcp.server"},
        "steps": [],
        "checks": [],
    }
    failures = 0

    def record(step: str, **data: Any) -> None:
        transcript["steps"].append({"at": _now(), "step": step, **data})

    def check(label: str, problems: list[str]) -> None:
        nonlocal failures
        ok = not problems
        if not ok:
            failures += 1
        transcript["checks"].append({"check": label, "ok": ok, "problems": problems})

    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            started = time.perf_counter()
            init = await session.initialize()
            record(
                "initialize",
                elapsed_ms=round((time.perf_counter() - started) * 1000, 3),
                protocol_version=init.protocol_version,
                server_info={"name": init.server_info.name, "version": init.server_info.version},
                capabilities=sorted(k for k in init.capabilities.model_dump(exclude_none=True)),
            )
            check("initialize devuelve serverInfo", [] if init.server_info.name == "localdrop_diagnostics" else ["nombre inesperado"])

            listing = await session.list_tools()
            names = [tool.name for tool in listing.tools]
            record(
                "tools/list",
                tools=[
                    {"name": t.name, "title": t.title, "readOnlyHint": getattr(t.annotations, "read_only_hint", None)}
                    for t in listing.tools
                ],
            )
            expected = ["list_test_cases", "validate_manifest", "verify_file_integrity", "inspect_recovery", "summarize_metrics"]
            check("tools/list expone las cinco herramientas", [] if sorted(names) == sorted(expected) else [f"obtenido {names}"])
            check(
                "todas las herramientas son de solo lectura",
                [t.name for t in listing.tools if not getattr(t.annotations, "read_only_hint", False)],
            )

            valid_calls = [
                ("list_test_cases", {"limit": 10}, "PASS", "OK"),
                ("validate_manifest", {"case_id": "integridad_ok"}, "PASS", "OK"),
                ("validate_manifest", {"case_id": "manifest_invalido"}, "FAIL", "INVALID_SCHEMA"),
                ("verify_file_integrity", {"case_id": "integridad_ok", "file_id": "file_01"}, "PASS", "OK"),
                ("verify_file_integrity", {"case_id": "integridad_fail", "file_id": "file_01"}, "FAIL", "INTEGRITY_MISMATCH"),
                ("inspect_recovery", {"case_id": "recuperacion_500", "file_id": "file_01"}, "PASS", "OK"),
                ("inspect_recovery", {"case_id": "recuperacion_invalida", "file_id": "file_01"}, "FAIL", "INVARIANT_VIOLATION"),
                ("summarize_metrics", {"case_id": "metricas_demo"}, "PASS", "OK"),
                ("validate_manifest", {"case_id": "v2_integridad_bloques"}, "PASS", "OK"),
                ("verify_file_integrity", {"case_id": "v2_integridad_bloques", "file_id": "file_01"}, "PASS", "OK"),
                ("inspect_recovery", {"case_id": "v2_recuperacion_pausa", "file_id": "file_01"}, "PASS", "OK"),
                ("summarize_metrics", {"case_id": "v2_metricas_bloques"}, "PASS", "OK"),
            ]
            for name, arguments, status, code in valid_calls:
                started = time.perf_counter()
                result = await session.call_tool(name, arguments)
                elapsed = round((time.perf_counter() - started) * 1000, 3)
                payload, text_state = _payload(result)
                record(
                    "tools/call",
                    tool=name,
                    arguments=arguments,
                    is_error=result.is_error,
                    elapsed_ms=elapsed,
                    result=payload,
                )
                problems = _check_envelope(name, payload, code)
                if text_state != "OK":
                    problems.append(text_state)
                if payload and payload.get("status") != status:
                    problems.append(f"status esperado {status}, obtenido {payload.get('status')}")
                check(f"{name} con {arguments}", problems)

            # Verificacion independiente: el cliente calcula el SHA-256 leyendo
            # el fixture por su cuenta y lo compara con lo que devolvio MCP.
            independent = {}
            for label, case, subdir in (
                ("original", "integridad_ok", "original"),
                ("received", "integridad_ok", "received"),
            ):
                path = fixture_root.resolve() / "cases" / case / subdir / "file_01"
                digest = hashlib.sha256()
                with open(path, "rb") as handle:
                    for chunk in iter(lambda: handle.read(65536), b""):
                        digest.update(chunk)
                independent[label] = {"size_bytes": path.stat().st_size, "sha256": digest.hexdigest()}
            record("verificacion_independiente", archivos=independent)
            integrity = next(
                step["result"]
                for step in transcript["steps"]
                if step["step"] == "tools/call"
                and step["tool"] == "verify_file_integrity"
                and step["arguments"].get("case_id") == "integridad_ok"
            )
            problems = []
            if integrity["data"].get("expected_sha256") != independent["original"]["sha256"]:
                problems.append("sha256 original devuelto por MCP no coincide con hash local")
            if integrity["data"].get("received_sha256") != independent["received"]["sha256"]:
                problems.append("sha256 recibido devuelto por MCP no coincide con hash local")
            if integrity["data"].get("expected_size_bytes") != independent["original"]["size_bytes"]:
                problems.append("tamano original devuelto por MCP no coincide")
            if integrity["data"].get("received_size_bytes") != independent["received"]["size_bytes"]:
                problems.append("tamano recibido devuelto por MCP no coincide")
            check("verificacion independiente de sha256 y tamano", problems)

            # Rechazos: el servidor debe negar y no filtrar rutas ni contenido.
            rejections = [
                ("validate_manifest", {"case_id": "no_existe"}, "CASE_NOT_FOUND"),
                ("validate_manifest", {"case_id": "../secreto"}, "INVALID_ARGUMENT"),
                ("verify_file_integrity", {"case_id": "integridad_ok", "file_id": "../../catalog"}, "INVALID_ARGUMENT"),
                ("list_test_cases", {"limit": 51}, "INVALID_ARGUMENT"),
                ("verify_file_integrity", {"case_id": "integridad_ok"}, None),
                ("no_such_tool", {}, None),
            ]
            for name, arguments, code in rejections:
                started = time.perf_counter()
                try:
                    result = await session.call_tool(name, arguments)
                    payload, _ = _payload(result)
                    record(
                        "tools/call_rejected",
                        tool=name,
                        arguments=arguments,
                        elapsed_ms=round((time.perf_counter() - started) * 1000, 3),
                        is_error=result.is_error,
                        result=payload,
                    )
                    if code is None:
                        # Casos que el SDK rechaza antes de llegar a la herramienta.
                        if result.is_error and payload is None:
                            check(f"rechazo de {name} {arguments}", [])
                        else:
                            check(f"rechazo de {name} {arguments}", ["se esperaba rechazo en el protocolo y hubo respuesta aplicativa"])
                        continue
                    problems = _check_envelope(name, payload, code)
                    check(f"rechazo de {name} {arguments}", problems)
                except MCPError as exc:
                    record(
                        "tools/call_rejected",
                        tool=name,
                        arguments=arguments,
                        protocol_error=type(exc).__name__,
                        error_code=exc.error.code,
                    )
                    check(f"rechazo de {name} {arguments}", ["respuesta de protocolo inesperada"])

            for arguments in ({"limit": True}, {"offset": False}, {"limit": "1"}, {"limit": 1.0}):
                response = await session.call_tool("list_test_cases", arguments)
                payload, _ = _payload(response)
                record("validacion_estricta", tool="list_test_cases", arguments=arguments,
                       is_error=response.is_error, result=payload)
                problems = [] if response.is_error and payload is None else ["el SDK acepto un valor no entero"]
                check(f"paginacion estricta {arguments}", problems)

    transcript["finished_at"] = _now()
    transcript["failed_checks"] = failures
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(transcript, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"transcrito: {output}")
    print(f"comprobaciones: {len(transcript['checks'])}, fallidas: {failures}")
    for item in transcript["checks"]:
        mark = "OK " if item["ok"] else "FAIL"
        print(f"  [{mark}] {item['check']}" + ("" if item["ok"] else f" -> {item['problems']}"))
    return 0 if failures == 0 else 1


def _sdk_version() -> str:
    try:
        from importlib.metadata import version

        return version("mcp")
    except Exception:  # pragma: no cover
        return "desconocida"


def main() -> int:
    parser = argparse.ArgumentParser(description="Sesion MCP real por stdio contra localdrop_diagnostics.")
    parser.add_argument("--fixture-root", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()
    return asyncio.run(run(Path(args.fixture_root), Path(args.output)))


if __name__ == "__main__":
    raise SystemExit(main())
