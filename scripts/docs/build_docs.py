#!/usr/bin/env python3
# © 2026 Bassam S Faraj Jr. All rights reserved.
#
# Builds the Word (for Pages), PDF and Excel (for Numbers) files for BLUEPRINTS.md and
# NEXT-PHASE.md into deliverables/. Run from the repository root:
#
#   python3 scripts/docs/build_docs.py
#
# Needs pandoc, python-docx and openpyxl, plus LibreOffice for the PDFs. If soffice is not on
# the PATH, set SOFFICE to the command that runs it. The blueprint's diagrams come from
# deliverables/diagrams (made by scripts/docs/render-mermaid.cjs).
#
# Pages, Numbers and Keynote open .docx, .xlsx and .pptx files directly. The native
# .pages, .numbers and .key formats are written only by those apps on a Mac.

import os
import re
import shlex
import subprocess
import tempfile
from pathlib import Path

import openpyxl
from docx import Document
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "deliverables"
NAVY, RULE, HEAD_FILL = "14213D", "C9D3E3", "E8EEF6"
SOFFICE = shlex.split(os.environ.get("SOFFICE", "soffice"))
CAPTIONS = ["Figure 1. Package blueprint", "Figure 2. Build blueprint"]


def sh(cmd):
    subprocess.run(cmd, check=True, cwd=ROOT)


def reference_docx(path: Path) -> None:
    """Pandoc's own Word styles, with US Letter pages and the document's fonts and colours."""
    sh(["pandoc", "-o", str(path), "--print-default-data-file", "reference.docx"])
    doc = Document(str(path))
    for sec in doc.sections:
        sec.page_width, sec.page_height = Inches(8.5), Inches(11)
        sec.left_margin = sec.right_margin = Inches(0.9)
        sec.top_margin = sec.bottom_margin = Inches(0.9)
    for name, size, bold, color in [
        ("Normal", 10.5, None, None),
        ("Body Text", 10.5, None, None),
        ("First Paragraph", 10.5, None, None),
        ("Compact", 10, None, None),
        ("Title", 24, True, NAVY),
        ("Heading 1", 16, True, NAVY),
        ("Heading 2", 13, True, NAVY),
        ("Heading 3", 11.5, True, NAVY),
    ]:
        try:
            style = doc.styles[name]
        except KeyError:
            continue
        style.font.name = "Calibri"
        style.font.size = Pt(size)
        if bold is not None:
            style.font.bold = bold
        if color:
            style.font.color.rgb = RGBColor.from_string(color)
    # Code spans and code blocks: a monospace font that matches on every platform, at a size close to the body text.
    for name in ("Verbatim Char", "Source Code"):
        try:
            style = doc.styles[name]
        except KeyError:
            continue
        style.font.name = "Courier New"
        style.font.size = Pt(9.5)
    doc.save(str(path))


TBLPR_AFTER_BORDERS = ["w:shd", "w:tblLayout", "w:tblCellMar", "w:tblLook", "w:tblCaption", "w:tblDescription"]
TCPR_AFTER_SHADING = ["w:noWrap", "w:tcMar", "w:textDirection", "w:tcFitText", "w:vAlign", "w:hideMark"]


def insert_before(parent, child, tags):
    for tag in tags:
        found = parent.find(qn(tag))
        if found is not None:
            found.addprevious(child)
            return
    parent.append(child)


def table_borders(tbl) -> None:
    tblPr = tbl.find(qn("w:tblPr"))
    if tblPr is None:
        tblPr = OxmlElement("w:tblPr")
        tbl.insert(0, tblPr)
    for old in tblPr.findall(qn("w:tblBorders")):
        tblPr.remove(old)
    borders = OxmlElement("w:tblBorders")
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        el = OxmlElement(f"w:{edge}")
        el.set(qn("w:val"), "single")
        el.set(qn("w:sz"), "4")
        el.set(qn("w:space"), "0")
        el.set(qn("w:color"), RULE)
        borders.append(el)
    insert_before(tblPr, borders, TBLPR_AFTER_BORDERS)


def shade(cell, fill: str) -> None:
    tcPr = cell._tc.get_or_add_tcPr()
    for old in tcPr.findall(qn("w:shd")):
        tcPr.remove(old)
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    insert_before(tcPr, shd, TCPR_AFTER_SHADING)


def polish(path: Path) -> None:
    """Borders and a shaded, bold header row on every table; pictures at 6.6 inches wide."""
    doc = Document(str(path))
    for t in doc.tables:
        table_borders(t._tbl)
        for ri, row in enumerate(t.rows):
            for cell in row.cells:
                if ri == 0:
                    shade(cell, HEAD_FILL)
                for para in cell.paragraphs:
                    for run in para.runs:
                        run.font.size = Pt(9.5)
                        if ri == 0:
                            run.font.bold = True
    for pic in doc.inline_shapes:
        ratio = pic.height / pic.width
        pic.width = Inches(6.6)
        pic.height = int(Inches(6.6) * ratio)
    doc.core_properties.author = "Bassam S Faraj Jr"
    doc.save(str(path))


def blueprint_markdown() -> str:
    text = (ROOT / "BLUEPRINTS.md").read_text(encoding="utf-8")
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)  # drop the link-block markers, keep the footer
    counter = {"n": 0}

    def picture(_match):
        counter["n"] += 1
        n = counter["n"]
        image = (OUT / "diagrams" / f"diagram-{n}.png").as_posix()
        return f"![{CAPTIONS[n - 1]}]({image})"

    return re.sub(r"```mermaid\n[\s\S]*?```", picture, text)


def to_docx(markdown: str, out: Path, reference: Path) -> None:
    subprocess.run(
        ["pandoc", "-f", "markdown", "-t", "docx", "--reference-doc", str(reference), "-o", str(out)],
        input=markdown, text=True, check=True, cwd=ROOT,
    )
    polish(out)


def to_pdf(docx: Path) -> None:
    sh(SOFFICE + ["--headless", "--convert-to", "pdf", "--outdir", str(OUT), str(docx)])


def plain(text: str) -> str:
    text = re.sub(r"\*\*(.+?)\*\*", r"\1", text)
    text = re.sub(r"`(.+?)`", r"\1", text)
    text = re.sub(r"\[(.+?)\]\((.+?)\)", r"\1", text)
    return text.strip()


def sections(markdown: str):
    """Each '## ' section's table rows, or its bullets as one-column rows."""
    found, title, rows, has_table = [], None, [], False

    def close():
        if title and rows:
            found.append((title, rows if has_table else [["Item"]] + rows))

    for line in markdown.splitlines():
        if line.startswith("## "):
            close()
            title, rows, has_table = plain(line[3:]), [], False
        elif line.startswith("|") and title:
            cells = [plain(c) for c in line.strip().strip("|").split("|")]
            if not all(re.fullmatch(r":?-{3,}:?", c) for c in cells):
                rows.append(cells)
                has_table = True
        elif line.startswith("- ") and title:
            rows.append([plain(line[2:])])
    close()
    return found


# Excel sheet names are at most 31 characters. A longer heading gets a short name written here,
# so no name is cut in the middle of a word.
SHORT_SHEET_NAMES = {"5. Decisions waiting on the owner": "5. Waiting on the owner"}


def sheet_name(title: str) -> str:
    name = SHORT_SHEET_NAMES.get(title, title)
    if len(name) > 31:
        raise ValueError(f"sheet name is longer than 31 characters: {name!r}")
    return name


def write_xlsx(markdown: str, out: Path) -> None:
    wb = openpyxl.Workbook()
    start = wb.active
    start.title = "Start here"
    start["A1"] = "The Network Beyond: next phase, from now to launch"
    start["A1"].font = Font(bold=True, size=14)
    start["A2"] = "Made from NEXT-PHASE.md on December 8, 2026. Each sheet is one table or list from that document."
    start["A3"] = "In Numbers on the Mac: File > Open, then choose this file."
    start.column_dimensions["A"].width = 100
    for title, rows in sections(markdown):
        ws = wb.create_sheet(sheet_name(title))
        widths = [0] * max(len(r) for r in rows)
        for r_i, row in enumerate(rows, start=1):
            for c_i, value in enumerate(row, start=1):
                cell = ws.cell(row=r_i, column=c_i, value=value)
                cell.alignment = Alignment(wrap_text=True, vertical="top")
                if r_i == 1:
                    cell.font = Font(bold=True)
                    cell.fill = PatternFill("solid", fgColor=HEAD_FILL)
                widths[c_i - 1] = max(widths[c_i - 1], min(len(value), 60))
        for c_i, width in enumerate(widths, start=1):
            ws.column_dimensions[get_column_letter(c_i)].width = max(12, width + 2)
        ws.freeze_panes = "A2"
    wb.save(str(out))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    reference = Path(tempfile.mkdtemp()) / "reference.docx"
    reference_docx(reference)
    next_phase = (ROOT / "NEXT-PHASE.md").read_text(encoding="utf-8")
    for name, markdown in [("BLUEPRINTS", blueprint_markdown()), ("NEXT-PHASE", next_phase)]:
        docx = OUT / f"{name}.docx"
        to_docx(markdown, docx, reference)
        to_pdf(docx)
        print(f"wrote {docx.name} and {name}.pdf")
    write_xlsx(next_phase, OUT / "NEXT-PHASE.xlsx")
    print("wrote NEXT-PHASE.xlsx")


if __name__ == "__main__":
    main()
