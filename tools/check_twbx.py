#!/usr/bin/env python3
"""
check_twbx.py

Checks a saved Tableau workbook against the playbook's Dashboard Build Standards and the
house style, by reading the workbook's XML. Run it from the project root once the packaged
workbook is saved in tableau/:

    python3 tools/check_twbx.py                      # every .twbx and .twb under tableau/
    python3 tools/check_twbx.py tableau/dashboard.twbx

It reports:

  1. Sheet names that do not follow NN - Type - Name (Type is KPI, Chart, Table or Text),
     or are numbered out of order: KPIs first, then charts, then tables, then text sheets.
  2. A FIXED level-of-detail field used as SUM on a sheet. A FIXED value repeats on every
     row, so SUM multiplies it by the row count; use MIN (or ATTR).
  3. KPI and text sheets with tooltips on. Their tooltip only repeats the text.
  4. Typed figures in dashboard text, sheet titles and mark labels: decimals, percentages,
     money, values with K, M, B, x or pp, and whole numbers of three or more digits (years,
     licence versions such as "CC BY 4.0" and the level of an interval, as in "95% interval" or
     "95% Wilson interval", are skipped: the level is a method setting, not a result). Every figure comes from a field
     (Chart Integrity); typed text holds words only.
  5. Number formats in millions with no decimal place. Nearby axis ticks round to the same
     label (£1M, £1M); use one decimal.
  6. Dual-axis sheets whose tooltip shows an axis field. The axis field carries the axis
     format (for example millions) into the tooltip; show the value from a separate field.

What it cannot do: it reads the saved settings, not the picture. Layout, alignment, colour
choice and whether a title states the right finding are still checked by eye, on Tableau
Public as well as in Desktop.

Exit code 0 when nothing is found, 1 otherwise.
"""

import argparse
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

SHEET_NAME = re.compile(r"^(\d{2})([a-z]?) - (KPI|Chart|Table|Text) - \S.*$")
TYPE_ORDER = {"KPI": 0, "Chart": 1, "Table": 2, "Text": 3}
FIELD_REF = re.compile(r"<\[[^>]*\]>")                   # <[datasource].[field]> inserted in text
# Typed text that contains digits but is not a figure.
NOT_FIGURES = re.compile(r"CC[ -]BY(?:-[A-Z]{2})*\s+\d+(?:\.\d+)?|\bv\d+(?:\.\d+)*\b|"
                         r"\b\d{2}(?:\.\d+)?%\s+(?:(?:Wilson|confidence|credible|prediction|bootstrap)\s+)?"
                         r"(?:intervals?|CIs?)\b", re.I)
NUMBER = re.compile(r"(?<![\w.])([£$€]?)(\d[\d,]*(?:\.\d+)?)(%|\s?pp\b|[KMB]\b|x\b)?")
MILLIONS_NO_DECIMAL = re.compile(r"0,,(?!\.0)")          # 0,, scales to millions; .0 after it is one decimal


def read_workbook(path):
    """The workbook XML root, from a .twb or the .twb inside a packaged .twbx."""
    if path.suffix.lower() == ".twbx":
        with zipfile.ZipFile(path) as z:
            names = [n for n in z.namelist() if n.lower().endswith(".twb")]
            if not names:
                raise ValueError("no .twb inside the package")
            return ET.fromstring(z.read(names[0]))
    return ET.parse(path).getroot()


def run_text(element):
    """All text of a formatted-text element (title, label, tooltip, text zone)."""
    return "".join(r.text or "" for r in element.iter("run"))


def typed_figures(text):
    """Figures typed into text, after removing inserted fields and things that are not figures."""
    text = NOT_FIGURES.sub(" ", FIELD_REF.sub(" ", text))
    found = []
    for m in NUMBER.finditer(text):
        sign, digits, unit = m.group(1), m.group(2).rstrip(","), (m.group(3) or "").strip()
        whole = digits.replace(",", "")
        if not whole.replace(".", "").isdigit():
            continue
        is_year = "." not in whole and len(whole) == 4 and 1900 <= int(whole) <= 2099 and not sign and not unit
        if is_year:
            continue
        if sign or unit or "." in whole or len(whole) >= 3:
            found.append(m.group(0).strip())
    return found


def check_names(sheets):
    problems, last_rank, last_type = [], -1, None
    parsed = []
    for name in sheets:
        m = SHEET_NAME.match(name)
        if not m:
            problems.append(f"sheet '{name}': name is not NN - Type - Name (Type: KPI, Chart, Table or Text)")
            continue
        parsed.append((int(m.group(1)), m.group(2), m.group(3), name))
    for number, letter, kind, name in sorted(parsed):
        rank = TYPE_ORDER[kind]
        if rank < last_rank:
            problems.append(f"sheet '{name}': a {kind} sheet is numbered after a {last_type} sheet; "
                            "number KPIs, then charts, then tables, then text sheets")
        else:
            last_rank, last_type = rank, kind
    return problems


def check_workbook(root):
    problems = []
    worksheets = root.findall("./worksheets/worksheet")
    problems += check_names([w.get("name") for w in worksheets])

    # FIXED fields, by their internal name, from every data source.
    fixed = {}
    for column in root.iter("column"):
        calc = column.find("calculation")
        formula = (calc.get("formula") or "") if calc is not None else ""
        if re.match(r"\s*\{\s*FIXED\b", formula, re.I):
            fixed[column.get("name")] = column.get("caption") or column.get("name")

    for w in worksheets:
        name = w.get("name")
        kind = (SHEET_NAME.match(name) or [None, None, None, None])[3]

        sums = {fixed[ci.get("column")] for ci in w.iter("column-instance")
                if ci.get("column") in fixed and ci.get("derivation") == "Sum"}
        for caption in sorted(sums):
            problems.append(f"sheet '{name}': FIXED field '{caption}' used as SUM; use MIN (or ATTR)")

        if kind in ("KPI", "Text"):
            style = w.find(".//tooltip-style")
            if style is None or style.get("tooltip-mode") != "none":
                problems.append(f"sheet '{name}': tooltips are on; turn them off on KPI and text sheets")

        for tag, label in (("title", "title"), ("customized-label", "mark label")):
            for element in w.iter(tag):
                for figure in typed_figures(run_text(element)):
                    problems.append(f"sheet '{name}': typed figure '{figure}' in the {label}; insert it from a field")

        for fmt in w.iter("format"):
            if fmt.get("attr") == "text-format" and MILLIONS_NO_DECIMAL.search(fmt.get("value") or ""):
                problems.append(f"sheet '{name}': number format in millions with no decimal ({fmt.get('value')}); use one decimal")

        table = w.find("table")
        for shelf in ("rows", "cols"):
            expression = (table.findtext(shelf) or "") if table is not None else ""
            if "+" not in expression:
                continue
            axis_fields = set(re.findall(r"\[[^\]]+\]\.\[[^\]]+\]", expression))
            tooltip_refs = set()
            for tip in w.iter("customized-tooltip"):
                tooltip_refs |= set(re.findall(r"\[[^\]]+\]\.\[[^\]]+\]", run_text(tip)))
            for enc in w.iter("tooltip"):
                if enc.get("column"):
                    tooltip_refs.add(enc.get("column"))
            for field in sorted(axis_fields & tooltip_refs):
                problems.append(f"sheet '{name}': dual-axis tooltip shows the axis field {field.split('.')[-1]}; "
                                "show the value from a separate field with its own format")

    # Dashboard text objects (a phone layout repeats them, so each text is checked once).
    seen = set()
    for zone in root.iter("zone"):
        if zone.get("type-v2") != "text":
            continue
        text = run_text(zone)
        if text in seen:
            continue
        seen.add(text)
        for figure in typed_figures(text):
            snippet = " ".join(text.split())[:60]
            problems.append(f"dashboard text '{snippet}': typed figure '{figure}'; insert it from a field")
    return problems


def main():
    p = argparse.ArgumentParser(description="Check a saved Tableau workbook against the dashboard standards.")
    p.add_argument("workbooks", nargs="*", help="Workbook files. Default: every .twbx and .twb under tableau/")
    args = p.parse_args()

    paths = [Path(w) for w in args.workbooks] or sorted(
        q for q in Path("tableau").glob("*") if q.suffix.lower() in (".twbx", ".twb"))
    if not paths:
        print("No Tableau workbooks found in tableau/.")
        return 0

    failed = 0
    for path in paths:
        try:
            problems = check_workbook(read_workbook(path))
        except (OSError, ValueError, ET.ParseError, zipfile.BadZipFile) as exc:
            problems = ["cannot be read: " + str(exc)]
        if problems:
            failed += 1
            print(f"{path}: {len(problems)} item(s)")
            for problem in problems:
                print("  - " + problem)
        else:
            print(f"{path}: OK")
    print(f"\n{len(paths)} workbook(s) checked, {failed} with problems.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
