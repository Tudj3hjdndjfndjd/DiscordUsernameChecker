#!/usr/bin/env python3
"""Render paper/relative-identity-report.md to PDF.

Pure-Python pipeline (no system LaTeX/Pango needed):
  python-markdown -> styled HTML -> xhtml2pdf (ReportLab), embedding the
system DejaVu faces.  DejaVu Sans covers every non-ASCII glyph the paper
uses; DejaVu Sans Mono lacks only U+2139 (information source, which occurs
inside verbatim CI-log excerpts) — inside <pre>/<code> content it is
substituted so no glyph renders as a notdef box.

Usage: python3 paper/md2pdf.py
"""
import re

import markdown
from xhtml2pdf import pisa

MD_PATH = "paper/relative-identity-report.md"
PDF_PATH = "paper/relative-identity-report.pdf"

FONT_DIR = "paper/fonts"  # vendored DejaVu faces (see fonts/README.md); the
# sandbox forbids reading /usr/share/fonts, and vendoring makes the build
# reproducible on any machine.
# DejaVu Sans Mono lacks this glyph; it only occurs in verbatim log excerpts.
MONO_MISSING = {"\u2139": "i"}  # ℹ -> i

CSS = """
@font-face { font-family: "DejaVu"; src: url('%(F)s/DejaVuSans.ttf'); }
@font-face { font-family: "DejaVu"; src: url('%(F)s/DejaVuSans-Bold.ttf'); font-weight: bold; }
@font-face { font-family: "DejaVuMono"; src: url('%(F)s/DejaVuSansMono.ttf'); }
@font-face { font-family: "DejaVuMono"; src: url('%(F)s/DejaVuSansMono-Bold.ttf'); font-weight: bold; }

@page {
  size: a4 portrait;
  margin: 46pt 40pt 60pt 40pt;
  @frame footer_frame {
    -pdf-frame-content: footer_content;
    left: 40pt; width: 515pt; top: 806pt; height: 20pt;
  }
}

body { font-family: "DejaVu"; font-size: 9.5pt; line-height: 1.45; color: #1f2328; }

h1 { font-size: 15pt; font-weight: bold; color: #0550ae; margin: 6pt 0 8pt 0; }
h2 { font-size: 12.5pt; font-weight: bold; color: #0550ae;
     border-bottom: 0.7pt solid #b6c2cf; margin: 14pt 0 6pt 0; padding-bottom: 2pt; }
h3 { font-size: 10.5pt; font-weight: bold; color: #1f2328; margin: 10pt 0 4pt 0; }

p { margin: 4pt 0; }
ul, ol { margin: 3pt 0 6pt 0; }
li { margin: 2pt 0; }

/* no italic face is installed: render emphasis as bold */
em, i { font-style: normal; font-weight: bold; }

a { color: #0969da; text-decoration: underline; }

code { font-family: "DejaVuMono"; font-size: 8.5pt; background-color: #f2f4f7; }
pre  { font-family: "DejaVuMono"; font-size: 8.5pt; line-height: 1.3;
       background-color: #f6f8fa; border: 0.6pt solid #d0d7de;
       padding: 6pt; margin: 6pt 0; }
pre code { background-color: #f6f8fa; }

table { width: 100%%; border-collapse: collapse; margin: 6pt 0; font-size: 8.4pt; }
th { background-color: #e7ebef; font-weight: bold; }
th, td { border: 0.5pt solid #b6c2cf; padding: 3pt 4pt; }

blockquote { border-left: 2pt solid #b6c2cf; color: #424a53;
             padding: 2pt 0 2pt 8pt; margin: 5pt 0 5pt 4pt; }

hr { border: 0.4pt solid #b6c2cf; margin: 10pt 0; }

#footer_content { font-size: 8pt; color: #6e7781; text-align: center; }
""" % {"F": FONT_DIR}


def sanitize_code(html: str) -> str:
    """Substitute glyphs missing from DejaVu Sans Mono inside pre/code."""
    def fix(m: re.Match) -> str:
        seg = m.group(0)
        for bad, good in MONO_MISSING.items():
            seg = seg.replace(bad, good)
        return seg
    html = re.sub(r"<pre>.*?</pre>", fix, html, flags=re.S)
    html = re.sub(r"<code>[^<]*</code>", fix, html)
    return html


def build_html(md_text: str) -> str:
    body = markdown.markdown(md_text, extensions=["tables", "fenced_code"])
    body = sanitize_code(body)
    footer = ('<div id="footer_content">Identity, Relatively — '
              "page <pdf:pagenumber> of <pdf:pagecount></div>")
    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>{CSS}</style></head>
<body>
{body}
{footer}
</body></html>"""


def main() -> None:
    md_text = open(MD_PATH, encoding="utf-8").read()
    html = build_html(md_text)
    with open(PDF_PATH, "wb") as out:
        result = pisa.CreatePDF(html, dest=out, encoding="utf-8")
    errors = result.err
    from pypdf import PdfReader
    n_pages = len(PdfReader(PDF_PATH).pages)
    print(f"errors={errors}  pages={n_pages}  ->  {PDF_PATH}")
    if errors:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
