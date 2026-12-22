#!/usr/bin/env python3
"""
check_charts.py

Checks a project's charts against Chart Selection and Chart Integrity
(Playbook Part IV → Chart Selection and Chart Integrity). Run it from the project root:

    python3 tools/check_charts.py
    python3 tools/check_charts.py --root ~/cookie-cats-ab-test

What it checks:

  1. The chart register, docs/charts.md. Every kept chart has one row:
       - every image in outputs/ or reports/ (PNG, JPG, SVG);
       - every worksheet in a Tableau workbook under tableau/ (.twb or .twbx),
         written as  tableau/<workbook> > <worksheet name>.
     Each row's relationship must be one of the nine in Chart Selection (or "Table/KPI"
     for a text table or KPI card). A chart type the Chart Selection table does not list
     for that relationship needs a reason in the Note column.
     Rows for files that no longer exist are reported, so the register stays current.
  2. Chart code in notebooks and .py files (not in data/, which holds the source's own files):
       - FAIL: a 3D projection (Chart Selection: avoid 3D effects);
       - FAIL: a bar chart whose value axis is set to start at a number other than 0
               (Chart Integrity: bar charts start at zero);
       - WARN: an axis limit on a bar chart that the script cannot read (a variable);
       - WARN: a pie chart (fine with three slices or fewer; say so in the register).
  3. Tableau workbooks: WARN for pie marks.
  4. Titles in the register: WARN when a title looks like a measure name ("Retention by
     version") rather than a finding ("Retention fell 0.8 points at level 40"). This is a
     pattern check, not a judgement: a title it flags may be fine.

What it cannot check: whether the relationship you named is the right one for the
question. The register makes you state it; deciding stays with you.

Exploratory plots that are not saved to outputs/ or reports/ do not need a register row,
but their code is still checked.

Exit code 0 when nothing FAILs (warnings are listed but do not fail), 1 otherwise.
Nothing in the project is changed.
"""

import argparse
import json
import re
import sys
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

REGISTER = "docs/charts.md"
IMAGE_DIRS = ["outputs", "reports"]          # assets/ holds screenshots and logos, not charts
IMAGE_SUFFIXES = {".png", ".jpg", ".jpeg", ".svg"}
SKIP_DIRS = {".git", ".ipynb_checkpoints", "__pycache__", ".venv", "venv", "node_modules",
             ".virtual_documents", "tools"}

# The "Use first" charts from the Chart Selection table, plus the poster's other common
# choices for the same relationship. Matching ignores case, spaces and hyphens.
ALLOWED = {
    "deviation": ["diverging bar", "diverging stacked bar", "surplus/deficit line", "spine",
                  "dot interval", "dot plot"],
    "correlation": ["scatterplot", "scatter plot", "column + line", "bar + line",
                    "connected scatterplot", "bubble", "heatmap"],
    "ranking": ["ordered bar", "ordered column", "sorted bar", "sorted column", "bar",
                "column", "lollipop", "dot strip", "slope", "bump"],
    "distribution": ["histogram", "box plot", "boxplot", "violin", "dot plot", "strip plot",
                     "cumulative curve", "density", "frequency polygon", "step histogram"],
    "change over time": ["line", "column", "column + line", "slope", "area", "fan chart",
                         "calendar heatmap", "heatmap", "connected scatterplot"],
    "magnitude": ["column", "bar", "paired column", "paired bar", "grouped bar",
                  "grouped column", "lollipop", "bullet", "dot plot"],
    "part-to-whole": ["stacked bar", "stacked column", "100% bar", "100% stacked bar",
                      "waterfall", "treemap", "gridplot"],
    "spatial": ["choropleth", "proportional symbol", "dot density", "flow map", "map"],
    "flow": ["funnel", "waterfall", "sankey", "chord"],
    "table/kpi": ["table", "text table", "kpi", "kpi card", "text"],
}

# Words that suggest a title states a finding rather than naming a measure.
FINDING_WORDS = {
    "rose", "rises", "risen", "fell", "falls", "fallen", "grew", "grows", "dropped", "drops",
    "doubled", "halved", "higher", "lower", "more", "less", "fewer", "than", "increased",
    "decreased", "leads", "lags", "stays", "stayed", "kept", "peaked", "peaks", "outperform",
    "outperforms", "only", "most", "least", "no", "not", "is", "are", "was", "were", "has",
    "have", "had", "shows", "beat", "beats", "matches", "drives", "concentrated", "holds",
    "hold", "held", "remains", "remain", "unchanged", "flat", "steady", "slowed", "jumped",
}


def norm(text):
    """Lower case, with spaces and hyphens collapsed, for matching chart and relationship names."""
    return re.sub(r"[\s\-_]+", " ", text.strip().lower())


def read_register(root):
    """Return the register rows as dicts keyed by lower-case header, or None if the file is missing."""
    path = root / REGISTER
    if not path.is_file():
        return None
    rows, headers = [], None
    text = path.read_text(encoding="utf-8")
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)       # template comments are not rows
    for line in text.splitlines():
        line = line.strip()
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        if headers is None:
            headers = [c.lower() for c in cells]
            continue
        if all(re.fullmatch(r":?-{2,}:?", c) or c == "" for c in cells):
            continue                                            # the |---|---| line or an empty row
        rows.append(dict(zip(headers, cells + [""] * (len(headers) - len(cells)))))
    return rows


def tableau_sheets(path):
    """Return (worksheet names, set of mark classes) for a .twb or a .twbx file."""
    try:
        if path.suffix == ".twbx":
            with zipfile.ZipFile(path) as z:
                inner = next(n for n in z.namelist() if n.endswith(".twb"))
                root = ET.fromstring(z.read(inner))
        else:
            root = ET.parse(path).getroot()
    except (StopIteration, zipfile.BadZipFile, ET.ParseError) as err:
        return None, str(err)
    sheets = [w.get("name") for w in root.iter("worksheet") if w.get("name")]
    pies = sorted({w.get("name") for w in root.iter("worksheet")
                   for m in w.iter("mark") if (m.get("class") or "").lower() == "pie"})
    return sheets, pies


def expected_charts(root):
    """Every chart that needs a register row: image paths and 'workbook > sheet' names."""
    charts, problems, pie_sheets = [], [], []
    for d in IMAGE_DIRS:
        for f in sorted((root / d).rglob("*")) if (root / d).is_dir() else []:
            if f.is_file() and f.suffix.lower() in IMAGE_SUFFIXES:
                charts.append(f.relative_to(root).as_posix())
    tab = root / "tableau"
    for wb in sorted(tab.rglob("*")) if tab.is_dir() else []:
        if wb.suffix.lower() not in {".twb", ".twbx"}:
            continue
        sheets, pies = tableau_sheets(wb)
        rel = wb.relative_to(root).as_posix()
        if sheets is None:
            problems.append(f"Could not read {rel}: {pies}")
            continue
        charts += [f"{rel} > {s}" for s in sheets]
        pie_sheets += [f"{rel} > {s}" for s in pies]
    return charts, problems, pie_sheets


def check_register(root, fails, warns):
    """Compare the register with the charts on disk and validate each row."""
    charts, problems, pie_sheets = expected_charts(root)
    fails += problems
    warns += [f"Pie chart in Tableau: {s}. Fine with three slices or fewer; say so in the "
              "register's Note." for s in pie_sheets]
    rows = read_register(root)
    if rows is None:
        if charts:
            fails.append(f"{REGISTER} is missing, but {len(charts)} kept chart(s) exist. "
                         "Copy templates/docs/charts_template.md from the playbook to "
                         f"{REGISTER} and add a row for each.")
        return 0
    by_file = {}
    for row in rows:
        by_file[norm(row.get("file", ""))] = row
    for c in charts:
        if norm(c) not in by_file:
            fails.append(f"Not in {REGISTER}: {c}")
    on_disk = {norm(c) for c in charts}
    for row in rows:
        f = row.get("file", "")
        if f and norm(f) not in on_disk:
            fails.append(f"{REGISTER} lists a chart that no longer exists: {f}")
        rel = norm(row.get("relationship", "")).replace(" to ", "-to-")   # "part to whole" -> key
        ctype = norm(row.get("chart type", ""))
        note = row.get("note", "").strip()
        if rel not in ALLOWED:
            fails.append(f"{f}: relationship '{row.get('relationship', '')}' is not one of "
                         "the nine in Chart Selection (or Table/KPI).")
            continue
        if ctype not in {norm(t) for t in ALLOWED[rel]} and not note:
            fails.append(f"{f}: '{row.get('chart type', '')}' is not listed for {rel}. "
                         "Use a listed chart, or give the reason in the Note column.")
        title = row.get("title", "")
        if rel != "table/kpi" and title and not re.search(r"\d", title) and not (
                set(re.findall(r"[a-z]+", title.lower())) & FINDING_WORDS):
            warns.append(f"{f}: title '{title}' names the measure; consider stating the "
                         "finding (Chart Selection rule 2).")
    return len(rows)


def code_cells(root):
    """Yield (location, code) for each notebook code cell and each .py file."""
    for path in sorted(root.rglob("*")):
        if any(part in SKIP_DIRS for part in path.relative_to(root).parts):
            continue
        if path.relative_to(root).parts[0] == "data":      # files that came with the data are not chart code
            continue
        rel = path.relative_to(root).as_posix()
        if path.suffix == ".ipynb":
            try:
                cells = json.loads(path.read_text(encoding="utf-8")).get("cells", [])
            except (json.JSONDecodeError, UnicodeDecodeError):
                continue
            for i, cell in enumerate(cells, 1):
                if cell.get("cell_type") == "code":
                    src = cell.get("source", "")
                    yield f"{rel}, cell {i}", src if isinstance(src, str) else "".join(src)
        elif path.suffix == ".py":
            yield rel, path.read_text(encoding="utf-8", errors="ignore")


BAR = re.compile(r"\.barh?\(|sns\.barplot\(|sns\.countplot\(|kind\s*=\s*['\"]barh?['\"]|px\.bar\(")
LIMIT = re.compile(r"\b(set_ylim|ylim|set_xlim|xlim)\(\s*(?:bottom\s*=\s*|left\s*=\s*)?([^,)\s]+)")
THREE_D = re.compile(r"projection\s*=\s*['\"]3d['\"]|Axes3D|plot_surface\(|bar3d\(")
PIE = re.compile(r"\.pie\(|px\.pie\(")


def check_code(root, fails, warns):
    """Scan chart code for 3D plots, pies and bar charts with a non-zero baseline."""
    for where, code in code_cells(root):
        code = re.sub(r"#.*", "", code)                         # comments are not code
        if THREE_D.search(code):
            fails.append(f"{where}: 3D chart. Use a 2D chart (Chart Selection: avoid 3D effects).")
        if PIE.search(code):
            warns.append(f"{where}: pie chart. Fine with three slices or fewer; otherwise use "
                         "a stacked or 100% bar.")
        if not BAR.search(code):
            continue
        horizontal = bool(".barh(" in code or re.search(r"kind\s*=\s*['\"]barh['\"]", code))
        for func, first in LIMIT.findall(code):
            # A vertical bar's value axis is y; a horizontal bar's is x.
            if horizontal != func.endswith("xlim"):
                continue
            try:
                if float(first) != 0:
                    fails.append(f"{where}: bar chart axis starts at {first}. Bar charts start "
                                 "at zero (Chart Integrity).")
            except ValueError:
                if first not in {"None", "0"}:
                    warns.append(f"{where}: bar chart axis limit '{first}' could not be read; "
                                 "make sure it starts at zero.")


def main():
    p = argparse.ArgumentParser(description="Check charts against Chart Selection and Chart Integrity.")
    p.add_argument("--root", default=".", help="Project root (default: current folder)")
    root = Path(p.parse_args().root).expanduser().resolve()
    if not (root / "PROJECT_INFO.md").is_file():
        sys.exit("Run this from the project root (the folder with PROJECT_INFO.md), "
                 "or give it with --root.")

    fails, warns = [], []
    n_rows = check_register(root, fails, warns)
    check_code(root, fails, warns)

    print(f"Chart register: {REGISTER} ({n_rows} row(s))")
    for w in warns:
        print("  WARN  " + w)
    for f in fails:
        print("  FAIL  " + f)
    if fails:
        print(f"\n{len(fails)} problem(s) to fix, {len(warns)} warning(s) to review.")
        return 1
    print(f"\nNo problems. {len(warns)} warning(s) to review." if warns else "\nNo problems.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
