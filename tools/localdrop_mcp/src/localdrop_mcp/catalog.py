"""Catalogo sintetico de casos registrados (solo lectura).

``catalog.json`` vive en la raiz de fixtures y es la unica fuente de casos.
Una herramienta nunca puede inventar un caso: si no esta en el catalogo, la
respuesta es ``CASE_NOT_FOUND``.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from .contracts import Code
from .policy import (
    MAX_CATALOG_BYTES,
    MAX_CATALOG_CASES,
    MAX_JSON_DEPTH,
    PolicyError,
    read_bytes_limited,
    validate_id,
)


@dataclass(frozen=True)
class Case:
    case_id: str
    type: str
    description: str
    files: tuple[str, ...]
    artifacts: tuple[str, ...]

    def as_dict(self) -> dict[str, Any]:
        return {
            "case_id": self.case_id,
            "type": self.type,
            "description": self.description,
            "file_count": len(self.files),
            "files": list(self.files),
            "artifacts": list(self.artifacts),
        }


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


def _reject_duplicate_keys(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    seen: dict[str, Any] = {}
    for key, value in pairs:
        if key in seen:
            raise PolicyError(Code.INVALID_SCHEMA, f"Clave JSON duplicada: {key}.")
        seen[key] = value
    return seen


def _reject_constant(value: str) -> Any:
    raise PolicyError(Code.INVALID_SCHEMA, f"Constante JSON no permitida: {value}.")


def load_catalog(root: Path) -> dict[str, Case]:
    """Carga y valida el catalogo; falla cerrado ante cualquier irregularidad."""

    path = root / "catalog.json"
    try:
        raw = read_bytes_limited(path, MAX_CATALOG_BYTES)
    except PolicyError as exc:
        if exc.code == Code.FILE_NOT_FOUND:
            raise PolicyError(Code.MISSING_EVIDENCE, "No existe catalog.json en la raiz autorizada.") from exc
        raise

    try:
        document = json.loads(
            raw.decode("utf-8"),
            object_pairs_hook=_reject_duplicate_keys,
            parse_constant=_reject_constant,
        )
    except UnicodeDecodeError as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "catalog.json no es UTF-8 valido.") from exc
    except (ValueError, RecursionError) as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "catalog.json no es JSON valido.") from exc

    if _depth(document) > MAX_JSON_DEPTH:
        raise PolicyError(Code.INVALID_SCHEMA, "catalog.json supera la profundidad permitida.")
    if not isinstance(document, dict):
        raise PolicyError(Code.INVALID_SCHEMA, "catalog.json debe ser un objeto JSON.")

    if document.get("fixtures_are_synthetic") is not True:
        raise PolicyError(Code.INVALID_SCHEMA, "El catalogo requiere fixtures sinteticos.")

    entries = document.get("cases")
    if not isinstance(entries, list) or not entries:
        raise PolicyError(Code.INVALID_SCHEMA, "catalog.json requiere una lista 'cases' no vacia.")
    if len(entries) > MAX_CATALOG_CASES:
        raise PolicyError(Code.LIMIT_EXCEEDED, "El catalogo supera 200 casos.")

    catalog: dict[str, Case] = {}
    for entry in entries:
        if not isinstance(entry, dict):
            raise PolicyError(Code.INVALID_SCHEMA, "Cada caso debe ser un objeto JSON.")
        case_id = validate_id(entry.get("case_id"), "case_id")
        if case_id in catalog:
            raise PolicyError(Code.INVALID_SCHEMA, f"caso duplicado: {case_id}.")
        case_type = entry.get("type")
        description = entry.get("description")
        files = entry.get("files")
        artifacts = entry.get("artifacts", [])
        if not isinstance(case_type, str) or not case_type:
            raise PolicyError(Code.INVALID_SCHEMA, f"'{case_id}' requiere 'type'.")
        if not isinstance(description, str):
            raise PolicyError(Code.INVALID_SCHEMA, f"'{case_id}' requiere 'description'.")
        if not isinstance(files, list):
            raise PolicyError(Code.INVALID_SCHEMA, f"'{case_id}' requiere 'files'.")
        if not isinstance(artifacts, list):
            raise PolicyError(Code.INVALID_SCHEMA, f"'{case_id}' usa 'artifacts' invalido.")
        file_ids = tuple(validate_id(item, "file_id") for item in files)
        if len(set(file_ids)) != len(file_ids):
            raise PolicyError(Code.INVALID_SCHEMA, f"'{case_id}' repite identificadores de archivo.")
        artifact_names = tuple(str(item) for item in artifacts)
        catalog[case_id] = Case(
            case_id=case_id,
            type=case_type,
            description=description,
            files=file_ids,
            artifacts=artifact_names,
        )
    return catalog


def get_case(catalog: dict[str, Case], case_id: object) -> Case:
    """Resuelve un caso del catalogo o lanza ``CASE_NOT_FOUND``."""

    identifier = validate_id(case_id, "case_id")
    case = catalog.get(identifier)
    if case is None:
        raise PolicyError(Code.CASE_NOT_FOUND, "El caso no esta registrado en catalog.json.")
    return case
