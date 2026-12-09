"""Validacion estructural de manifiestos de transferencia.

El manifiesto describe de forma canonica el contenido de un envio:

    {case_id, block_size_bytes, files: [{file_id, size_bytes, sha256, blocks}]}

Se valida contra los limites ratificados en ``docs/mcp.md`` seccion 5. La
herramienta no confia en los datos: cualquier desviacion se registra como
violacion y el resultado global pasa a ``FAIL``.
"""

from __future__ import annotations

import json
import re
from typing import Any

from .contracts import Code
from .policy import (
    BLOCK_SIZE,
    MAX_FILE_BYTES,
    MAX_FILES_PER_MANIFEST,
    MAX_JSON_DEPTH,
    MAX_MANIFEST_BYTES,
    MAX_TOTAL_BYTES,
    PolicyError,
    validate_id,
)

_SHA256_RE = re.compile(r"\A[0-9a-f]{64}\Z")
_FILE_KEYS = frozenset({"file_id", "size_bytes", "sha256", "blocks"})
_BLOCK_KEYS = frozenset({"index", "offset", "length", "sha256"})
_TOP_KEYS = frozenset({"case_id", "block_size_bytes", "files"})


def blocks_for_size(size_bytes: int, block_size: int = BLOCK_SIZE) -> int:
    """Numero canonico de bloques: ``ceil(N/B)`` con ``N=0 -> 0``."""

    if size_bytes <= 0:
        return 0
    return (size_bytes + block_size - 1) // block_size


def _reject_duplicate_keys(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    seen: dict[str, Any] = {}
    for key, value in pairs:
        if key in seen:
            raise PolicyError(Code.INVALID_SCHEMA, f"Clave JSON duplicada: {key}.")
        seen[key] = value
    return seen


def _reject_constant(value: str) -> Any:
    raise PolicyError(Code.INVALID_SCHEMA, f"Constante JSON no permitida: {value}.")


def _depth(value: Any, level: int = 0) -> int:
    if isinstance(value, dict):
        if not value:
            return level + 1
        return max(_depth(item, level + 1) for item in value.values())
    if isinstance(value, list):
        if not value:
            return level + 1
        return max(_depth(item, level + 1) for item in value)
    return level + 1


def parse_manifest(raw: bytes) -> Any:
    """Decodifica el manifiesto rechazando duplicados, NaN/Infinity y anidamiento excesivo."""

    if len(raw) > MAX_MANIFEST_BYTES:
        raise PolicyError(Code.LIMIT_EXCEEDED, "El manifiesto supera 256 KiB.")
    try:
        document = json.loads(
            raw.decode("utf-8"),
            object_pairs_hook=_reject_duplicate_keys,
            parse_constant=_reject_constant,
        )
    except UnicodeDecodeError as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "El manifiesto no es UTF-8 valido.") from exc
    except (ValueError, RecursionError) as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "El manifiesto no es JSON valido.") from exc
    if _depth(document) > MAX_JSON_DEPTH:
        raise PolicyError(Code.INVALID_SCHEMA, "El manifiesto supera la profundidad permitida.")
    return document


def _is_int(value: object) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _violation(code: Code, message: str, file_id: str | None = None) -> dict[str, Any]:
    item: dict[str, Any] = {"code": code.value, "message": message}
    if file_id is not None:
        item["file_id"] = file_id
    return item


def validate_manifest(document: Any, expected_case_id: str) -> dict[str, Any]:
    """Valida el manifiesto y devuelve un resumen con la lista de violaciones."""

    violations: list[dict[str, Any]] = []
    files_summary: list[dict[str, Any]] = []
    total_bytes = 0

    if not isinstance(document, dict):
        raise PolicyError(Code.INVALID_SCHEMA, "El manifiesto debe ser un objeto JSON.")

    extra = set(document) - _TOP_KEYS
    if extra:
        violations.append(_violation(Code.INVALID_SCHEMA, "Propiedades no reconocidas en el manifiesto."))

    case_id = document.get("case_id")
    try:
        validate_id(case_id, "case_id")
    except PolicyError as exc:
        violations.append(_violation(exc.code, exc.message))
    else:
        if case_id != expected_case_id:
            violations.append(
                _violation(Code.INVALID_SCHEMA, "El case_id del manifiesto no coincide con el caso solicitado.")
            )

    block_size = document.get("block_size_bytes")
    if not _is_int(block_size) or block_size <= 0:
        violations.append(_violation(Code.INVALID_SCHEMA, "block_size_bytes debe ser un entero positivo."))
        block_size = BLOCK_SIZE
    elif block_size != BLOCK_SIZE:
        violations.append(
            _violation(
                Code.UNSUPPORTED_PROFILE,
                f"Solo se admite block_size_bytes={BLOCK_SIZE} (2 MiB).",
            )
        )

    files = document.get("files")
    if not isinstance(files, list):
        raise PolicyError(Code.INVALID_SCHEMA, "El manifiesto requiere una lista 'files'.")
    if not 1 <= len(files) <= MAX_FILES_PER_MANIFEST:
        violations.append(
            _violation(Code.LIMIT_EXCEEDED, f"El manifiesto debe declarar entre 1 y {MAX_FILES_PER_MANIFEST} archivos.")
        )

    seen_ids: set[str] = set()
    for position, entry in enumerate(files):
        file_id: str | None = None
        if not isinstance(entry, dict):
            violations.append(_violation(Code.INVALID_SCHEMA, f"El archivo en la posicion {position} no es un objeto."))
            continue
        unknown = set(entry) - _FILE_KEYS
        if unknown:
            violations.append(_violation(Code.INVALID_SCHEMA, "Propiedades no reconocidas en un archivo."))

        raw_id = entry.get("file_id")
        try:
            file_id = validate_id(raw_id, "file_id")
        except PolicyError as exc:
            violations.append(_violation(exc.code, exc.message))
        else:
            if file_id in seen_ids:
                violations.append(_violation(Code.INVALID_SCHEMA, "file_id duplicado en el manifiesto.", file_id))
            seen_ids.add(file_id)

        size = entry.get("size_bytes")
        if not _is_int(size):
            violations.append(_violation(Code.INVALID_SCHEMA, "size_bytes debe ser un entero.", file_id))
            continue
        if size < 0 or size > MAX_FILE_BYTES:
            violations.append(
                _violation(Code.LIMIT_EXCEEDED, f"size_bytes fuera del rango 0..{MAX_FILE_BYTES}.", file_id)
            )
        total_bytes += size

        sha256 = entry.get("sha256")
        if not isinstance(sha256, str) or not _SHA256_RE.match(sha256):
            violations.append(_violation(Code.INVALID_SCHEMA, "sha256 debe ser 64 caracteres hex en minusculas.", file_id))

        blocks = entry.get("blocks")
        expected_blocks = blocks_for_size(size, block_size)
        if not isinstance(blocks, list):
            violations.append(_violation(Code.INVALID_SCHEMA, "blocks debe ser una lista.", file_id))
        elif len(blocks) != expected_blocks:
            violations.append(
                _violation(
                    Code.INVALID_SCHEMA,
                    f"Se esperaban {expected_blocks} bloques y se declararon {len(blocks)}.",
                    file_id,
                )
            )
        else:
            for index, block in enumerate(blocks):
                if not isinstance(block, dict):
                    violations.append(_violation(Code.INVALID_SCHEMA, "Cada bloque debe ser un objeto.", file_id))
                    continue
                if set(block) - _BLOCK_KEYS:
                    violations.append(_violation(Code.INVALID_SCHEMA, "Propiedades no reconocidas en un bloque.", file_id))
                expected_offset = index * block_size
                expected_length = min(block_size, size - expected_offset) if size > 0 else 0
                if not _is_int(block.get("index")) or block["index"] != index:
                    violations.append(_violation(Code.INVALID_SCHEMA, "Indice de bloque no canonico.", file_id))
                if not _is_int(block.get("offset")) or block["offset"] != expected_offset:
                    violations.append(_violation(Code.INVALID_SCHEMA, "Desplazamiento de bloque no canonico.", file_id))
                if not _is_int(block.get("length")) or block["length"] != expected_length:
                    violations.append(_violation(Code.INVALID_SCHEMA, "Longitud de bloque no canonica.", file_id))
                block_sha = block.get("sha256")
                if not isinstance(block_sha, str) or not _SHA256_RE.match(block_sha):
                    violations.append(_violation(Code.INVALID_SCHEMA, "sha256 de bloque invalido.", file_id))

        if file_id is not None:
            files_summary.append(
                {
                    "file_id": file_id,
                    "size_bytes": size,
                    "block_size_bytes": block_size,
                    "block_count": expected_blocks,
                }
            )

    if total_bytes > MAX_TOTAL_BYTES:
        violations.append(
            _violation(Code.LIMIT_EXCEEDED, f"El total del manifiesto supera {MAX_TOTAL_BYTES} bytes.")
        )

    return {
        "expected_case_id": expected_case_id,
        "declared_block_size_bytes": block_size,
        "file_count": len(files),
        "total_bytes": total_bytes,
        "files": files_summary,
        "violations": violations,
        "violation_count": len(violations),
    }
