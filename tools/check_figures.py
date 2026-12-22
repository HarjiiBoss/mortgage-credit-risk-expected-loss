#!/usr/bin/env python3
"""
check_figures.py

Checks that every number a reader sees in a project's write-up can be found in the
project's own outputs (Playbook → Single Source of Truth → Figures in Text).

What it does, in order:
  1. Reads the reader-facing text: README.md, docs/index.html and docs/executive_summary.md
     by default, or the files given with --text.
  2. Pulls out every significant number: decimals, percentages, money, values with K/M/x/pp,
     and whole numbers of three or more digits. Years (1900-2099) and canvas or image sizes
     (1366 × 768) are skipped.
  3. Collects every number from the outputs: notebook outputs and code, SQL code, CSV, TXT,
     JSON and PDF files, and the numeric cells of Excel workbooks, anywhere in the project
     (PDFs need pypdf or pdftotext; workbooks need openpyxl). Not used as evidence: Markdown
     and HTML (they are the write-up being checked), SQL comments, notebook Markdown cells,
     numbers inside string literals, printed numbers that the printing cell typed in a string
     literal, and numbers typed inside text cells of a workbook (a label such as "Churn 26.54%").
  4. Reports each text number that no output value rounds to, with the sentence around it.
     Also reports a number that matches only output values already rounded one decimal further
     and ending in 5: 0.606 against 0.6055. The unrounded value may be 0.605499, so rounding
     twice can give the wrong last digit (Playbook → Figures in Text). Take it from the saved table.
  5. Lists causal and predictive wording in the same text ("caused", "drives", "led to",
     "because of", "predicts" and similar), each with its sentence, for review against
     Principle 4 (Match the Strength of the Claim to the Strength of the Evidence). This is a
     warning only: it never changes the exit code, because the same words are correct where
     the evidence supports them (an experiment). Sentences that negate or condition the claim
     ("does not show that ... causes", "if ... is caused by") are skipped: they state a limit.

A number counts as found when an output value rounds to it at the same number of decimals,
directly or after a common change of unit: x100 for percentages written from fractions,
/1,000 for K and /1,000,000 for M. So 47.11% matches 0.4711, and $5.7M matches 5730573.28.

What it cannot do: it checks that a number exists in the outputs, not that it describes the
right thing. A correct number attached to the wrong group still passes, so the meaning of
each claim is still reviewed by eye. Derived figures (sums, ratios) are flagged even when
correct; once checked by hand, list them in a .figures-allow file (one number per line,
optional "# reason") and they are reported as allowed.

Examples:
  python3 tools/check_figures.py ~/cookie-cats-ab-test
  python3 tools/check_figures.py ~/logistics-analysis --text README.md docs/index.html
  python3 tools/check_figures.py . --text ~/drafts/linkedin_post.md   # a draft outside the project
  python3 tools/check_figures.py ~/Telco_Customer_Churn_Analysis --max-csv-mb 50

Exit code 0 when every number is found or allowed, 1 when any is unmatched, so the
check can run as a pre-commit hook or in CI. Claim wording (step 5) is listed but never
fails the check; --no-claims leaves it out.
"""

import argparse
import csv
import html
import json
import re
import shutil
import subprocess
import sys
from decimal import ROUND_DOWN, ROUND_UP, Decimal
from pathlib import Path

DEFAULT_TEXT = ["README.md", "docs/index.html", "docs/executive_summary.md"]
EVIDENCE_SUFFIXES = {".ipynb", ".sql", ".csv", ".txt", ".json", ".pdf", ".xlsx", ".xlsm"}
SIZE_LIMITED = {".csv", ".txt", ".json", ".xlsx", ".xlsm"}
SKIP_DIRS = {".git", ".ipynb_checkpoints", "__pycache__", ".venv", "venv", "node_modules", ".virtual_documents"}

# A number in text: optional currency, digits with optional thousands commas and decimals,
# optional unit. Unicode minus and en dash are treated as signs or range separators.
TEXT_NUMBER = re.compile(r"(?<![\w.])([£$€]?)(\d{1,3}(?:,\d{3})+|\d+)(\.\d+)?\s?(%|pp|[KMB]\b|×|x\b)?")
# A size such as 1366 × 768: a setting, not a finding.
SIZE = re.compile(r"(?<![\d.,])\d{3,4}\s?[×x]\s?\d{3,4}(?![\d.,]\d)")
# A number in evidence files: plain digits, optional decimals and exponent
# Thousands commas are accepted only in groups of three, so "3875,1655,42.71" in a CSV row is
# read as three numbers, not one.
EVIDENCE_NUMBER = re.compile(r"(?<![\d.,])-?(?:\d{1,3}(?:,\d{3})+(?![\d])|\d+)(?:\.\d+)?(?:[eE][-+]?\d+)?")


def visible_text(path):
    """Text a reader sees: HTML with scripts, styles and tags removed; Markdown as is."""
    raw = path.read_text(encoding="utf-8", errors="ignore")
    if path.suffix.lower() in (".html", ".htm"):
        raw = re.sub(r"<(script|style)[^>]*>.*?</\1>", " ", raw, flags=re.S | re.I)
        raw = re.sub(r"<[^>]+>", " ", raw)
        raw = html.unescape(raw)
    else:
        raw = re.sub(r"```.*?```", " ", raw, flags=re.S)  # code blocks show commands, not findings
        raw = re.sub(r"\]\([^)]*\)", "]", raw)          # drop Markdown link targets
        raw = re.sub(r"!\[[^\]]*\]", " ", raw)          # drop image alt text markers
    raw = re.sub(r"https?://\S+", " ", raw)             # numbers inside URLs are not figures
    raw = SIZE.sub(" ", raw)
    return re.sub(r"\s+", " ", raw)


STRING_LITERAL = re.compile(r'''("""|\'\'\'|"|\')(?:\\.|(?!\1).)*?\1''', re.S)


def strip_strings(code):
    """Code with string literals removed: a number typed inside quotes is text, not a result."""
    return STRING_LITERAL.sub(" ", code)


def typed_numbers(code):
    """Numbers written inside the string literals of a cell, e.g. a hand-typed finding."""
    typed = set()
    for lit in STRING_LITERAL.finditer(code):
        for token in EVIDENCE_NUMBER.findall(lit.group(0)):
            typed.add(token.replace(",", "").lstrip("-"))
    return typed


def notebook_text(path):
    """Code (without string literals) and computed outputs of a notebook.

    Markdown cells are excluded, and so is any printed number that is also typed in a string
    literal of the cell that printed it: that number was written by hand, not computed.
    """
    try:
        nb = json.loads(path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, UnicodeDecodeError):
        return ""
    parts = []
    for cell in nb.get("cells", []):
        if cell.get("cell_type") != "code":
            continue
        code = "".join(cell.get("source", ""))
        parts.append(strip_strings(code))
        typed = typed_numbers(code)
        for out in cell.get("outputs", []):
            data = out.get("data", {})
            shown = "".join(out.get("text", "")) + "\n" + "".join(data.get("text/plain", "")) + "\n" \
                + re.sub(r"<[^>]+>", " ", "".join(data.get("text/html", "")))
            if typed:
                shown = EVIDENCE_NUMBER.sub(
                    lambda m: " " if m.group(0).replace(",", "").lstrip("-") in typed else m.group(0), shown)
            parts.append(shown)
    return "\n".join(parts)


def pdf_text(path):
    """Text of a PDF result export, using pypdf or the pdftotext command if either is available."""
    try:
        from pypdf import PdfReader
        return "\n".join(page.extract_text() or "" for page in PdfReader(str(path)).pages)
    except ImportError:
        pass
    if shutil.which("pdftotext"):
        done = subprocess.run(["pdftotext", "-layout", str(path), "-"], capture_output=True, text=True)
        return done.stdout
    return None


def workbook_text(path):
    """Numbers held in the numeric cells of every sheet of an Excel workbook.

    Formula cells are read as the value Excel last calculated and saved (data_only=True), so a
    KPI built with =COUNTIF(...)/COUNTA(...) counts as computed evidence. Text cells are left
    out: a number typed into a label or a title is written by hand, like a string literal in a
    notebook. A formula with no saved value (a workbook written by a script and never opened
    in Excel) contributes nothing. Returns None when openpyxl is not installed.
    """
    try:
        from openpyxl import load_workbook
    except ImportError:
        return None
    try:
        wb = load_workbook(path, read_only=True, data_only=True)
    except Exception:            # a damaged or password-protected workbook is skipped, not fatal
        return ""
    numbers = []
    for sheet in wb.worksheets:
        for row in sheet.iter_rows(values_only=True):
            for cell in row:
                # bool is a subclass of int in Python, so TRUE/FALSE cells are excluded explicitly
                if isinstance(cell, (int, float)) and not isinstance(cell, bool):
                    numbers.append(repr(float(cell)))
    wb.close()
    return " ".join(numbers)


def sql_without_comments(text):
    """SQL code only: comments often hold typed insights, which are not evidence."""
    text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
    return re.sub(r"--[^\n]*", " ", text)


def evidence_values(project, text_files, max_csv_mb):
    """Every number found in the project's outputs, as floats, plus the list of files read."""
    values, used, skipped = set(), [], []
    for path in sorted(project.rglob("*")):
        if not path.is_file() or path.suffix.lower() not in EVIDENCE_SUFFIXES:
            continue
        if SKIP_DIRS & set(path.relative_to(project).parts) or path in text_files:
            continue
        if path.suffix.lower() in SIZE_LIMITED and path.stat().st_size > max_csv_mb * 1e6:
            skipped.append((path, f"larger than {max_csv_mb:g} MB"))
            continue
        suffix = path.suffix.lower()
        if suffix == ".ipynb":
            content = notebook_text(path)
        elif suffix == ".pdf":
            content = pdf_text(path)
            if content is None:
                skipped.append((path, "no PDF reader; run: pip install pypdf"))
                continue
        elif suffix in (".xlsx", ".xlsm"):
            content = workbook_text(path)
            if content is None:
                skipped.append((path, "no Excel reader; run: pip install openpyxl"))
                continue
        elif suffix == ".sql":
            content = sql_without_comments(path.read_text(encoding="utf-8", errors="ignore"))
        elif suffix == ".csv":
            # read cell by cell so the delimiter is never mistaken for a thousands separator
            with path.open(encoding="utf-8", errors="ignore", newline="") as f:
                content = "\n".join(" ".join(row) for row in csv.reader(f))
        else:
            content = path.read_text(encoding="utf-8", errors="ignore")
        for token in EVIDENCE_NUMBER.findall(content):
            try:
                values.add(abs(float(token.replace(",", ""))))
            except ValueError:
                pass
        used.append(path)
    return values, used, skipped


# Which unit conversions a text number may use, by its unit. Keeping these narrow stops a
# figure matching an unrelated output value at another scale.
SCALES = {"": ("x1",), "%": ("x1", "x100"), "pp": ("x1", "x100"), "K": ("k",), "M": ("m",), "B": ("b",),
          "×": ("x1",), "x": ("x1",)}
FACTORS = {"x1": 1, "x100": 100, "k": 1e-3, "m": 1e-6, "b": 1e-9}


def halfway(scaled):
    """(decimals, lower, upper) when a value ends in 5 one place past `decimals`, otherwise None.

    0.6055 gives (3, 0.605, 0.606): if it was itself rounded from 0.605499, the right answer is
    0.605, and if from 0.6055001, it is 0.606. The value alone cannot say which. Whole-number
    answers (12.5) are left out: they are usually exact settings or counts, not rounded results.
    """
    text = f"{abs(scaled):.12g}"
    fraction = text.partition(".")[2]
    if "e" in text or len(fraction) < 2 or not fraction.endswith("5"):
        return None
    d = len(fraction) - 1
    step = Decimal(1).scaleb(-d)          # 0.001 for d = 3
    sign = -1 if scaled < 0 else 1
    return d, *(round(sign * float(Decimal(text).quantize(step, mode)), d) for mode in (ROUND_DOWN, ROUND_UP))


def build_index(values):
    """Map (scale, decimals, rounded value) to None, or to the halfway value when only such values give it."""
    index = {}
    for v in values:
        for name, factor in FACTORS.items():
            scaled = v * factor
            # K, M and B are shorter ways to write an exact amount (2,345 as 2.35K), so only x1 and x100 count.
            half = halfway(scaled) if name in ("x1", "x100") else None
            for d in range(0, 5):
                if half and d == half[0]:
                    for rounded in half[1:]:
                        index.setdefault((name, d, rounded), v)      # a safer match, if any, replaces it
                else:
                    index[(name, d, round(scaled, d))] = None
    return index


def is_found(index, value, decimals, unit):
    """True when an output value rounds to this one, False when none does, or the halfway value
    (a number) when that is the only match."""
    scales = SCALES.get(unit or "", ("x1",))
    if not unit and decimals:
        scales = ("x1", "x100")   # a bare decimal is often a percentage written without "%"
    keys = [(s, decimals, round(value, decimals)) for s in scales]
    matches = [index[k] for k in keys if k in index]
    if not matches:
        return False
    return True if None in matches else matches[0]


def text_numbers(text):
    """(display string, value, decimals, unit, context) for each significant number in the text."""
    found = []
    for m in TEXT_NUMBER.finditer(text):
        currency, whole, frac, unit = m.group(1), m.group(2), m.group(3) or "", m.group(4)
        digits = whole.replace(",", "")
        if not (frac or unit or currency or len(digits) >= 3):
            continue                                    # small bare integers are rarely figures
        if not frac and not unit and not currency and 1900 <= int(digits) <= 2099:
            continue                                    # years
        value = float(digits + frac)
        decimals = len(frac) - 1 if frac else 0
        display = (currency + whole + frac + (unit or "")).strip()
        start, end = max(0, m.start() - 70), min(len(text), m.end() + 50)
        found.append((display, value, decimals, unit or "", "…" + text[start:end].strip() + "…"))
    return found


# Wording that claims a cause (Principle 4, level 6) or a prediction (level 5), matched as
# whole words, case-insensitive. Bare "because" and "predictive" are left out: in write-ups they
# mostly give a reason for a method choice or name a section, so they would bury real claims.
CLAIM_WORDS = re.compile(
    r"\b(caus(?:e|es|ed|ing)|led to|leads? to|drives?|drove|driven by|driving|"
    r"results in|resulted in|due to|because of|impact(?:s|ed)? (?:on|of)|effect of|"
    r"predict(?:s|ed|ing|or|ors)?|forecast(?:s|ed)?)\b", re.I)
# A sentence that negates or conditions the claim ("does not show that tiers cause default",
# "if the difference is caused by the gate") is stating a limit, which Principle 4 asks for.
HEDGED = re.compile(r"\b(not|cannot|can't|doesn't|isn't|aren't|if|whether|rather than|without)\b", re.I)


def claim_sentences(text):
    """(words, sentence) for each sentence with causal or predictive wording, skipping hedged ones."""
    found = []
    for sentence in re.split(r"(?<=[.!?])\s+", text):
        words = sorted({m.group(1).lower() for m in CLAIM_WORDS.finditer(sentence)})
        if words and not HEDGED.search(sentence):
            found.append((", ".join(words), sentence.strip()[:220]))
    return found


def read_allow(project):
    """Numbers already checked by hand, from .figures-allow (one per line, '# reason' optional)."""
    allow = {}
    path = project / ".figures-allow"
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            number, _, reason = line.partition("#")
            if number.strip():
                allow[number.strip()] = reason.strip()
    return allow


def shown(path, project):
    """A path as printed: relative to the project when inside it, otherwise as given."""
    try:
        return path.relative_to(project)
    except ValueError:
        return path


def main():
    parser = argparse.ArgumentParser(description="Check that figures in a project's write-up appear in its outputs.")
    parser.add_argument("project", type=Path, help="Path to the project repository")
    parser.add_argument("--text", nargs="+", help="Reader-facing files to check: relative to the project, or any path (default: %(default)s)",
                        default=DEFAULT_TEXT)
    parser.add_argument("--max-csv-mb", type=float, default=20,
                        help="Skip CSV/TXT/JSON/Excel evidence files larger than this (default: 20)")
    parser.add_argument("--quiet", action="store_true", help="Print only the summary")
    parser.add_argument("--no-claims", action="store_true",
                        help="Do not list causal and predictive wording (step 5)")
    args = parser.parse_args()

    project = args.project.expanduser().resolve()
    # A draft can sit outside the project (e.g. a LinkedIn post), so a path is resolved, not assumed inside it.
    text_files = [(project / Path(t).expanduser()).resolve() for t in args.text]
    text_files = [t for t in text_files if t.exists()]
    if not text_files:
        sys.exit(f"No text files found in {project} (looked for: {', '.join(args.text)})")

    values, used, skipped = evidence_values(project, set(text_files), args.max_csv_mb)
    if not used:
        sys.exit(f"No output files found in {project} to check against")
    index = build_index(values)
    allow = read_allow(project)

    unmatched, twice, allowed, checked = [], [], [], 0
    for path in text_files:
        for display, value, decimals, unit, context in text_numbers(visible_text(path)):
            checked += 1
            match = is_found(index, value, decimals, unit)
            if match is True:
                continue
            key = (shown(path, project), display)
            if display in allow or display.lstrip("£$€") in allow:
                target = allowed
            elif match is False:
                target = unmatched
            else:
                target = twice
                context = f"matches only {match:.12g}, which ends in 5\n      {context}"
            if key not in {(r, d) for r, d, _ in target}:   # report each figure once per file
                target.append((key[0], display, context))

    # Step 5: causal and predictive wording, listed for review; never changes the exit code.
    claims = [] if args.no_claims else [(shown(path, project), w, sent)
                                         for path in text_files for w, sent in claim_sentences(visible_text(path))]

    print(f"Checked {checked} figures in {len(text_files)} file(s) against {len(used)} output file(s).")
    for path, why in skipped:
        print(f"  skipped ({why}): {path.relative_to(project)}")
    if allowed and not args.quiet:
        print(f"\nAllowed by .figures-allow ({len(allowed)}):")
        for rel, display, _ in allowed:
            print(f"  {rel}: {display}")
    if claims and not args.quiet:
        print(f"\nWording to review against Principle 4 ({len(claims)}): a cause needs an experiment or other "
              "causal evidence; a prediction needs held-out data. Rewrite as an association if neither applies.")
        for rel, words, sentence in claims:
            print(f"  {rel} [{words}]: {sentence}")
    if unmatched:
        print(f"\nNot found in any output ({len(unmatched)}):")
        if not args.quiet:
            for rel, display, context in unmatched:
                print(f"  {rel}: {display}\n      {context}")
        print("\nCheck each one against its source. Fix typed or drifted figures; list correct derived ones in .figures-allow.")
    if twice:
        print(f"\nMay be rounded twice ({len(twice)}):")
        if not args.quiet:
            for rel, display, context in twice:
                print(f"  {rel}: {display}\n      {context}")
        print("\nRound each one again from the saved table, which holds more decimals, not from a printed value. "
              "If the value ending in 5 is exact, list the figure in .figures-allow.")
    if unmatched or twice:
        sys.exit(1)
    print("\nEvery figure was found in the outputs.")


if __name__ == "__main__":
    main()
