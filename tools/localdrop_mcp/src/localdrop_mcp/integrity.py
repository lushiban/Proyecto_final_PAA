"""Calculo incremental de SHA-256 sobre archivos de fixture.

Se procesa el archivo en fragmentos de 64 KiB para no retener su contenido
completo en memoria (INV-L01: retencion O(B) en lugar de O(N)).
"""

from __future__ import annotations

import hashlib
import time
from pathlib import Path

from .contracts import Code
from .policy import HASH_CHUNK_BYTES, HASH_TIMEOUT_SECONDS, MAX_FILE_BYTES, PolicyError, open_fixture

EMPTY_SHA256 = hashlib.sha256(b"").hexdigest()


def hash_file(path: Path, *, chunk_bytes: int = HASH_CHUNK_BYTES) -> dict[str, object]:
    """Devuelve ``{size_bytes, sha256, chunks, duration_ms}`` del archivo."""

    if isinstance(chunk_bytes, bool) or not isinstance(chunk_bytes, int) or chunk_bytes <= 0:
        raise PolicyError(Code.INVALID_ARGUMENT, "'chunk_bytes' debe ser un entero positivo.")

    digest = hashlib.sha256()
    total = 0
    chunks = 0
    started = time.perf_counter()
    with open_fixture(path, MAX_FILE_BYTES) as handle:
        while True:
            if time.perf_counter() - started > HASH_TIMEOUT_SECONDS:
                raise PolicyError(Code.TIMEOUT, "El calculo de integridad excedio 120 s.")
            block = handle.read(min(chunk_bytes, MAX_FILE_BYTES - total + 1))
            if not block:
                break
            total += len(block)
            if total > MAX_FILE_BYTES:
                raise PolicyError(Code.LIMIT_EXCEEDED, "El archivo supera el limite de 500 MiB.")
            digest.update(block)
            chunks += 1

    return {
        "size_bytes": total,
        "sha256": digest.hexdigest(),
        "chunks": chunks,
        "chunk_bytes": chunk_bytes,
        "duration_ms": round((time.perf_counter() - started) * 1000.0, 3),
    }
