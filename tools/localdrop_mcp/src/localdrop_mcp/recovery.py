"""Inspeccion de una traza de recuperacion (basada en evidencia sintetica).

La herramienta no ejecuta recuperacion real ni toca la base SQLite: consume
una traza JSON depurada y comprueba invariantes de reanudacion:

* el checkpoint declarado esta alineado al tamano de bloque;
* los bloques validados son contiguos y con SHA-256 correcto;
* el checkpoint solo se marca durable despues de validar sus bloques;
* la reanudacion empieza exactamente en el checkpoint;
* no se reenvia el prefijo ya validado.
"""

from __future__ import annotations

import json
from typing import Any

from .contracts import Code
from .manifests import _depth, _reject_constant, _reject_duplicate_keys  # reutiliza validacion JSON
from .policy import BLOCK_SIZE, MAX_JSON_DEPTH, MAX_TRACE_EVENTS, PolicyError

_CHECKPOINT = "checkpoint_durable"
_VALIDATED = "block_validated"
_RESUMED = "session_resumed"


def parse_trace(raw: bytes) -> Any:
    try:
        document = json.loads(
            raw.decode("utf-8"),
            object_pairs_hook=_reject_duplicate_keys,
            parse_constant=_reject_constant,
        )
    except UnicodeDecodeError as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "La traza no es UTF-8 valido.") from exc
    except (ValueError, RecursionError) as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "La traza no es JSON valido.") from exc
    if _depth(document) > MAX_JSON_DEPTH:
        raise PolicyError(Code.INVALID_SCHEMA, "La traza supera la profundidad permitida.")
    return document


def _violation(code: Code, message: str) -> dict[str, str]:
    return {"code": code.value, "message": message}


def inspect_trace(document: Any, expected_case_id: str, expected_file_id: str) -> dict[str, Any]:
    violations: list[dict[str, str]] = []

    if not isinstance(document, dict):
        raise PolicyError(Code.INVALID_SCHEMA, "La traza debe ser un objeto JSON.")

    if document.get("case_id") not in (None, expected_case_id):
        violations.append(_violation(Code.INVALID_SCHEMA, "case_id de la traza no coincide."))
    if document.get("file_id") != expected_file_id:
        violations.append(_violation(Code.INVALID_SCHEMA, "file_id de la traza no coincide."))

    file_size = document.get("file_size_bytes")
    block_size = document.get("block_size_bytes", BLOCK_SIZE)
    declared = document.get("declared_offset_bytes")
    events = document.get("events")

    if isinstance(block_size, bool) or not isinstance(block_size, int) or block_size <= 0:
        raise PolicyError(Code.INVALID_SCHEMA, "block_size_bytes invalido en la traza.")
    if block_size != BLOCK_SIZE:
        violations.append(
            _violation(Code.UNSUPPORTED_PROFILE, f"Solo se admite block_size_bytes={BLOCK_SIZE}.")
        )
    if isinstance(file_size, bool) or not isinstance(file_size, int) or file_size < 0:
        raise PolicyError(Code.INVALID_SCHEMA, "file_size_bytes invalido en la traza.")
    if isinstance(declared, bool) or not isinstance(declared, int) or declared < 0:
        raise PolicyError(Code.INVALID_SCHEMA, "declared_offset_bytes invalido en la traza.")
    if not isinstance(events, list):
        raise PolicyError(Code.INVALID_SCHEMA, "La traza requiere una lista 'events'.")
    if len(events) > MAX_TRACE_EVENTS:
        raise PolicyError(Code.LIMIT_EXCEEDED, "La traza supera 20,000 eventos.")

    expected_blocks = (file_size + block_size - 1) // block_size if file_size else 0
    if declared > file_size:
        violations.append(_violation(Code.INVARIANT_VIOLATION, "El checkpoint supera el tamano del archivo."))
    if declared % block_size != 0:
        violations.append(_violation(Code.INVARIANT_VIOLATION, "El checkpoint no esta alineado al bloque."))
    durable_blocks = declared // block_size
    if durable_blocks > expected_blocks:
        violations.append(_violation(Code.INVARIANT_VIOLATION, "Mas bloques durables que bloques esperados."))

    validated: list[int] = []
    checkpoint_seen: int | None = None
    resumed: int | None = None

    for position, event in enumerate(events):
        if not isinstance(event, dict):
            violations.append(_violation(Code.INVALID_SCHEMA, f"Evento {position} no es un objeto."))
            continue
        kind = event.get("event")
        if kind == _VALIDATED:
            offset = event.get("offset")
            if not isinstance(offset, int) or isinstance(offset, bool):
                violations.append(_violation(Code.INVALID_SCHEMA, f"Evento {position} sin offset entero."))
                continue
            if event.get("sha256_ok") is not True:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "Bloque validado con SHA-256 incorrecto."))
            expected_offset = len(validated) * block_size
            if offset != expected_offset:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "Bloques validados no contiguos."))
            if resumed is not None and offset < resumed:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "Se reenvia el prefijo ya validado."))
            validated.append(offset)
        elif kind == _CHECKPOINT:
            if checkpoint_seen is not None:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "Checkpoint durable duplicado."))
            checkpoint_seen = event.get("offset")
            if type(checkpoint_seen) is not int or checkpoint_seen != declared:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "El checkpoint durable no coincide con el declarado."))
            validated_bytes = len(validated) * block_size
            if declared > validated_bytes:
                violations.append(
                    _violation(Code.INVARIANT_VIOLATION, "Checkpoint durable sobre bloques no validados.")
                )
        elif kind == _RESUMED:
            if checkpoint_seen is None or resumed is not None:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "Reanudacion sin checkpoint previo o duplicada."))
            resumed = event.get("offset")
            if type(resumed) is not int or resumed != declared:
                violations.append(_violation(Code.INVARIANT_VIOLATION, "La reanudacion no empieza en el checkpoint."))
        elif kind == "session_closed":
            continue
        elif kind == "transfer_start":
            continue
        else:
            violations.append(_violation(Code.INVALID_SCHEMA, f"Tipo de evento desconocido en la posicion {position}."))

    if checkpoint_seen is None:
        violations.append(_violation(Code.MISSING_EVIDENCE, "La traza no acredita un checkpoint durable."))
    if resumed is None:
        violations.append(_violation(Code.MISSING_EVIDENCE, "La traza no acredita la reanudacion."))

    return {
        "declared_offset_bytes": declared,
        "validated_offset_bytes": checkpoint_seen,
        "first_resumed_offset_bytes": resumed,
        "block_size_bytes": block_size,
        "file_size_bytes": file_size,
        "expected_blocks": expected_blocks,
        "durable_blocks": durable_blocks,
        "remaining_blocks": max(expected_blocks - durable_blocks, 0),
        "validated_blocks": len(validated),
        "violations": violations,
        "violation_count": len(violations),
    }
