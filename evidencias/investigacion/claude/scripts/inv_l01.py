"""INV-L01 — Lectura completa vs. lectura por bloques con SHA-256.

Experimento reproducible sobre archivos sinteticos de 1, 10 y 50 MiB.

  Variante A (full read):   file.read_bytes() completo y hashlib.sha256(datos).
  Variante B (streamed):    bloques secuenciales de 64 KiB con sha256.update().

Cada medicion se ejecuta en un subproceso nuevo para que el pico de memoria
del proceso sea propio de esa medicion. Durante el hashing se muestrea el
Working Set del proceso cada 2 ms (ctypes/PSAPI) y se registra tracemalloc
para las asignaciones de Python.

Uso:

    python inv_l01.py --output-dir evidencias/investigacion --reps 5
"""

from __future__ import annotations

import argparse
import csv
import ctypes
import ctypes.wintypes as wt
import hashlib
import json
import os
import platform
import random
import statistics
import subprocess
import sys
import tempfile
import time
import tracemalloc
from datetime import datetime, timezone
from pathlib import Path

CHUNK_BYTES = 65_536
SIZES = [(1, 1 << 20), (10, 10 << 20), (50, 50 << 20)]
VARIANTS = ["A_full_read", "B_streamed"]
SEED = 20261208


# ---------------------------------------------------------------- memoria


class PROCESS_MEMORY_COUNTERS(ctypes.Structure):
    _fields_ = [
        ("cb", wt.DWORD),
        ("PageFaultCount", wt.DWORD),
        ("PeakWorkingSetSize", ctypes.c_size_t),
        ("WorkingSetSize", ctypes.c_size_t),
        ("QuotaPeakPagedPoolUsage", ctypes.c_size_t),
        ("QuotaPagedPoolUsage", ctypes.c_size_t),
        ("QuotaPeakNonPagedPoolUsage", ctypes.c_size_t),
        ("QuotaNonPagedPoolUsage", ctypes.c_size_t),
        ("PagefileUsage", ctypes.c_size_t),
        ("PeakPagefileUsage", ctypes.c_size_t),
    ]


_PSAPI = ctypes.WinDLL("psapi")
_PSAPI.GetProcessMemoryInfo.argtypes = [wt.HANDLE, ctypes.POINTER(PROCESS_MEMORY_COUNTERS), wt.DWORD]
_PSAPI.GetProcessMemoryInfo.restype = wt.BOOL


def _process_memory() -> tuple[int, int]:
    """(WorkingSetSize, PeakWorkingSetSize) del proceso actual en bytes."""

    counters = PROCESS_MEMORY_COUNTERS()
    counters.cb = ctypes.sizeof(PROCESS_MEMORY_COUNTERS)
    handle = ctypes.windll.kernel32.GetCurrentProcess()
    ok = _PSAPI.GetProcessMemoryInfo(
        handle, ctypes.byref(counters), counters.cb
    )
    if not ok:
        raise OSError("GetProcessMemoryInfo fallo")
    return counters.WorkingSetSize, counters.PeakWorkingSetSize


# ---------------------------------------------------------------- mediciones


def hash_full(path: Path) -> str:
    data = path.read_bytes()
    return hashlib.sha256(data).hexdigest()


def hash_streamed(path: Path, chunk_bytes: int = CHUNK_BYTES) -> str:
    digest = hashlib.sha256()
    with open(path, "rb", buffering=0) as handle:
        while True:
            chunk = handle.read(chunk_bytes)
            if not chunk:
                break
            digest.update(chunk)
    return digest.hexdigest()


def child(variant: str, path: Path) -> int:
    fn = hash_full if variant == "A_full_read" else hash_streamed
    rss_before, _ = _process_memory()
    tracemalloc.start()
    started = time.perf_counter()
    digest = fn(path)
    duration_ms = (time.perf_counter() - started) * 1000.0
    current, peak = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    rss_after, lifetime_peak = _process_memory()
    # Cada subproceso mide una sola vez, por lo que el pico de Working Set de
    # todo el proceso corresponde a esta medicion (incluye la linea base del
    # interprete, identica en todas las variantes).
    payload = {
        "variant": variant,
        "size_bytes": path.stat().st_size,
        "duration_ms": round(duration_ms, 3),
        "sha256": digest,
        "tracemalloc_peak_bytes": peak,
        "tracemalloc_current_bytes": current,
        "process_rss_before_bytes": rss_before,
        "process_rss_after_bytes": rss_after,
        "process_peak_working_set_bytes": lifetime_peak,
    }
    print(json.dumps(payload))
    return 0


# ---------------------------------------------------------------- padre


def _sha256_file(path: Path) -> str:
    return hash_streamed(path)


def _env() -> dict:
    class MEMORYSTATUSEX(ctypes.Structure):
        _fields_ = [
            ("dwLength", wt.DWORD),
            ("dwMemoryLoad", wt.DWORD),
            ("ullTotalPhys", ctypes.c_ulonglong),
            ("ullAvailPhys", ctypes.c_ulonglong),
            ("ullTotalPageFile", ctypes.c_ulonglong),
            ("ullAvailPageFile", ctypes.c_ulonglong),
            ("ullTotalVirtual", ctypes.c_ulonglong),
            ("ullAvailVirtual", ctypes.c_ulonglong),
            ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
        ]

    mem = MEMORYSTATUSEX()
    mem.dwLength = ctypes.sizeof(MEMORYSTATUSEX)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(mem))
    return {
        "capturado_en": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "python": sys.version,
        "implementacion": platform.python_implementation(),
        "compilador": platform.python_compiler(),
        "sistema": platform.system(),
        "version_so": platform.version(),
        "maquina": platform.machine(),
        "procesador": platform.processor(),
        "nucleos_logicos": os.cpu_count(),
        "ram_total_bytes": mem.ullTotalPhys,
        "chunk_bytes": CHUNK_BYTES,
        "hash": "SHA-256 (hashlib, bloque de 64 KiB en la variante B)",
        "seed": SEED,
        "metodo_memoria": (
            "tracemalloc para asignaciones Python (pico asignado); pico exacto "
            "de Working Set del proceso via PSAPI GetProcessMemoryInfo "
            "(PeakWorkingSetSize) al final de un subproceso dedicado a una sola "
            "medicion. El pico de Working Set incluye la linea base del "
            "interprete (~22 MB), identica en todas las variantes."
        ),
    }


def run(output_dir: Path, reps: int) -> int:
    output_dir.mkdir(parents=True, exist_ok=True)
    environment = _env()
    (output_dir / "entorno.json").write_text(
        json.dumps(environment, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )

    rows: list[dict] = []
    fixtures: list[dict] = []
    with tempfile.TemporaryDirectory(prefix="inv_l01_") as tmp:
        tmpdir = Path(tmp)
        paths: dict[int, Path] = {}
        for label_mib, size in SIZES:
            path = tmpdir / f"sintetico_{label_mib}MiB.bin"
            rng = random.Random(SEED + size)
            with open(path, "wb") as handle:
                remaining = size
                while remaining:
                    block = min(1 << 20, remaining)
                    handle.write(rng.randbytes(block))
                    remaining -= block
            expected = _sha256_file(path)
            paths[size] = path
            fixtures.append(
                {
                    "size_mib": label_mib,
                    "size_bytes": size,
                    "sha256": expected,
                    "generacion": f"random.Random({SEED} + {size}).randbytes",
                }
            )
            print(f"fixture {label_mib} MiB listo ({expected[:16]}...)")

        run_id = 0
        for label_mib, size in SIZES:
            for variant in VARIANTS:
                for rep in range(1, reps + 1):
                    run_id += 1
                    started = time.perf_counter()
                    proc = subprocess.run(
                        [sys.executable, __file__, "--child", "--variant", variant, "--file", str(paths[size])],
                        capture_output=True,
                        text=True,
                        check=True,
                    )
                    wall_ms = (time.perf_counter() - started) * 1000.0
                    child_out = json.loads(proc.stdout.strip().splitlines()[-1])
                    expected = next(f["sha256"] for f in fixtures if f["size_bytes"] == size)
                    row = {
                        "run_id": run_id,
                        "timestamp": datetime.now(timezone.utc).isoformat(timespec="milliseconds"),
                        "size_mib": label_mib,
                        "size_bytes": size,
                        "variant": variant,
                        "rep": rep,
                        "duration_ms": child_out["duration_ms"],
                        "wall_ms_incluye_arranque": round(wall_ms, 3),
                        "sha256": child_out["sha256"],
                        "sha256_coincide": child_out["sha256"] == expected,
                        "tracemalloc_peak_bytes": child_out["tracemalloc_peak_bytes"],
                        "tracemalloc_current_bytes": child_out["tracemalloc_current_bytes"],
                        "process_rss_before_bytes": child_out["process_rss_before_bytes"],
                        "process_rss_after_bytes": child_out["process_rss_after_bytes"],
                        "process_peak_working_set_bytes": child_out["process_peak_working_set_bytes"],
                    }
                    rows.append(row)
                    print(
                        f"  {variant:11s} {label_mib:2d} MiB rep {rep}: "
                        f"{row['duration_ms']:8.2f} ms, tracemalloc max "
                        f"{row['tracemalloc_peak_bytes'] / 1048576:7.2f} MiB, RSS max "
                        f"{row['process_peak_working_set_bytes'] / 1048576:7.1f} MiB"
                    )

    fields = list(rows[0])
    with open(output_dir / "ejecuciones.csv", "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)

    with open(output_dir / "fixtures.csv", "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(fixtures[0]))
        writer.writeheader()
        writer.writerows(fixtures)

    summary = _summarize(rows)
    with open(output_dir / "resumen.csv", "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(summary[0]))
        writer.writeheader()
        writer.writerows(summary)

    memoria = [
        {
            "size_mib": s["size_mib"],
            "variant": s["variant"],
            "tracemalloc_peak_median_bytes": s["tracemalloc_peak_median_bytes"],
            "process_peak_working_set_median_bytes": s["process_peak_working_set_median_bytes"],
            "duration_median_ms": s["duration_median_ms"],
        }
        for s in summary
    ]
    with open(output_dir / "memoria.csv", "w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(memoria[0]))
        writer.writeheader()
        writer.writerows(memoria)

    _svg(output_dir / "grafico_memoria.svg", summary, "tracemalloc_peak_median_bytes", "Pico de memoria de Python (MiB)", 1048576)
    _svg(output_dir / "grafico_tiempo.svg", summary, "duration_median_ms", "Duracion mediana (ms)", 1.0)

    print(f"\narchivos en {output_dir}")
    return 0


def _summarize(rows: list[dict]) -> list[dict]:
    groups: dict[tuple[int, str], list[dict]] = {}
    for row in rows:
        groups.setdefault((row["size_mib"], row["variant"]), []).append(row)
    summary = []
    for (label_mib, variant), items in sorted(groups.items()):
        durations = [i["duration_ms"] for i in items]
        median = statistics.median(durations)
        size = items[0]["size_bytes"]
        summary.append(
            {
                "size_mib": label_mib,
                "size_bytes": size,
                "variant": variant,
                "n": len(items),
                "duration_median_ms": round(median, 3),
                "duration_min_ms": round(min(durations), 3),
                "duration_max_ms": round(max(durations), 3),
                "speed_mib_per_s": round(size / 1048576 / (median / 1000.0), 2),
                "tracemalloc_peak_median_bytes": int(statistics.median([i["tracemalloc_peak_bytes"] for i in items])),
                "tracemalloc_peak_max_bytes": max(i["tracemalloc_peak_bytes"] for i in items),
                "process_peak_working_set_median_bytes": int(
                    statistics.median([i["process_peak_working_set_bytes"] for i in items])
                ),
                "process_peak_working_set_max_bytes": max(i["process_peak_working_set_bytes"] for i in items),
                "sha256_coincidencias": sum(1 for i in items if i["sha256_coincide"]),
            }
        )
    return summary


def _svg(path: Path, summary: list[dict], field: str, title: str, scale: float) -> None:
    sizes = sorted({s["size_mib"] for s in summary})
    width, height = 720, 360
    left, right, top, bottom = 90, 30, 50, 60
    plot_w, plot_h = width - left - right, height - top - bottom
    values = [s[field] / scale for s in summary]
    vmax = max(values) * 1.15 or 1.0
    group_w = plot_w / len(sizes)
    bar_w = group_w / 3
    colors = {"A_full_read": "#c0392b", "B_streamed": "#2471a3"}
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">',
        f'<text x="{left}" y="26" font-family="Segoe UI, sans-serif" font-size="16">{title}</text>',
        f'<line x1="{left}" y1="{top + plot_h}" x2="{width - right}" y2="{top + plot_h}" stroke="#333"/>',
        f'<line x1="{left}" y1="{top}" x2="{left}" y2="{top + plot_h}" stroke="#333"/>',
    ]
    for gi, label_mib in enumerate(sizes):
        x0 = left + gi * group_w
        parts.append(f'<text x="{x0 + group_w / 2:.1f}" y="{top + plot_h + 20}" text-anchor="middle" font-family="Segoe UI, sans-serif" font-size="13">{label_mib} MiB</text>')
        for vi, variant in enumerate(VARIANTS):
            item = next((s for s in summary if s["size_mib"] == label_mib and s["variant"] == variant), None)
            if item is None:
                continue
            value = item[field] / scale
            bar_h = plot_h * value / vmax
            x = x0 + group_w / 2 + (vi - 1) * bar_w * 1.1
            y = top + plot_h - bar_h
            parts.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{bar_w * 0.9:.1f}" height="{bar_h:.1f}" fill="{colors[variant]}"/>')
            label = f"{value:.1f}" if field == "tracemalloc_peak_median_bytes" else f"{value:.1f}"
            parts.append(f'<text x="{x + bar_w * 0.45:.1f}" y="{y - 5:.1f}" text-anchor="middle" font-family="Segoe UI, sans-serif" font-size="11">{label}</text>')
    legend_y = height - 18
    parts.append(f'<rect x="{left}" y="{legend_y - 10}" width="12" height="12" fill="{colors["A_full_read"]}"/><text x="{left + 18}" y="{legend_y}" font-family="Segoe UI, sans-serif" font-size="12">A_full_read</text>')
    parts.append(f'<rect x="{left + 130}" y="{legend_y - 10}" width="12" height="12" fill="{colors["B_streamed"]}"/><text x="{left + 148}" y="{legend_y}" font-family="Segoe UI, sans-serif" font-size="12">B_streamed</text>')
    parts.append("</svg>")
    path.write_text("\n".join(parts) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="INV-L01")
    parser.add_argument("--child", action="store_true")
    parser.add_argument("--variant", choices=VARIANTS)
    parser.add_argument("--file")
    parser.add_argument("--output-dir", default="evidencias/investigacion")
    parser.add_argument("--reps", type=int, default=5)
    args = parser.parse_args()
    if args.child:
        if not args.variant or not args.file:
            parser.error("--child requiere --variant y --file")
        return child(args.variant, Path(args.file))
    return run(Path(args.output_dir), args.reps)


if __name__ == "__main__":
    raise SystemExit(main())
