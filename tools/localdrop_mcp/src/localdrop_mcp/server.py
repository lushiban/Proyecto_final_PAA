"""Servidor MCP ``localdrop_diagnostics`` (transporte stdio, solo lectura).

Uso:

    python -m localdrop_mcp.server --fixture-root <DIRECTORIO_AUTORIZADO>

La raiz de fixtures es configuracion de confianza: no puede provenir de
ningun argumento de herramienta. El servidor no ejecuta comandos, no abre
sockets y no escribe archivos.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from mcp.server.mcpserver import MCPServer
from mcp.types import ToolAnnotations
from pydantic import StrictInt

from . import integrity, manifests, metrics, recovery
from .catalog import get_case, load_catalog
from .contracts import Code, Status, ToolResult, result
from .policy import (
    MAX_TOOL_OUTPUT_BYTES,
    PAGE_LIMIT_MAX,
    PolicyError,
    case_blob,
    case_file,
    read_bytes_limited,
    require_int,
    validate_id,
)

SERVER_NAME = "localdrop_diagnostics"
SERVER_VERSION = "1.0.0"
_READ_ONLY = ToolAnnotations(
    readOnlyHint=True,
    destructiveHint=False,
    idempotentHint=True,
    openWorldHint=False,
)


def _enforce_output_size(payload: ToolResult) -> None:
    encoded = payload.model_dump_json().encode("utf-8")
    if len(encoded) > MAX_TOOL_OUTPUT_BYTES:
        raise PolicyError(Code.LIMIT_EXCEEDED, "La respuesta supera el limite de 64 KiB.")


def _fail(tool: str, exc: PolicyError, case_id: str | None) -> ToolResult:
    status = Status.ERROR if exc.code in (Code.IO_ERROR, Code.TIMEOUT, Code.SNAPSHOT_CHANGED) else Status.FAIL
    if exc.code in (Code.FILE_NOT_FOUND, Code.MISSING_EVIDENCE):
        status = Status.INCONCLUSIVE
    return result(tool, status, exc.code, case_id=case_id, data={"reason": exc.message})


def build_server(fixture_root: Path) -> MCPServer:
    """Construye el servidor con el catalogo cargado en tiempo de arranque."""

    root = fixture_root.resolve(strict=True)
    catalog = load_catalog(root)

    server = MCPServer(
        name=SERVER_NAME,
        version=SERVER_VERSION,
        instructions=(
            "Diagnostico de solo lectura sobre fixtures sinteticos de LocalDrop. "
            "Nunca accede a archivos personales, secretos ni a la base SQLite real."
        ),
    )

    @server.tool(
        name="list_test_cases",
        description="Enumera los casos sinteticos registrados en el catalogo, con paginacion.",
        annotations=_READ_ONLY,
        structured_output=True,
    )
    def list_test_cases(limit: StrictInt = 20, offset: StrictInt = 0) -> ToolResult:
        tool = "list_test_cases"
        try:
            limit = require_int(limit, "limit", 1, PAGE_LIMIT_MAX)
            offset = require_int(offset, "offset", 0, 199)
            ordered = sorted(catalog.values(), key=lambda item: item.case_id)
            page = ordered[offset : offset + limit]
            payload = result(
                tool,
                Status.PASS,
                Code.OK,
                data={
                    "total": len(ordered),
                    "offset": offset,
                    "limit": limit,
                    "returned": len(page),
                    "cases": [item.as_dict() for item in page],
                },
            )
            _enforce_output_size(payload)
            return payload
        except PolicyError as exc:
            return _fail(tool, exc, None)

    @server.tool(
        name="validate_manifest",
        description="Valida la estructura y los limites del manifiesto de un caso sintetico.",
        annotations=_READ_ONLY,
        structured_output=True,
    )
    def validate_manifest(case_id: str) -> ToolResult:
        tool = "validate_manifest"
        try:
            case = get_case(catalog, case_id)
            raw = read_bytes_limited(case_file(root, case.case_id, "manifest.json"), 262_144)
            document = manifests.parse_manifest(raw)
            summary = manifests.validate_manifest(document, case.case_id)
            ok = summary["violation_count"] == 0
            payload = result(
                tool,
                Status.PASS if ok else Status.FAIL,
                Code.OK if ok else Code.INVALID_SCHEMA,
                case_id=case.case_id,
                data=summary,
            )
            _enforce_output_size(payload)
            return payload
        except PolicyError as exc:
            return _fail(tool, exc, case_id if isinstance(case_id, str) else None)

    @server.tool(
        name="verify_file_integrity",
        description="Compara el tamano y SHA-256 del original y del recibido de un fixture sintetico.",
        annotations=_READ_ONLY,
        structured_output=True,
    )
    def verify_file_integrity(case_id: str, file_id: str) -> ToolResult:
        tool = "verify_file_integrity"
        try:
            case = get_case(catalog, case_id)
            file_id = validate_id(file_id, "file_id")
            if file_id not in case.files:
                raise PolicyError(Code.FILE_NOT_FOUND, "El file_id no pertenece al caso.")
            original = integrity.hash_file(case_blob(root, case.case_id, "original", file_id))
            received = integrity.hash_file(case_blob(root, case.case_id, "received", file_id))
            match = (
                original["size_bytes"] == received["size_bytes"]
                and original["sha256"] == received["sha256"]
            )
            payload = result(
                tool,
                Status.PASS if match else Status.FAIL,
                Code.OK if match else Code.INTEGRITY_MISMATCH,
                case_id=case.case_id,
                data={
                    "file_id": file_id,
                    "expected_size_bytes": original["size_bytes"],
                    "received_size_bytes": received["size_bytes"],
                    "expected_sha256": original["sha256"],
                    "received_sha256": received["sha256"],
                    "match": match,
                    "hash_chunk_bytes": original["chunk_bytes"],
                    "original_hash_ms": original["duration_ms"],
                    "received_hash_ms": received["duration_ms"],
                },
            )
            _enforce_output_size(payload)
            return payload
        except PolicyError as exc:
            return _fail(tool, exc, case_id if isinstance(case_id, str) else None)

    @server.tool(
        name="inspect_recovery",
        description="Comprueba invariantes de reanudacion sobre una traza sintetica de recuperacion.",
        annotations=_READ_ONLY,
        structured_output=True,
    )
    def inspect_recovery(case_id: str, file_id: str) -> ToolResult:
        tool = "inspect_recovery"
        try:
            case = get_case(catalog, case_id)
            file_id = validate_id(file_id, "file_id")
            if file_id not in case.files:
                raise PolicyError(Code.FILE_NOT_FOUND, "El file_id no pertenece al caso.")
            raw = read_bytes_limited(case_file(root, case.case_id, "trace.json"), 8_388_608)
            document = recovery.parse_trace(raw)
            summary = recovery.inspect_trace(document, case.case_id, file_id)
            ok = summary["violation_count"] == 0
            payload = result(
                tool,
                Status.PASS if ok else Status.FAIL,
                Code.OK if ok else Code.INVARIANT_VIOLATION,
                case_id=case.case_id,
                data=summary,
            )
            _enforce_output_size(payload)
            return payload
        except PolicyError as exc:
            return _fail(tool, exc, case_id if isinstance(case_id, str) else None)

    @server.tool(
        name="summarize_metrics",
        description="Agrega mediciones exportadas de un caso sintetico sin inventar valores.",
        annotations=_READ_ONLY,
        structured_output=True,
    )
    def summarize_metrics(case_id: str) -> ToolResult:
        tool = "summarize_metrics"
        try:
            case = get_case(catalog, case_id)
            raw = read_bytes_limited(case_file(root, case.case_id, "metrics.json"), 2_097_152)
            document = metrics.parse_metrics(raw)
            summary = metrics.summarize(document, case.case_id)
            ok = summary["violation_count"] == 0
            payload = result(
                tool,
                Status.PASS if ok else Status.FAIL,
                Code.OK if ok else Code.INVALID_SCHEMA,
                case_id=case.case_id,
                data=summary,
                limitations=[
                    "La velocidad refleja bytes de contenido entre duracion medida; no es un benchmark de red.",
                ],
            )
            _enforce_output_size(payload)
            return payload
        except PolicyError as exc:
            return _fail(tool, exc, case_id if isinstance(case_id, str) else None)

    return server


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="localdrop-mcp",
        description="Servidor MCP de diagnostico de solo lectura para fixtures sinteticos de LocalDrop.",
    )
    parser.add_argument("--fixture-root", required=True, help="Directorio autorizado de fixtures (configuracion de confianza).")
    args = parser.parse_args(argv)

    root = Path(args.fixture_root)
    if not root.is_dir():
        print("error: --fixture-root debe ser un directorio existente.", file=sys.stderr)
        return 2
    try:
        server = build_server(root)
    except PolicyError as exc:
        print(f"error: {exc.code.value}: {exc.message}", file=sys.stderr)
        return 2
    server.run(transport="stdio")
    return 0


if __name__ == "__main__":  # pragma: no cover
    raise SystemExit(main())
