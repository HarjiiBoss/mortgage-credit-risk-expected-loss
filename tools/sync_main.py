#!/usr/bin/env python3
"""
sync_main.py

Brings a repository back to an up-to-date main after a pull request is merged, and deletes
the local branches that are finished (Playbook Part V → Branching Strategy). Run it inside any
repository, on any branch:

    python3 tools/sync_main.py                       # in a project made by new_project.py
    python3 ~/analytics-playbook/tools/sync_main.py  # in any other repository
    python3 tools/sync_main.py --check               # only report whether main is behind

What it does, in order:

  1. Stops if a tracked file has uncommitted changes, and lists them. Nothing is changed.
     (Untracked files stay where they are; they are listed as a reminder.)
  2. Fetches from GitHub, switches to main and pulls. It never merges: if local main has
     commits GitHub does not have, it stops.
  3. Deletes a local branch only when both are true:
       - its copy on GitHub is gone (deleted after the merge);
       - its changes are in main.
  4. Lists every branch it kept, with the reason.

Why step 3 does not use `git branch --merged`: a squash merge puts the branch's changes on main
as one new commit, so Git does not see the branch's own commits there and calls it unmerged.
Instead, the branch's changes are combined into one commit and `git cherry` looks for a commit
on main that makes the same changes. A branch cut from another feature branch arrives as two
squash merges, so no single commit matches; a trial merge then asks whether merging the branch
now would change main at all. If not, everything in it is already there.

A deleted branch can be brought back: the last line printed for it gives the command.

--check changes no branch and no file. It is the pre-push hook: it warns when local main is
behind GitHub, and always exits 0, so it never blocks a push.

Exit code 0 when main is up to date, 1 when it stopped before finishing.
"""

import argparse
import os
import subprocess
import sys

MAIN = "main"
REMOTE = "origin"


def git(*args, timeout=None, env=None):
    """Run a git command and return its result, with output captured as text."""
    return subprocess.run(["git", *args], capture_output=True, text=True, timeout=timeout,
                          env={**os.environ, **(env or {})})


def out(*args, **kwargs):
    """The output of a git command, without the final line break."""
    return git(*args, **kwargs).stdout.rstrip("\n")


def stop(message):
    print(message)
    sys.exit(1)


def fetch(timeout=60):
    """Update what this clone knows about GitHub. --prune forgets branches deleted there."""
    try:
        return git("fetch", "--quiet", "--prune", REMOTE, timeout=timeout).returncode == 0
    except subprocess.TimeoutExpired:
        return False


def commits_behind():
    """How many commits GitHub's main has that local main does not."""
    count = out("rev-list", "--count", f"{MAIN}..{REMOTE}/{MAIN}")
    return int(count) if count.isdigit() else 0


def check_only():
    """The pre-push hook: a warning, never a failure."""
    if not fetch(timeout=20):
        print("Could not reach GitHub, so main was not checked.")
        return 0
    behind = commits_behind()
    if behind:
        print(f"WARNING: local main is {behind} commit(s) behind GitHub. The push goes ahead. "
              "Run tools/sync_main.py before you start the next branch.")
    return 0


def changes_in_main(branch):
    """True when main holds the branch's changes, whether merged, rebased or squash-merged."""
    if git("merge-base", "--is-ancestor", branch, MAIN).returncode == 0:
        return True
    base = out("merge-base", MAIN, branch)
    if not base:
        return False
    # One commit with all the branch's changes. It belongs to no branch, and Git removes it later.
    # The name and email are needed to make a commit; they are never published.
    who = {"GIT_AUTHOR_NAME": "sync", "GIT_AUTHOR_EMAIL": "sync@localhost",
           "GIT_COMMITTER_NAME": "sync", "GIT_COMMITTER_EMAIL": "sync@localhost"}
    squashed = out("commit-tree", f"{branch}^{{tree}}", "-p", base, "-m", "squash", env=who)
    # git cherry prints "- <commit>" when main already has a commit with the same changes.
    if squashed and out("cherry", MAIN, squashed).startswith("-"):
        return True
    # The trial merge, made in Git's own storage: no branch and no file changes. It prints the
    # merged result first; 0 means a clean merge and 1 a conflict (so not all of it is in main).
    trial = git("merge-tree", "--write-tree", MAIN, branch)
    if trial.returncode in (0, 1):
        return trial.returncode == 0 and trial.stdout.split()[0] == out("rev-parse", f"{MAIN}^{{tree}}")
    # Git before 2.38 cannot do that: delete only when the branch's files are the same as main's.
    return git("diff", "--quiet", MAIN, branch).returncode == 0


def clean_branches():
    """Delete finished branches; return (deleted, kept) for the report."""
    deleted, kept = [], []
    # %(upstream:track) is "[gone]" when the branch was pushed and its copy on GitHub is deleted.
    rows = out("for-each-ref", "refs/heads",
               "--format=%(refname:short)%09%(objectname:short)%09%(upstream)%09%(upstream:track)")
    for row in rows.splitlines():
        branch, tip, upstream, track = row.split("\t")
        if branch == MAIN:
            continue
        if not upstream:
            kept.append(f"{branch}: never pushed to GitHub")
        elif track != "[gone]":
            kept.append(f"{branch}: still on GitHub (open pull request, or not deleted there after the merge)")
        elif not changes_in_main(branch):
            kept.append(f"{branch}: gone from GitHub, but its changes are not all in main. Check it before "
                        f"deleting: git diff {MAIN}...{branch}")
        elif git("branch", "-D", branch).returncode == 0:
            deleted.append(f"{branch}  (to bring it back: git branch {branch} {tip})")
        else:
            kept.append(f"{branch}: Git could not delete it (is it open in another worktree?)")
    return deleted, kept


def main():
    p = argparse.ArgumentParser(description="Update main after a merge and delete finished local branches.")
    p.add_argument("--check", action="store_true",
                   help="Only warn if local main is behind GitHub; change nothing (used by the pre-push hook)")
    args = p.parse_args()

    if git("rev-parse", "--is-inside-work-tree").stdout.strip() != "true":
        stop("Run this inside a Git repository.")
    if git("rev-parse", "--verify", "--quiet", MAIN).returncode != 0:
        stop(f"This repository has no local {MAIN} branch.")
    if args.check:
        return check_only()

    changes = out("status", "--porcelain", "--untracked-files=no")
    if changes:
        stop("Stopped: these files have uncommitted changes. Commit them, or put them aside with "
             "git stash, then run this again.\n" + changes)

    if not fetch():
        stop("Stopped: could not fetch from GitHub. Check the connection and `git remote -v`.")
    switched = git("switch", MAIN)
    if switched.returncode != 0:
        stop("Stopped: could not switch to main.\n" + switched.stderr.strip())
    behind = commits_behind()
    # --ff-only moves main forward to GitHub's version and refuses anything that needs a merge.
    pulled = git("merge", "--ff-only", "--quiet", f"{REMOTE}/{MAIN}")
    if pulled.returncode != 0:
        stop("Stopped: local main could not move forward to GitHub's main.\n" + pulled.stderr.strip())
    ahead = out("rev-list", "--count", f"{REMOTE}/{MAIN}..{MAIN}")
    if ahead != "0":
        stop(f"Stopped: local main has {ahead} commit(s) that GitHub's main does not. Work belongs on a "
             f"branch: git log {REMOTE}/{MAIN}..{MAIN}")

    print(f"main: up to date ({behind} new commit(s)). Latest: {out('log', '-1', '--format=%h %s')}")
    deleted, kept = clean_branches()
    print("\nDeleted:" if deleted else "\nDeleted: none")
    for line in deleted:
        print("  " + line)
    if kept:
        print("\nKept:")
        for line in kept:
            print("  " + line)
    untracked = out("ls-files", "--others", "--exclude-standard", "--directory")
    if untracked:
        print("\nUntracked (not touched):")
        for line in untracked.splitlines():
            print("  " + line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
