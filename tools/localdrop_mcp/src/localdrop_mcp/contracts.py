"""Contratos de salida del servidor MCP ``localdrop_diagnostics``.

Todas las herramientas devuelven un sobre con la misma forma para que el
cliente pueda validarlo de manera uniforme (ver ``docs/mcp.md`` seccion 6):

    schema_version | tool | case_id | status | code | data | limitations

``schema_version`` es la version del contrato, no la del servidor.
"""

from __future__ import annotations

from enum import Enum
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field

SCHEMA_VERSION = "1.0"


class Status(str, Enum):
    """Resultado de negocio de una herramienta."""

    PASS = "PASS"
    FAIL = "FAIL"
    INCONCLUSIVE = "INCONCLUSIVE"
    ERROR = "ERROR"


class Code(str, Enum):
    """Codigo de diagnostico estable, independiente del texto libre."""

    OK = "OK"
    INVALID_ARGUMENT = "INVALID_ARGUMENT"
    CASE_NOT_FOUND = "CASE_NOT_FOUND"
    FILE_NOT_FOUND = "FILE_NOT_FOUND"
    ACCESS_DENIED = "ACCESS_DENIED"
    INVALID_SCHEMA = "INVALID_SCHEMA"
    LIMIT_EXCEEDED = "LIMIT_EXCEEDED"
    UNSUPPORTED_PROFILE = "UNSUPPORTED_PROFILE"
    INTEGRITY_MISMATCH = "INTEGRITY_MISMATCH"
    INVARIANT_VIOLATION = "INVARIANT_VIOLATION"
    MISSING_EVIDENCE = "MISSING_EVIDENCE"
    TIMEOUT = "TIMEOUT"
    IO_ERROR = "IO_ERROR"
    SNAPSHOT_CHANGED = "SNAPSHOT_CHANGED"


class ToolResult(BaseModel):
    """Sobre estructurado que devuelve cada herramienta."""

    model_config = ConfigDict(extra="forbid")

    schema_version: Literal["1.0"] = SCHEMA_VERSION
    tool: str
    case_id: str | None = None
    status: Status
    code: Code
    data: dict[str, Any] = Field(default_factory=dict)
    limitations: list[str] = Field(default_factory=list)


#: Nota que acompana a todo resultado del servidor.
BASE_LIMITATIONS: tuple[str, ...] = (
    "Servidor de solo lectura sobre fixtures sinteticos; no accede a archivos personales ni a la base SQLite real.",
    "Los resultados describen exclusivamente el fixture registrado en catalog.json.",
)


def result(
    tool: str,
    status: Status,
    code: Code,
    *,
    case_id: str | None = None,
    data: dict[str, Any] | None = None,
    limitations: list[str] | None = None,
) -> ToolResult:
    """Atajo para construir un sobre consistente."""

    notes = list(BASE_LIMITATIONS)
    if limitations:
        notes.extend(limitations)
    return ToolResult(
        tool=tool,
        case_id=case_id,
        status=status,
        code=code,
        data=data or {},
        limitations=notes,
    )
