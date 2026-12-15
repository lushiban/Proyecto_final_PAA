"""Genera fixtures sinteticos deterministas para localdrop_diagnostics.

No usa datos personales ni archivos reales: todo el contenido se deriva de un
PRNG con semilla fija. Ejecutar desde cualquier directorio:

    python mcp/localdrop_mcp/scripts/make_fixtures.py --output mcp/localdrop_mcp/fixtures
"""

from __future__ import annotations

import argparse
import hashlib
import json
import random
from pathlib import Path

BLOCK_SIZE = 2_097_152
MIB = 1_048_576
SHA256_EMPTY = hashlib.sha256(b"").hexdigest()


def synthetic_bytes(seed: int, size: int) -> bytes:
    return random.Random(seed).randbytes(size)


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def manifest_for(case_id: str, entries: list[tuple[str, bytes]]) -> dict:
    files = []
    for file_id, data in entries:
        blocks = []
        for index, offset in enumerate(range(0, len(data), BLOCK_SIZE)):
            chunk = data[offset : offset + BLOCK_SIZE]
            blocks.append(
                {
                    "index": index,
                    "offset": offset,
                    "length": len(chunk),
                    "sha256": digest(chunk),
                }
            )
        files.append(
            {
                "file_id": file_id,
                "size_bytes": len(data),
                "sha256": digest(data),
                "blocks": blocks,
            }
        )
    return {"case_id": case_id, "block_size_bytes": BLOCK_SIZE, "files": files}


def write_json(path: Path, document: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(document, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def write_blob(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def build(output: Path) -> None:
    cases_root = output / "cases"
    catalog: list[dict] = []

    # 1. Integridad correcta (1 MiB).
    payload = synthetic_bytes(1, MIB)
    case_id = "integridad_ok"
    write_blob(cases_root / case_id / "original" / "file_01", payload)
    write_blob(cases_root / case_id / "received" / "file_01", payload)
    write_json(cases_root / case_id / "manifest.json", manifest_for(case_id, [("file_01", payload)]))
    catalog.append(
        {
            "case_id": case_id,
            "type": "integridad",
            "description": "Original y recibido identicos; el SHA-256 debe coincidir.",
            "files": ["file_01"],
            "artifacts": ["manifest.json", "original/file_01", "received/file_01"],
        }
    )

    # 2. Integridad alterada (un byte distinto).
    original = synthetic_bytes(2, MIB)
    received = bytearray(original)
    received[MIB // 2] ^= 0xFF
    case_id = "integridad_fail"
    write_blob(cases_root / case_id / "original" / "file_01", original)
    write_blob(cases_root / case_id / "received" / "file_01", bytes(received))
    write_json(cases_root / case_id / "manifest.json", manifest_for(case_id, [("file_01", original)]))
    catalog.append(
        {
            "case_id": case_id,
            "type": "integridad",
            "description": "El recibido difiere en un byte; se espera INTEGRITY_MISMATCH.",
            "files": ["file_01"],
            "artifacts": ["manifest.json", "original/file_01", "received/file_01"],
        }
    )

    # 3. Manifiesto invalido (bloques declarados de menos y file_id duplicado).
    case_id = "manifest_invalido"
    base = synthetic_bytes(3, MIB)
    broken = manifest_for(case_id, [("file_01", base)])
    broken["files"][0]["blocks"] = []
    broken["files"].append(dict(broken["files"][0]))
    write_json(cases_root / case_id / "manifest.json", broken)
    write_blob(cases_root / case_id / "original" / "file_01", base)
    write_blob(cases_root / case_id / "received" / "file_01", base)
    catalog.append(
        {
            "case_id": case_id,
            "type": "manifiesto",
            "description": "Manifiesto con bloques faltantes y file_id duplicado.",
            "files": ["file_01"],
            "artifacts": ["manifest.json"],
        }
    )

    # 4. Recuperacion valida: 500 MiB, checkpoint durable en 350 MiB.
    case_id = "recuperacion_500"
    file_size = 500 * MIB
    declared = 350 * MIB
    events: list[dict] = [{"seq": 0, "event": "transfer_start", "offset": 0}]
    seq = 1
    for offset in range(0, declared, BLOCK_SIZE):
        events.append(
            {
                "seq": seq,
                "event": "block_validated",
                "offset": offset,
                "length": min(BLOCK_SIZE, file_size - offset),
                "sha256_ok": True,
            }
        )
        seq += 1
    events.append({"seq": seq, "event": "checkpoint_durable", "offset": declared})
    seq += 1
    events.append({"seq": seq, "event": "session_closed"})
    seq += 1
    events.append({"seq": seq, "event": "session_resumed", "offset": declared})
    seq += 1
    events.append(
        {
            "seq": seq,
            "event": "block_validated",
            "offset": declared,
            "length": min(BLOCK_SIZE, file_size - declared),
            "sha256_ok": True,
        }
    )
    write_json(cases_root / case_id / "manifest.json", manifest_for(case_id, [("file_01", synthetic_bytes(4, 64))]))
    write_json(
        cases_root / case_id / "trace.json",
        {
            "case_id": case_id,
            "file_id": "file_01",
            "file_size_bytes": file_size,
            "block_size_bytes": BLOCK_SIZE,
            "declared_offset_bytes": declared,
            "events": events,
        },
    )
    catalog.append(
        {
            "case_id": case_id,
            "type": "recuperacion",
            "description": "500 MiB con checkpoint durable en 350 MiB y reanudacion correcta.",
            "files": ["file_01"],
            "artifacts": ["manifest.json", "trace.json"],
        }
    )

    # 5. Recuperacion invalida: checkpoint sobre bloques no validados.
    case_id = "recuperacion_invalida"
    events = [{"seq": 0, "event": "transfer_start", "offset": 0}]
    seq = 1
    for offset in range(0, 100 * BLOCK_SIZE, BLOCK_SIZE):
        events.append(
            {
                "seq": seq,
                "event": "block_validated",
                "offset": offset,
                "length": BLOCK_SIZE,
                "sha256_ok": True,
            }
        )
        seq += 1
    events.append({"seq": seq, "event": "checkpoint_durable", "offset": declared})
    seq += 1
    events.append({"seq": seq, "event": "session_closed"})
    seq += 1
    events.append({"seq": seq, "event": "session_resumed", "offset": 0})
    write_json(
        cases_root / case_id / "manifest.json",
        manifest_for(case_id, [("file_01", synthetic_bytes(5, 64))]),
    )
    write_json(
        cases_root / case_id / "trace.json",
        {
            "case_id": case_id,
            "file_id": "file_01",
            "file_size_bytes": file_size,
            "block_size_bytes": BLOCK_SIZE,
            "declared_offset_bytes": declared,
            "events": events,
        },
    )
    catalog.append(
        {
            "case_id": case_id,
            "type": "recuperacion",
            "description": "Checkpoint declarado sobre bloques no validados; reanudacion desde cero.",
            "files": ["file_01"],
            "artifacts": ["manifest.json", "trace.json"],
        }
    )

    # 6. Metricas exportadas de ejemplo (dos variantes, dos tamanos, 3 repeticiones).
    case_id = "metricas_demo"
    samples = []
    layout = {
        "A_full_read": [(1 * MIB, 41.2, 73_400_000), (10 * MIB, 386.5, 118_900_000)],
        "B_streamed": [(1 * MIB, 39.8, 12_300_000), (10 * MIB, 372.1, 14_100_000)],
    }
    for variant, rows in layout.items():
        for file_size, base_ms, peak in rows:
            for repeat in range(1, 4):
                samples.append(
                    {
                        "variant": variant,
                        "file_size_bytes": file_size,
                        "block_size_bytes": BLOCK_SIZE,
                        "repeat": repeat,
                        "duration_ms": round(base_ms + repeat * 0.7, 3),
                        "peak_rss_bytes": peak,
                        "integrity_ok": True,
                    }
                )
    write_json(cases_root / case_id / "metrics.json", {"case_id": case_id, "samples": samples})
    catalog.append(
        {
            "case_id": case_id,
            "type": "metricas",
            "description": "Muestras exportadas de ejemplo para probar la agregacion.",
            "files": [],
            "artifacts": ["metrics.json"],
        }
    )

    # 7. v2 integridad multibloque (4 MiB + 1 KiB = 3 bloques de 2 MiB).
    case_id = "v2_integridad_bloques"
    v2_payload = synthetic_bytes(201, 4 * MIB + 1024)
    write_blob(cases_root / case_id / "original" / "file_01", v2_payload)
    write_blob(cases_root / case_id / "received" / "file_01", v2_payload)
    write_json(cases_root / case_id / "manifest.json", manifest_for(case_id, [("file_01", v2_payload)]))
    catalog.append(
        {
            "case_id": case_id,
            "type": "integridad",
            "description": "Fixture sintetico v2 multibloque (4 MiB + 1 KiB, 3 bloques de 2 MiB).",
            "files": ["file_01"],
            "artifacts": ["manifest.json", "original/file_01", "received/file_01"],
        }
    )

    # 8. v2 recuperacion tras pausa/corte en 10 MiB de 20 MiB (5 bloques durables, 5 pendientes).
    case_id = "v2_recuperacion_pausa"
    v2_rec_size = 20 * MIB
    v2_declared = 10 * MIB
    v2_events: list[dict] = [{"seq": 0, "event": "transfer_start", "offset": 0}]
    seq = 1
    for offset in range(0, v2_declared, BLOCK_SIZE):
        v2_events.append(
            {
                "seq": seq,
                "event": "block_validated",
                "offset": offset,
                "length": BLOCK_SIZE,
                "sha256_ok": True,
            }
        )
        seq += 1
    v2_events.append({"seq": seq, "event": "checkpoint_durable", "offset": v2_declared})
    seq += 1
    v2_events.append({"seq": seq, "event": "session_closed"})
    seq += 1
    v2_events.append({"seq": seq, "event": "session_resumed", "offset": v2_declared})
    seq += 1
    v2_events.append(
        {
            "seq": seq,
            "event": "block_validated",
            "offset": v2_declared,
            "length": BLOCK_SIZE,
            "sha256_ok": True,
        }
    )
    write_json(cases_root / case_id / "manifest.json", manifest_for(case_id, [("file_01", synthetic_bytes(202, 64))]))
    write_json(
        cases_root / case_id / "trace.json",
        {
            "case_id": case_id,
            "file_id": "file_01",
            "file_size_bytes": v2_rec_size,
            "block_size_bytes": BLOCK_SIZE,
            "declared_offset_bytes": v2_declared,
            "events": v2_events,
        },
    )
    catalog.append(
        {
            "case_id": case_id,
            "type": "recuperacion",
            "description": "Fixture sintetico v2 de 20 MiB reanudado en 10 MiB (5 bloques durables, 5 restantes).",
            "files": ["file_01"],
            "artifacts": ["manifest.json", "trace.json"],
        }
    )

    # 9. v2 comparativa sintetica de bloques (256 KiB, 1 MiB, 2 MiB; 5 repeticiones de 8 MiB).
    case_id = "v2_metricas_bloques"
    v2_samples = []
    v2_layout = {
        "v2_256kib": (262_144, 62.0, 48_000_000),
        "v2_1mib": (1_048_576, 44.0, 44_000_000),
        "v2_2mib": (BLOCK_SIZE, 38.0, 42_000_000),
    }
    for variant, (bsize, base_ms, peak) in v2_layout.items():
        for repeat in range(1, 6):
            v2_samples.append(
                {
                    "variant": variant,
                    "file_size_bytes": 8 * MIB,
                    "block_size_bytes": bsize,
                    "repeat": repeat,
                    "duration_ms": round(base_ms + repeat * 0.5, 3),
                    "peak_rss_bytes": peak,
                    "integrity_ok": True,
                }
            )
    write_json(cases_root / case_id / "metrics.json", {"case_id": case_id, "samples": v2_samples})
    catalog.append(
        {
            "case_id": case_id,
            "type": "metricas",
            "description": "Muestras sinteticas v2 para 256 KiB, 1 MiB y 2 MiB (5 repeticiones de 8 MiB).",
            "files": [],
            "artifacts": ["metrics.json"],
        }
    )

    write_json(
        output / "catalog.json",
        {
            "catalog_version": "1.0",
            "fixtures_are_synthetic": True,
            "cases": sorted(catalog, key=lambda item: item["case_id"]),
        },
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Genera fixtures sinteticos deterministas.")
    parser.add_argument("--output", required=True, help="Directorio de salida (raiz de fixtures).")
    args = parser.parse_args()
    build(Path(args.output))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
