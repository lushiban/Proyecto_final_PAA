"""Resumen de mediciones exportadas (sin inventar valores).

Solo agrega muestras presentes en ``metrics.json``. No interpola, no
estima y no atribuye rendimiento de red: la velocidad se calcula como
``bytes de contenido / duracion`` cuando ambos denominadores existen.
"""

from __future__ import annotations

import json
import statistics
from typing import Any

from .contracts import Code
from .manifests import _depth, _reject_constant, _reject_duplicate_keys
from .policy import MAX_JSON_DEPTH, MAX_METRICS_BYTES, PolicyError

_SAMPLE_KEYS = frozenset(
    {"variant", "file_size_bytes", "block_size_bytes", "repeat", "duration_ms", "peak_rss_bytes", "integrity_ok"}
)


def parse_metrics(raw: bytes) -> Any:
    if len(raw) > MAX_METRICS_BYTES:
        raise PolicyError(Code.LIMIT_EXCEEDED, "metrics.json supera 2 MiB.")
    try:
        document = json.loads(
            raw.decode("utf-8"),
            object_pairs_hook=_reject_duplicate_keys,
            parse_constant=_reject_constant,
        )
    except UnicodeDecodeError as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "metrics.json no es UTF-8 valido.") from exc
    except (ValueError, RecursionError) as exc:
        raise PolicyError(Code.INVALID_SCHEMA, "metrics.json no es JSON valido.") from exc
    if _depth(document) > MAX_JSON_DEPTH:
        raise PolicyError(Code.INVALID_SCHEMA, "metrics.json supera la profundidad permitida.")
    return document


def _is_number(value: object) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def summarize(document: Any, expected_case_id: str) -> dict[str, Any]:
    if not isinstance(document, dict):
        raise PolicyError(Code.INVALID_SCHEMA, "metrics.json debe ser un objeto JSON.")
    case_id = document.get("case_id")
    if case_id is not None and case_id != expected_case_id:
        raise PolicyError(Code.INVALID_SCHEMA, "case_id de metrics.json no coincide.")
    samples = document.get("samples")
    if not isinstance(samples, list) or not samples:
        raise PolicyError(Code.MISSING_EVIDENCE, "metrics.json no contiene muestras exportadas.")

    violations: list[dict[str, str]] = []
    groups: dict[tuple[str, int], list[dict[str, Any]]] = {}
    used = 0

    for position, sample in enumerate(samples):
        if not isinstance(sample, dict):
            violations.append({"code": Code.INVALID_SCHEMA.value, "message": f"Muestra {position} no es un objeto."})
            continue
        unknown = set(sample) - _SAMPLE_KEYS
        if unknown:
            violations.append({"code": Code.INVALID_SCHEMA.value, "message": "Propiedades no reconocidas en una muestra."})
        variant = sample.get("variant")
        file_size = sample.get("file_size_bytes")
        if not isinstance(variant, str) or not variant:
            violations.append({"code": Code.INVALID_SCHEMA.value, "message": f"Muestra {position} sin variante."})
            continue
        if not _is_number(file_size) or file_size < 0:
            violations.append({"code": Code.INVALID_SCHEMA.value, "message": f"Muestra {position} sin tamano valido."})
            continue
        groups.setdefault((variant, int(file_size)), []).append(sample)
        used += 1

    summaries: list[dict[str, Any]] = []
    for (variant, file_size), members in sorted(groups.items()):
        durations = [float(m["duration_ms"]) for m in members if _is_number(m.get("duration_ms")) and m["duration_ms"] > 0]
        peaks = [int(m["peak_rss_bytes"]) for m in members if _is_number(m.get("peak_rss_bytes")) and m["peak_rss_bytes"] >= 0]
        integrity = [m.get("integrity_ok") for m in members if "integrity_ok" in m]

        speed_bytes_per_s: float | None = None
        speed_note: str | None = None
        if durations:
            median_seconds = statistics.median(durations) / 1000.0
            if median_seconds > 0:
                speed_bytes_per_s = round(file_size / median_seconds, 3)
            else:  # pragma: no cover - durations filtra > 0
                speed_note = "Duracion mediana nula: velocidad no calculable."
        else:
            speed_note = "Sin muestras de duracion validas."

        summaries.append(
            {
                "variant": variant,
                "file_size_bytes": file_size,
                "sample_size": len(members),
                "duration_ms_min": round(min(durations), 3) if durations else None,
                "duration_ms_median": round(statistics.median(durations), 3) if durations else None,
                "duration_ms_max": round(max(durations), 3) if durations else None,
                "content_speed_bytes_per_s": speed_bytes_per_s,
                "content_speed_note": speed_note,
                "peak_rss_bytes_median": int(statistics.median(peaks)) if peaks else None,
                "peak_rss_bytes_max": max(peaks) if peaks else None,
                "integrity_ok_count": sum(1 for value in integrity if value is True),
                "integrity_sample_count": len(integrity),
            }
        )

    return {
        "exported_sample_count": used,
        "rejected_sample_count": len(samples) - used,
        "group_count": len(summaries),
        "groups": summaries,
        "violations": violations,
        "violation_count": len(violations),
    }
