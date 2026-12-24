"""Glyph-token repair for PDF text extraction.

Some PDFs expose only glyph names for their digits. pypdf returned
``/one.indic/zero.indicm long`` for ``10 cm long`` and ``/decimal.arabic``
for the decimal point; the extracted text has to be repaired before it is
chunked, or every number in the source is unreadable.
"""

from __future__ import annotations

import sys
import types

from research_shared.fulltext import extract_text, normalise_glyph_tokens


def test_digit_glyphs_map_and_keep_the_unit_suffix():
    assert normalise_glyph_tokens("/one.indic/zero.indicm long") == "10m long"
    assert normalise_glyph_tokens("/four.indic thick sticks") == "4 thick sticks"
    assert normalise_glyph_tokens("/zero.indiccm") == "0cm"
    assert normalise_glyph_tokens("/two.indic /three.indic /five.indic") == "2 3 5"


def test_decimal_and_unknown_glyphs():
    assert normalise_glyph_tokens("1/decimal.arabic5 litres") == "1.5 litres"
    assert normalise_glyph_tokens("a /unknown.indic b") == "a  b"


def test_plain_text_is_untouched():
    text = "Nothing here: 10 cm, 2 m, a dash - and /paths/like/this."
    assert normalise_glyph_tokens(text) == text


def test_empty_inputs_stay_empty():
    assert normalise_glyph_tokens(None) is None
    assert normalise_glyph_tokens("") == ""


def test_pdf_extraction_path_normalises(monkeypatch):
    import research_shared.fulltext as ft

    monkeypatch.setattr(ft, "_extract_pdf_docling", lambda data: None)

    class _Page:
        def extract_text(self):
            return "Use /four.indic thick sticks, /one.indic/decimal.arabic5 m apart"

    class _PdfReader:
        def __init__(self, stream):
            self.pages = [_Page()]

    monkeypatch.setitem(sys.modules, "pypdf",
                        types.SimpleNamespace(PdfReader=_PdfReader))

    text = extract_text(b"%PDF-1.4 fake", "pdf")
    assert text is not None
    assert "4 thick sticks" in text
    assert "1.5 m apart" in text
    assert ".indic" not in text
