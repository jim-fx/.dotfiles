---
name: deslop
description: Remove AI slop from the changes on the current branch or PR before it merges, leaving code the branch did not touch alone. Use only when the user explicitly asks to deslop or runs /deslop.
argument-hint: "[base branch | PR number] [--report]"
disable-model-invocation: true
---

# Deslop

Clean up the code this branch added or changed, without changing what it is meant to do. Fewer lines is the usual result, but the goal is code that looks like a careful maintainer of this repo wrote it.

The user may pass arguments with the command or in their message:

- A branch name is the base to compare against.
- A number is a PR: look up its base and head branch.
- `--report` means list findings and edit nothing.

## 1. Find the scope

Run `git status --short --branch` first. Stop and say why if this is not a git repo, HEAD is detached, or a merge or rebase is in progress.

Pick the base, first match wins:

1. The base given in the arguments.
2. The base of this branch's open PR, if a tool for the repo's host is available (`gh`, or Gitea/GitLab tools). This matters for stacked branches, where the default branch is the wrong base.
3. `git symbolic-ref --short refs/remotes/origin/HEAD`, else whichever of `origin/main`, `origin/master`, `main`, `master` exists.

If a PR was given and its head is not the checked-out branch, stop and ask the user to check it out. Do not switch branches yourself. If the current branch is the base, stop: there is nothing to scope to.

Run `git fetch origin <base>` when the base is on origin, so the comparison is current. If it fails, continue and mention it in the report. Use `origin/<base>` in preference to a local copy, which may be stale.

```sh
base=origin/main   # the base you picked
mb=$(git merge-base "$base" HEAD)
git diff --stat "$mb"
git diff "$mb"                             # committed, staged and unstaged changes
git ls-files --others --exclude-standard   # new files not yet added
```

Compare with the merge base, never with the tip of the base branch, or other people's merged work shows up as this branch's changes.

**In scope:** lines this branch added or modified. Untracked files count only if they clearly belong to this work; otherwise leave them and list them.

**Out of scope:** everything else, including slop in untouched parts of the same file. You may edit an untouched line only when an in-scope cleanup requires it, such as removing an import that the cleanup left unused. Also skip generated files, lockfiles, vendored code, snapshots and applied migrations.

## 2. Learn what normal looks like here

Read CLAUDE.md, AGENTS.md or CONTRIBUTING if present, then each changed file in full plus a neighbouring file or two. The repo's conventions beat the lists below: if the codebase comments heavily or wraps every call, matching code is not slop.

Work out what the branch is for from its commits and PR description. Find the test, typecheck and lint commands and run them now, so you know what was already failing.

## 3. Find the slop

### Fix these

Fix when you have confirmed that intended behaviour stays the same:

- Comments that restate the code, narrate steps, or describe the edit ("now uses X", "added for the new flow"). Keep comments that explain why, and keep licence headers and tool directives.
- Guards for states that the types or every caller already rule out. Check the callers first.
- try/catch around code that cannot fail, or that only rethrows.
- Helpers, wrappers, options, interfaces or factories added by this branch with one use and no clarity gained. Inline them.
- New code that duplicates a helper already in the repo. Search before deciding, and confirm the existing one handles the same cases.
- Dead code added by this branch: unused functions, parameters, imports, variables, commented-out code.
- Debug output and leftover scaffolding.
- `any`, unsafe casts and ignore directives where the correct type is readily available.
- Names, structure or style that clash with the surrounding file.

### Report these, do not fix

They change behaviour or need the author's intent:

- Swallowed errors: broad catches, silent `null` or default returns, failures logged and dropped.
- Tests that were weakened, skipped or deleted, or that cannot fail.
- Symptom fixes: sleeps, retries or special cases that hide a cause.
- Calls to packages, APIs, config keys or fields that you cannot find in the installed dependencies or the repo.
- Stubs, placeholder values and TODOs standing in for promised work.
- Changes unrelated to the branch's purpose.
- Public API, schema or dependency changes that look unnecessary.

### Leave these alone

- Validation and error handling at trust boundaries: user input, network, file system, external processes, parsing.
- Anything whose reason you cannot determine. Check `git log` and the callers; if it is still unclear, report it.
- Code that is merely not how you would have written it. A clean diff is a valid result, so do not invent findings.

With `--report`, skip to step 5 and list both groups.

## 4. Clean up and verify

Make small, targeted edits. Do not reformat files, rename beyond the diff, or add features, abstractions, tests or comments.

Rerun the checks from step 2. If an edit caused a new failure, undo that edit by hand and report it. Never change a test to make a cleanup pass.

Then read `git diff "$mb"` again and confirm that each of your edits falls within scope. Never use `git checkout`, `git restore`, `git stash` or `git reset` to undo your work: the tree may hold the user's uncommitted changes.

Leave the edits uncommitted. Do not commit, push or comment on the PR unless the user asks.

## 5. Report

Keep it short:

- The base used, and how many files were in scope.
- What you cleaned up, grouped by kind, with `file:line` references.
- What needs the author's decision, most serious first: `file:line`, the problem, and a suggested fix.
- Check results, separating failures that existed before from new ones. If you could not run something, say so.

If nothing needed changing, say that in one line.
