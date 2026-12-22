#!/usr/bin/env python3
"""
check_publication.py

Checks a project before its repository goes public (Playbook Part V → Public and Private
Content). Run it from the project root at the end of Phase 5, after check_figures.py:

    python3 tools/check_publication.py

It reads only files Git tracks (so ignored data and private files are skipped) and reports:

  1. Template comments left in Markdown (<!-- ... -->). They do not show on GitHub's page but
     do show in the raw file, and they are written for the author, not the reader.
  2. Template placeholders: {{NAME}}, "To be defined in Phase ...", "[Project subtitle]",
     "[Dataset name...", "[Method, rule or definition]", and table rows with no content.
  3. Absolute local paths (/Users/..., /home/..., C:\\Users\\...) in any tracked text file,
     including notebook outputs and Tableau workbooks. They expose folder and user names and
     break on any other machine.
  4. Private notes committed by mistake (learning_notes*.md). Those belong in the private
     analyst-knowledge-base repository. Also references to that repository, by name or by a path
     such as 05-product-analytics/09-event-data-ga4.md: a reader of the public project cannot
     open them.
  5. Scaffolding left from new_project.py:
       - template text in .sql files ("SQL goes here", "Describe ...", {{NAME}}, "To be
         defined in Phase ..."): an untouched stub is deleted, a used file is filled in;
       - .gitkeep files: in a folder that now holds other files the .gitkeep is not needed,
         and a folder holding only a .gitkeep was never used (delete it, and its line in
         the README's folder tree);
       - a .figures-allow with no figures listed, only the template's comment lines;
       - template placeholder values in .env.example (e.g. bigquery-public-data.dataset_name).
         Values that are private to each user, such as GCP_PROJECT_ID, stay placeholders;
       - an .env.example that lists no settings, only the template's comment lines;
       - a requirements.txt with packages not pinned to an exact version (name==version).
  6. Notes for the author left in published files:
       - in notebooks (cell sources, not outputs): playbook citations, template instruction
         lines ("Comment each import ...", "Replace with ..."), and template placeholders
         ("[Project subtitle]", "[date column]");
       - template instruction sentences left in Markdown outside a comment (the cleaning
         log's "Document how missing values were handled.", the documentation index's
         "Use this section ...");
       - playbook references in .gitignore, .pre-commit-config.yaml, .figures-allow and
         requirements.txt. The published project stands on its own; the playbook is the
         author's process.
  7. Work left open in published documents:
       - unticked boxes (- [ ]) in any tracked Markdown file, outside code blocks and outside
         a phase document's "After the Merge" section. A box that does not apply is ticked
         with the reason beside it: - [x] ... (not applicable: reason);
       - docs/documentation_index.md rows whose status is not Complete, or whose Last Updated
         date is more than a day before the file's last commit (a day allows for a pull
         request merged the day after its last commit).

Exit code 0 when nothing is found, 1 otherwise. It is not a commit hook: comments and
placeholders are expected while the project is in progress.
"""

import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

COMMENT = re.compile(r"<!--.*?-->", re.S)
PLACEHOLDERS = [
    re.compile(r"\{\{[A-Z_]+\}\}"),
    re.compile(r"To be defined in Phase \d"),
    re.compile(r"\[(Project subtitle|Dataset name[^\]]*|Method, rule or definition|One paragraph[^\]]*)\]"),
]
EMPTY_ROW = re.compile(r"^\|(\s*\|)+\s*$", re.M)          # | | | with nothing in any cell
LOCAL_PATH = re.compile(r"(/Users/[^/\s\"']+|/home/[^/\s\"']+|[A-Za-z]:\\\\?Users\\\\?[^\\\s\"']+)")
PRIVATE = re.compile(r"(^|/)learning_notes[^/]*\.md$")
# The private repository, by its current or former name, or by one of its numbered paths. A bare
# "(05)" is not matched: it is usually a chart number, a count or a column width.
PRIVATE_REFERENCE = re.compile(r"analyst-knowledge-base|financial-model-foundation|"
                               r"\b\d{2}-[a-z][a-z-]*/\d{2}-[a-z0-9-]+\.md")

# Scaffolding from new_project.py (check 5).
SQL_TEMPLATE_TEXT = [
    re.compile(r"SQL goes here\."),
    re.compile(r"Describe (the purpose of this script|what this section accomplishes|the analytical objective)\."),
    re.compile(r"\[(what this step builds|Why, and what one row is|check on step 1)\]"),
    re.compile(r"(Document important assumptions|Record dependencies where applicable)\."),
]
# Check 6: notes for the author. Template instruction lines in notebooks (code comments and Markdown).
NOTEBOOK_INSTRUCTIONS = re.compile(
    r"Comment each import|Keep this cell|delete this comment|Replace with the|Replace the file|"
    r"replace the column names|\bPlaybook\b")
# A Markdown placeholder such as [Project subtitle] (not a link), or a string that is only a placeholder.
MARKDOWN_PLACEHOLDER = re.compile(r"\[[A-Z][^\]\n]*\s[^\]\n]*\](?!\()")
MATHS = re.compile(r"\$\$.*?\$\$|\$[^$\n]+\$", re.S)
CODE_PLACEHOLDER = re.compile(r"[\"']\[[^\]\"'\n]+\][\"']")
# Instruction sentences from the playbook's document templates, written outside a comment.
TEMPLATE_INSTRUCTIONS = [
    "Document how missing values were handled.",
    "Document duplicate observations and how they were addressed.",
    "Record variables whose data types were modified.",
    "Document category cleaning and standardization.",
    "Record all decisions involving extreme observations.",
    "Record corrections made to incorrect or inconsistent values.",
    "Record important observations discovered during cleaning",
    "Record any additional observations or decisions related to data preparation",
    "Use this section to record documentation decisions",
    "Record any additional security or compliance considerations.",
    "Describe the primary decision this dashboard is intended to support.",
    "Record any layout or spacing decisions",
    "Summarize the intended business insights and decisions this dashboard should support.",
    "Record ideas for future dashboard enhancements.",
    "Record implementation notes, design decisions, or other information",
    "Document every dataset used during this phase.",
    "Provide a high-level description of the dataset",
    "Record the initial characteristics of the dataset before any modifications.",
    "Document the major variable groups within the dataset.",
    "Summarize the major cleaning activities performed during this phase.",
    "Summarize key distributional characteristics.",
    "Summarize important relationships identified between variables.",
    "Summarize higher-order relationships explored during EDA.",
    "Record observations supported directly by the data.",
    "Document hypotheses generated during exploration.",
    "Identify risks that may influence interpretation or later modelling.",
    "Summarize the overall condition of the dataset",
    "Describe the business problem that motivated this analysis.",
    "State the primary objective of the analysis.",
    "Summarize the most important findings.",
    "Describe the expected business value if the recommendations are implemented.",
    "Summarize the primary limitations decision-makers should consider.",
    "Summarize the project in one concise paragraph.",
    "Describe the audience and their primary interests.",
    "Summarize the presentation in one sentence.",
    "Record the primary message for each section of the presentation.",
    "List any dashboards, notebooks, SQL queries, or visualizations that will be demonstrated.",
    "Record likely stakeholder questions and prepared responses.",
    "Identify topics requiring careful explanation.",
    "Record actions to complete after the presentation.",
    "Use this section for speaker notes",
]
PLAYBOOK_REFERENCE = re.compile(r"\bplaybook\b", re.I)
CONFIG_FILES = {".gitignore", ".pre-commit-config.yaml", ".figures-allow", "requirements.txt"}
# .env.example values that are the template's own examples, not a setting the project uses.
ENV_PLACEHOLDER_VALUE = re.compile(r"dataset_name|table_name|<[^>]+>")
TEXT_SUFFIXES = {".md", ".ipynb", ".py", ".sql", ".txt", ".csv", ".json", ".html", ".twb", ".yaml", ".yml", ".toml", ".cfg"}
SKIP = {"tools/check_publication.py"}  # this file contains the patterns it looks for
SKIP_DIRS = (".github/", "tools/")      # PR template comments are prompts on purpose; tools/ holds the checks themselves, whose patterns would match


def tracked_files():
    out = subprocess.run(["git", "ls-files"], capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit("Run from the project root, inside the Git repository.")
    return [Path(p) for p in out.stdout.splitlines()]


def line_of(text, index):
    return text.count("\n", 0, index) + 1


def scaffolding_problems(files):
    """Check 5: files new_project.py created that were never used or never filled in."""
    problems = []
    names = {p.as_posix() for p in files}
    for path in files:
        name = path.as_posix()
        if path.name == ".gitkeep":
            folder = path.parent.as_posix()
            others = [n for n in names if n != name and n.startswith(folder + "/")]
            if others:
                problems.append(f"{name}: not needed, the folder now holds files; delete the .gitkeep")
            else:
                problems.append(f"{name}: folder never used; delete it and its line in the README folder tree")
        elif name == ".figures-allow" and path.is_file():
            lines = [l.strip() for l in path.read_text(encoding="utf-8").splitlines() if l.strip()]
            if all(l.startswith("#") for l in lines):
                problems.append(f"{name}: no figures listed, only the template comments; delete the file")
        elif name == ".env.example" and path.is_file():
            settings = [l for l in path.read_text(encoding="utf-8").splitlines()
                        if "=" in l and not l.lstrip().startswith("#")]
            if not settings:
                problems.append(f"{name}: no settings listed, only the template comments; delete the file "
                                "and the README step that copies it")
            for i, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
                if "=" in line and not line.lstrip().startswith("#"):
                    key, value = line.split("=", 1)
                    if ENV_PLACEHOLDER_VALUE.search(value):
                        problems.append(f"{name}:{i}: template placeholder value: {key.strip()}={value.strip()}")
        elif name == "requirements.txt" and path.is_file():
            loose = [l.strip() for l in path.read_text(encoding="utf-8").splitlines()
                     if l.strip() and not l.lstrip().startswith(("#", "-")) and "==" not in l]
            if loose:
                problems.append(f"{name}: {len(loose)} package(s) not pinned to an exact version, first: "
                                f"{loose[0]}; pin as name==version (pip freeze, keeping the packages the project imports)")
    return problems


def unticked_boxes(name, text):
    """Check 7: open boxes in a published Markdown file, by line."""
    problems, fenced, after_merge = [], False, False
    for i, line in enumerate(text.splitlines(), start=1):
        if line.lstrip().startswith("```"):
            fenced = not fenced
            continue
        if line.startswith("# "):
            # The After the Merge checklist is done after publication, in its own pull request.
            after_merge = line.strip() == "# After the Merge"
        if not fenced and not after_merge and re.match(r"\s*[-*] \[ \]", line):
            problems.append(f"{name}:{i}: unticked box: {line.strip()[6:66]}")
    return problems


def index_problems(files):
    """Check 7: the documentation index against the documents it lists."""
    index = Path("docs/documentation_index.md")
    if not index.is_file():
        return []
    tracked = {p.name: p for p in files}
    problems = []
    for line in index.read_text(encoding="utf-8").splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 4 or not cells[0].endswith(".md"):
            continue
        name, status, updated = cells[0], cells[2], cells[3]
        if "Complete" not in status:
            problems.append(f"docs/documentation_index.md: {name} is '{status}'; complete it, or remove the row "
                            "if the document is not used")
        path = tracked.get(name)
        if path is None or not re.fullmatch(r"\d{4}-\d{2}-\d{2}", updated):
            continue
        last = subprocess.run(["git", "log", "-1", "--format=%cs", "--", path.as_posix()],
                              capture_output=True, text=True).stdout.strip()
        if last and (datetime.date.fromisoformat(last) - datetime.date.fromisoformat(updated)).days > 1:
            problems.append(f"docs/documentation_index.md: {name} Last Updated {updated}, "
                            f"but the file last changed {last}")
    return problems


def notebook_problems(name, text):
    """Check 6 for a notebook: author notes and placeholders in cell sources (outputs are evidence, not notes)."""
    problems = []
    try:
        cells = json.loads(text).get("cells", [])
    except json.JSONDecodeError:
        return problems
    for pos, cell in enumerate(cells, start=1):
        source = "".join(cell.get("source", []))
        found = [m.group(0) for m in NOTEBOOK_INSTRUCTIONS.finditer(source)]
        found += [m.group(0) for rx in PLACEHOLDERS for m in rx.finditer(source)]
        if cell.get("cell_type") == "markdown":
            # LaTeX such as $P[X \mid Y]$ uses brackets too, so maths is removed first.
            prose = MATHS.sub(" ", source)
            found += [m.group(0) for m in MARKDOWN_PLACEHOLDER.finditer(prose)]
        else:
            found += [m.group(0) for m in CODE_PLACEHOLDER.finditer(source)]
        if found:
            problems.append(f"{name}: cell {pos}: author note or placeholder: {found[0][:60]}"
                            + (f" (+{len(found) - 1} more)" if len(found) > 1 else ""))
    return problems


def main():
    problems = []
    files = tracked_files()
    problems += scaffolding_problems([p for p in files if not p.as_posix().startswith(SKIP_DIRS)])
    problems += index_problems([p for p in files if not p.as_posix().startswith(SKIP_DIRS)])
    for path in files:
        name = path.as_posix()
        if name in SKIP or name.startswith(SKIP_DIRS):
            continue
        if PRIVATE.search(name):
            problems.append(f"{name}: private learning notes; remove with `git rm --cached` and keep them in analyst-knowledge-base")
            continue
        if (path.suffix.lower() not in TEXT_SUFFIXES and name not in CONFIG_FILES) or not path.is_file():
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue

        if path.suffix.lower() == ".md":
            for m in COMMENT.finditer(text):
                snippet = " ".join(m.group(0).split())[:70]
                problems.append(f"{name}:{line_of(text, m.start())}: template comment: {snippet}")
            for rx in PLACEHOLDERS:
                for m in rx.finditer(text):
                    problems.append(f"{name}:{line_of(text, m.start())}: placeholder: {m.group(0)}")
            for m in EMPTY_ROW.finditer(text):
                problems.append(f"{name}:{line_of(text, m.start())}: empty table row")
            outside = COMMENT.sub(lambda m: " " * len(m.group(0)), text)   # keep positions for line numbers
            problems += unticked_boxes(name, outside)
            for sentence in TEMPLATE_INSTRUCTIONS:
                at = outside.find(sentence)
                if at != -1:
                    problems.append(f"{name}:{line_of(text, at)}: template instruction: {sentence[:60]}")

        if path.suffix.lower() == ".ipynb":
            problems += notebook_problems(name, text)

        if name in CONFIG_FILES:
            for i, line in enumerate(text.splitlines(), start=1):
                if PLAYBOOK_REFERENCE.search(line):
                    problems.append(f"{name}:{i}: playbook reference: {line.strip()[:60]}")

        if path.suffix.lower() == ".sql":
            # One line per file: an untouched stub has many template lines, and the fix is the same for all.
            found = sorted((line_of(text, m.start()), m.group(0))
                           for rx in SQL_TEMPLATE_TEXT + PLACEHOLDERS for m in rx.finditer(text))
            if found:
                first_line, first_text = found[0]
                problems.append(f"{name}:{first_line}: SQL template text on {len(found)} line(s), "
                                f"first: {first_text}")

        # Template comments are reported above and deleted whole, so they are not searched here.
        searched = outside if path.suffix.lower() == ".md" else text
        for i, line in enumerate(searched.splitlines(), start=1):
            m = PRIVATE_REFERENCE.search(line)
            if m:                               # once per line: the whole reference is removed
                problems.append(f"{name}:{i}: private reference: {m.group(0)}")

        for m in LOCAL_PATH.finditer(text):
            problems.append(f"{name}:{line_of(text, m.start())}: absolute local path: {m.group(0)}")

    if problems:
        print(f"{len(problems)} item(s) to fix before publishing:\n")
        for p in problems:
            print("  - " + p)
        return 1
    print("Ready to publish: no template comments, placeholders, local paths, private notes or references, scaffolding or open boxes found.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
