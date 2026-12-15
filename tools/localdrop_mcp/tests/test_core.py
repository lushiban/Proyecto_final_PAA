"""Comprobaciones unitarias con unittest (sin dependencias extra).

    python -m unittest discover -s tests -v
"""

from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from localdrop_mcp import integrity, manifests, metrics, policy, recovery  # noqa: E402
from localdrop_mcp.catalog import get_case, load_catalog  # noqa: E402
from localdrop_mcp.contracts import Code  # noqa: E402
from localdrop_mcp.policy import PolicyError  # noqa: E402

FIXTURES = Path(__file__).resolve().parents[1] / "fixtures"


class PolicyTests(unittest.TestCase):
    def test_rejects_traversal_and_separators(self) -> None:
        for bad in ["..", "../etc", "a/b", "a\\b", "c:ads", "x" * 65, ""]:
            with self.subTest(bad=bad), self.assertRaises(PolicyError):
                policy.validate_id(bad, "case_id")

    def test_accepts_documented_pattern(self) -> None:
        for good in ["file_01", "ABC-def_9", "a"]:
            self.assertEqual(policy.validate_id(good, "case_id"), good)

    def test_rejects_bool_and_non_int(self) -> None:
        for bad in [True, False, 1.0, "1"]:
            with self.subTest(bad=bad), self.assertRaises(PolicyError):
                policy.require_int(bad, "limit", 1, 50)

    def test_rejects_symlink_component(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "cases").mkdir()
            real = root / "real_case"
            real.mkdir()
            link = root / "cases" / "linked"
            try:
                os.symlink(real, link, target_is_directory=True)
            except (OSError, NotImplementedError):
                self.skipTest("La plataforma no permite crear symlinks sin privilegios.")
            with self.assertRaises(PolicyError) as ctx:
                policy.case_dir(root, "linked")
            self.assertEqual(ctx.exception.code, Code.ACCESS_DENIED)


class IntegrityTests(unittest.TestCase):
    def test_hash_rejects_file_over_budget(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "blob"
            path.write_bytes(b"1234")
            with patch.object(integrity, "MAX_FILE_BYTES", 3), self.assertRaises(PolicyError) as ctx:
                integrity.hash_file(path)
            self.assertEqual(ctx.exception.code, Code.LIMIT_EXCEEDED)

    def test_hash_matches_hashlib_and_counts_chunks(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "blob"
            data = bytes(range(256)) * 1000  # 256,000 bytes
            path.write_bytes(data)
            info = integrity.hash_file(path, chunk_bytes=65_536)
            import hashlib

            self.assertEqual(info["sha256"], hashlib.sha256(data).hexdigest())
            self.assertEqual(info["size_bytes"], len(data))
            self.assertEqual(info["chunks"], 4)

    def test_empty_file_digest(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "empty"
            path.write_bytes(b"")
            info = integrity.hash_file(path)
            self.assertEqual(info["sha256"], integrity.EMPTY_SHA256)
            self.assertEqual(info["chunks"], 0)


class ManifestTests(unittest.TestCase):
    def test_valid_manifest_passes(self) -> None:
        raw = (FIXTURES / "cases" / "integridad_ok" / "manifest.json").read_bytes()
        summary = manifests.validate_manifest(manifests.parse_manifest(raw), "integridad_ok")
        self.assertEqual(summary["violation_count"], 0)

    def test_invalid_manifest_reports_violations(self) -> None:
        raw = (FIXTURES / "cases" / "manifest_invalido" / "manifest.json").read_bytes()
        summary = manifests.validate_manifest(manifests.parse_manifest(raw), "manifest_invalido")
        self.assertGreater(summary["violation_count"], 0)
        valid = json.loads((FIXTURES / "cases" / "integridad_ok" / "manifest.json").read_bytes())
        valid["files"][0]["blocks"][0]["index"] = False
        summary = manifests.validate_manifest(valid, "integridad_ok")
        self.assertEqual(summary["violation_count"], 1)

    def test_duplicate_json_keys_rejected(self) -> None:
        with self.assertRaises(PolicyError) as ctx:
            manifests.parse_manifest(b'{"case_id":"a","case_id":"b"}')
        self.assertEqual(ctx.exception.code, Code.INVALID_SCHEMA)

    def test_nan_rejected(self) -> None:
        with self.assertRaises(PolicyError):
            manifests.parse_manifest(b'{"a": NaN}')

    def test_block_count_formula(self) -> None:
        self.assertEqual(manifests.blocks_for_size(0), 0)
        self.assertEqual(manifests.blocks_for_size(1), 1)
        self.assertEqual(manifests.blocks_for_size(policy.BLOCK_SIZE), 1)
        self.assertEqual(manifests.blocks_for_size(policy.BLOCK_SIZE + 1), 2)
        self.assertEqual(manifests.blocks_for_size(524_288_000), 250)


class RecoveryTests(unittest.TestCase):
    def test_valid_trace_passes(self) -> None:
        raw = (FIXTURES / "cases" / "recuperacion_500" / "trace.json").read_bytes()
        summary = recovery.inspect_trace(recovery.parse_trace(raw), "recuperacion_500", "file_01")
        self.assertEqual(summary["violation_count"], 0, summary["violations"])
        self.assertEqual(summary["declared_offset_bytes"], 367_001_600)
        self.assertEqual(summary["durable_blocks"], 175)
        self.assertEqual(summary["remaining_blocks"], 75)

    def test_invalid_trace_flags_checkpoint(self) -> None:
        raw = (FIXTURES / "cases" / "recuperacion_invalida" / "trace.json").read_bytes()
        summary = recovery.inspect_trace(recovery.parse_trace(raw), "recuperacion_invalida", "file_01")
        self.assertGreater(summary["violation_count"], 0)
        valid = json.loads((FIXTURES / "cases" / "recuperacion_500" / "trace.json").read_bytes())
        resumed = next(event for event in valid["events"] if event["event"] == "session_resumed")
        valid["events"].remove(resumed)
        valid["events"].insert(0, resumed)
        summary = recovery.inspect_trace(valid, "recuperacion_500", "file_01")
        self.assertGreater(summary["violation_count"], 0)


class MetricsTests(unittest.TestCase):
    def test_summary_uses_exported_samples(self) -> None:
        raw = (FIXTURES / "cases" / "metricas_demo" / "metrics.json").read_bytes()
        summary = metrics.summarize(metrics.parse_metrics(raw), "metricas_demo")
        self.assertEqual(summary["exported_sample_count"], 12)
        self.assertEqual(summary["group_count"], 4)
        for group in summary["groups"]:
            self.assertEqual(group["sample_size"], 3)
            self.assertIsNotNone(group["duration_ms_median"])
            self.assertIsNotNone(group["content_speed_bytes_per_s"])


class CatalogTests(unittest.TestCase):
    def test_rejects_catalog_symlink_outside_root(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            link = Path(tmp) / "catalog.json"
            try:
                link.symlink_to(FIXTURES / "catalog.json")
            except (OSError, NotImplementedError):
                self.skipTest("La plataforma no permite crear symlinks sin privilegios.")
            with self.assertRaises(PolicyError) as ctx:
                load_catalog(link.parent)
            self.assertEqual(ctx.exception.code, Code.ACCESS_DENIED)

    def test_rejects_hardlinked_catalog(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            original = root / "original.json"
            original.write_bytes((FIXTURES / "catalog.json").read_bytes())
            os.link(original, root / "catalog.json")
            with self.assertRaises(PolicyError) as ctx:
                load_catalog(root)
            self.assertEqual(ctx.exception.code, Code.ACCESS_DENIED)

    def test_catalog_loads_and_unknown_case_raises(self) -> None:
        catalog = load_catalog(FIXTURES)
        self.assertIn("integridad_ok", catalog)
        with self.assertRaises(PolicyError) as ctx:
            get_case(catalog, "no_existe")
        self.assertEqual(ctx.exception.code, Code.CASE_NOT_FOUND)

    def test_catalog_is_valid_json(self) -> None:
        document = json.loads((FIXTURES / "catalog.json").read_text(encoding="utf-8"))
        self.assertTrue(document["fixtures_are_synthetic"])

    def test_v2_synthetic_fixtures_pass_contracts(self) -> None:
        catalog = load_catalog(FIXTURES)
        for case_id in ("v2_integridad_bloques", "v2_recuperacion_pausa", "v2_metricas_bloques"):
            self.assertIn(case_id, catalog)
        m_summary = manifests.validate_manifest(
            manifests.parse_manifest((FIXTURES / "cases" / "v2_integridad_bloques" / "manifest.json").read_bytes()),
            "v2_integridad_bloques",
        )
        self.assertEqual(m_summary["violation_count"], 0)
        r_summary = recovery.inspect_trace(
            recovery.parse_trace((FIXTURES / "cases" / "v2_recuperacion_pausa" / "trace.json").read_bytes()),
            "v2_recuperacion_pausa",
            "file_01",
        )
        self.assertEqual(r_summary["violation_count"], 0)
        self.assertEqual(r_summary["durable_blocks"], 5)
        self.assertEqual(r_summary["remaining_blocks"], 5)
        metrics_summary = metrics.summarize(
            metrics.parse_metrics((FIXTURES / "cases" / "v2_metricas_bloques" / "metrics.json").read_bytes()),
            "v2_metricas_bloques",
        )
        self.assertEqual(metrics_summary["exported_sample_count"], 15)
        self.assertEqual(metrics_summary["group_count"], 3)


if __name__ == "__main__":
    unittest.main()
