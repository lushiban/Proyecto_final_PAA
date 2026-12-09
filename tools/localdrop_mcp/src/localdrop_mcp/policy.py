"""Politica de acceso al sistema de archivos (solo lectura, confinada).

Reglas (docs/mcp.md seccion 8):

* La raiz de fixtures proviene de la configuracion de confianza
  (``--fixture-root``), nunca de un argumento de herramienta.
* Los identificadores de herramienta se validan con ``[A-Za-z0-9_-]{1,64}``
  antes de construir cualquier ruta, de modo que no pueden contener ``..``,
  separadores, ``:`` (flujo alternativo NTFS) ni bytes nulos.
* Cada componente de la ruta se comprueba con ``lstat``: se rechazan
  symlinks, puntos de reanalisis (junctions), dispositivos y archivos con
  mas de un enlace duro.
* La contencion se verifica por componentes resueltos, no por prefijo de
  cadena, y nunca se confia en ``resolve()`` como unica defensa.
"""

from __future__ import annotations

import os
import re
import stat
from contextlib import contextmanager
from pathlib import Path
from typing import BinaryIO, Iterator

from .contracts import Code

#: Identificador valido de caso o de archivo.
ID_RE = re.compile(r"\A[A-Za-z0-9_-]{1,64}\Z")

#: Tamano de bloque del perfil sintetico historico (2 MiB).
BLOCK_SIZE = 2_097_152

MAX_FILE_BYTES = 524_288_000          # 500 MiB por archivo
MAX_TOTAL_BYTES = 1_073_741_824       # 1 GiB por manifiesto
MAX_FILES_PER_MANIFEST = 10
MAX_CATALOG_CASES = 200
MAX_CATALOG_BYTES = 1_048_576         # 1 MiB
MAX_MANIFEST_BYTES = 262_144          # 256 KiB
MAX_METRICS_BYTES = 2_097_152         # 2 MiB
MAX_TRACE_BYTES = 8_388_608           # 8 MiB
MAX_TRACE_EVENTS = 20_000
MAX_JSON_DEPTH = 16
MAX_TOOL_OUTPUT_BYTES = 65_536        # 64 KiB
PAGE_LIMIT_MAX = 50
HASH_CHUNK_BYTES = 65_536             # 64 KiB
HASH_TIMEOUT_SECONDS = 120.0

#: Nombres de archivo permitidos dentro de un caso (lista cerrada).
CASE_FILENAMES = frozenset({"manifest.json", "trace.json", "metrics.json"})

#: Subdirectorios permitidos dentro de un caso (lista cerrada).
CASE_SUBDIRS = frozenset({"original", "received"})

_FILE_ATTRIBUTE_REPARSE_POINT = getattr(stat, "FILE_ATTRIBUTE_REPARSE_POINT", 0)


class PolicyError(Exception):
    """Error de politica con un codigo estable para el sobre de salida."""

    def __init__(self, code: Code, message: str) -> None:
        super().__init__(message)
        self.code = code
        self.message = message


def validate_id(value: object, field: str) -> str:
    """Valida un identificador de caso o de archivo."""

    if not isinstance(value, str):
        raise PolicyError(Code.INVALID_ARGUMENT, f"'{field}' debe ser texto.")
    if not ID_RE.match(value):
        raise PolicyError(
            Code.INVALID_ARGUMENT,
            f"'{field}' no cumple el patron [A-Za-z0-9_-]{{1,64}}.",
        )
    return value


def require_int(value: object, field: str, minimum: int, maximum: int) -> int:
    """Valida un entero de argumento, rechazando booleanos y decimales."""

    if isinstance(value, bool) or not isinstance(value, int):
        raise PolicyError(Code.INVALID_ARGUMENT, f"'{field}' debe ser un entero.")
    if value < minimum or value > maximum:
        raise PolicyError(
            Code.INVALID_ARGUMENT,
            f"'{field}' debe estar entre {minimum} y {maximum}.",
        )
    return value


def _is_reparse(entry_stat: os.stat_result) -> bool:
    if stat.S_ISLNK(entry_stat.st_mode):
        return True
    return bool(getattr(entry_stat, "st_file_attributes", 0) & _FILE_ATTRIBUTE_REPARSE_POINT)


def _stat_component(path: Path, *, want_file: bool) -> os.stat_result:
    try:
        entry = os.lstat(path)
    except FileNotFoundError as exc:
        raise PolicyError(Code.FILE_NOT_FOUND, "El recurso solicitado no existe.") from exc
    except OSError as exc:
        raise PolicyError(Code.IO_ERROR, "No se pudo inspeccionar el recurso.") from exc

    if _is_reparse(entry):
        raise PolicyError(
            Code.ACCESS_DENIED,
            "Se rechazan symlinks, junctions y puntos de reanalisis.",
        )
    if want_file:
        if not stat.S_ISREG(entry.st_mode):
            raise PolicyError(Code.ACCESS_DENIED, "Se esperaba un archivo regular.")
        if entry.st_nlink > 1:
            raise PolicyError(Code.ACCESS_DENIED, "Se rechazan archivos con enlaces duros.")
    elif not stat.S_ISDIR(entry.st_mode):
        raise PolicyError(Code.ACCESS_DENIED, "Se esperaba un directorio regular.")
    return entry


def _assert_contained(root: Path, candidate: Path) -> None:
    try:
        resolved_root = root.resolve(strict=True)
        resolved = candidate.resolve(strict=False)
    except OSError as exc:  # pragma: no cover - defensivo
        raise PolicyError(Code.IO_ERROR, "No se pudo resolver la ruta.") from exc
    if resolved != resolved_root and resolved_root not in resolved.parents:
        raise PolicyError(Code.ACCESS_DENIED, "La ruta queda fuera del directorio autorizado.")


def case_dir(root: Path, case_id: str) -> Path:
    """Devuelve ``root/cases/<case_id>`` tras validar cada componente."""

    validate_id(case_id, "case_id")
    cases_root = root / "cases"
    _stat_component(cases_root, want_file=False)
    candidate = cases_root / case_id
    _stat_component(candidate, want_file=False)
    _assert_contained(root, candidate)
    return candidate


def case_file(root: Path, case_id: str, filename: str) -> Path:
    """Devuelve un archivo de la lista cerrada dentro de un caso."""

    if filename not in CASE_FILENAMES:
        raise PolicyError(Code.INVALID_ARGUMENT, "Nombre de archivo no permitido en el fixture.")
    candidate = case_dir(root, case_id) / filename
    _stat_component(candidate, want_file=True)
    _assert_contained(root, candidate)
    return candidate


def case_blob(root: Path, case_id: str, kind: str, file_id: str) -> Path:
    """Devuelve ``cases/<case_id>/<original|received>/<file_id>``."""

    if kind not in CASE_SUBDIRS:
        raise PolicyError(Code.INVALID_ARGUMENT, "Subdirectorio no permitido en el fixture.")
    validate_id(file_id, "file_id")
    directory = case_dir(root, case_id) / kind
    _stat_component(directory, want_file=False)
    candidate = directory / file_id
    _stat_component(candidate, want_file=True)
    _assert_contained(root, candidate)
    return candidate


def _snapshot(entry: os.stat_result) -> tuple[int, ...]:
    return entry.st_dev, entry.st_ino, entry.st_size, entry.st_mtime_ns, entry.st_ctime_ns, entry.st_nlink


@contextmanager
def open_fixture(path: Path, maximum: int) -> Iterator[BinaryIO]:
    """Abre un archivo regular y comprueba que se mantenga estable."""
    before = _stat_component(path, want_file=True)
    if before.st_size > maximum:
        raise PolicyError(Code.LIMIT_EXCEEDED, f"El recurso supera el limite de {maximum} bytes.")

    def open_regular(filename: str, flags: int) -> int:
        return os.open(filename, flags | getattr(os, "O_NOFOLLOW", 0) | getattr(os, "O_NONBLOCK", 0))

    try:
        with open(path, "rb", buffering=0, opener=open_regular) as handle:
            opened = os.fstat(handle.fileno())
            if not stat.S_ISREG(opened.st_mode) or _snapshot(opened) != _snapshot(before):
                raise PolicyError(Code.SNAPSHOT_CHANGED, "El recurso cambio antes de la lectura.")
            yield handle
            if _snapshot(os.fstat(handle.fileno())) != _snapshot(before):
                raise PolicyError(Code.SNAPSHOT_CHANGED, "El recurso cambio durante la lectura.")
            if _snapshot(_stat_component(path, want_file=True)) != _snapshot(before):
                raise PolicyError(Code.SNAPSHOT_CHANGED, "El recurso cambio durante la lectura.")
    except OSError as exc:
        raise PolicyError(Code.IO_ERROR, "No se pudo leer el recurso.") from exc


def read_bytes_limited(path: Path, maximum: int) -> bytes:
    """Lee como maximo el presupuesto mas un byte para detectar crecimiento."""
    with open_fixture(path, maximum) as handle:
        raw = handle.read(maximum + 1)
        if len(raw) > maximum:
            raise PolicyError(Code.LIMIT_EXCEEDED, f"El recurso supera el limite de {maximum} bytes.")
    return raw
