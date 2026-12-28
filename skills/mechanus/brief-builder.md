# Brief template for the builder

Fill in the parts between `<>`. Write it in the language the model handles best (English costs fewer tokens); interface strings stay in the project's language.

The fixed rules (where to edit, no push, no L2, waste, report) are in the agent's prompt: only what changes goes here. With a generic agent, first paste the rules of `claude/agents/builder.md` (in the mechanus repo, where this skill comes from). If you cannot find the file, stop: without those rules the brief does not go out.

```
Worktree: <absolute path>, branch <branch>. Commit: <language and format>.
L0: <command>. L1: <exact command, with lock and folder>. L2, never run: <full suite command>.
Real systems you must not touch: <which>.

## Issue #<n> — <title>
<issue text>

## Done when
<Given/When/Then scenarios, edge cases and "must NOT happen" included>

## Decisions already taken (do not re-decide)
<classes/names, keys, validation limits, routes, what happens in the edge cases>

## Start here
<file:line to start from, existing code to reuse, call sites to change>

## Tests at risk
<existing tests the change can break: exact paths>
```

For a rejection, to the same builder:

```
ARBITER rejected #<n> (round <k> of max 2). Fix in the same worktree/branch, new commit, same test rules.
<if main changed: rebase + refresh the copied dependencies>
1. CRITICAL — <problem, proof: command and output>. Fix (decided): <solution>. Test: <case>.
...
Report: commit, tests.
```
