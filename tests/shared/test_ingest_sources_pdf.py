"""Local source ingest accepts .pdf files (SAIMON-PDF-DOCLING-1)."""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

_PATH = Path(__file__).resolve().parents[2] / "scripts" / "ingest_sources.py"
_spec = importlib.util.spec_from_file_location("ingest_sources_under_test", _PATH)
_mod = importlib.util.module_from_spec(_spec)
assert _spec and _spec.loader
sys.modules["ingest_sources_under_test"] = _mod
_spec.loader.exec_module(_mod)


def test_pdf_is_not_skipped() -> None:
    assert ".pdf" not in _mod.SKIP_SUFFIX


def test_pdf_is_listed_by_iter_files(tmp_path) -> None:
    (tmp_path / "doc.pdf").write_bytes(b"%PDF-1.4 fake")
    (tmp_path / "note.md").write_text("# hi", encoding="utf-8")
    src = _mod.Source("t", str(tmp_path), "t", "doc", "t")
    names = [p.name for p in _mod.iter_files(src)]
    assert "doc.pdf" in names
    assert "note.md" in names
