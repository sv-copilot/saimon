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


def test_read_document_text_pdf_goes_through_extractor(tmp_path, monkeypatch) -> None:
    import types

    fake_dc = types.ModuleType("docling.document_converter")

    class _Doc:
        def export_to_markdown(self) -> str:
            return "## PDF via docling"

    class _Res:
        document = _Doc()

    class _Conv:
        def convert(self, source) -> _Res:
            return _Res()

    fake_dc.DocumentConverter = _Conv
    monkeypatch.setitem(sys.modules, "docling", types.ModuleType("docling"))
    monkeypatch.setitem(sys.modules, "docling.document_converter", fake_dc)
    p = tmp_path / "x.pdf"
    p.write_bytes(b"%PDF-1.4 fake")
    assert "PDF via docling" in _mod._read_document_text(p)


def test_read_document_text_markdown_unchanged(tmp_path) -> None:
    p = tmp_path / "x.md"
    p.write_text("# hi", encoding="utf-8")
    assert _mod._read_document_text(p) == "# hi"
