"""INV-L01: local synthetic hashing, never imported by the Flutter runtime."""
import csv
import hashlib
import tempfile
import time
import tracemalloc
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "evidencias" / "investigacion" / "inv-l01-results.csv"
MIB = 1024 * 1024
BLOCK = bytes(range(256)) * 4096


def digest_file(path: Path, variant: str) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        if variant == "full":
            content = source.read()
            digest.update(content)
        else:
            while chunk := source.read(64 * 1024):
                digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    rows = []
    with tempfile.TemporaryDirectory(prefix="localdrop-inv-l01-") as temp:
        for size_mib in (1, 10, 50):
            fixture = Path(temp) / f"{size_mib}mib.bin"
            with fixture.open("wb") as target:
                for _ in range(size_mib):
                    target.write(BLOCK)
            expected = digest_file(fixture, "stream")
            for repetition in range(1, 4):
                for variant in ("full", "stream"):
                    tracemalloc.start()
                    started = time.perf_counter_ns()
                    actual = digest_file(fixture, variant)
                    elapsed_ns = time.perf_counter_ns() - started
                    _, peak = tracemalloc.get_traced_memory()
                    tracemalloc.stop()
                    row = {
                        "size_mib": size_mib,
                        "repetition": repetition,
                        "variant": variant,
                        "elapsed_ns": elapsed_ns,
                        "python_heap_peak_bytes": peak,
                        "sha256_match": actual == expected,
                    }
                    rows.append(row)
                    print(row)
                    if actual != expected:
                        raise AssertionError("SHA-256 mismatch")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    main()
