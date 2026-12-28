# Brief template for the arbiter

Give it the issue and the code, **not** the builder's report.

Stance, checks and verdict format are in the agent's prompt: only what changes goes here. With a generic agent, first paste the rules of `claude/agents/arbiter.md` (in the mechanus repo, where this skill comes from). If you cannot find the file, stop: without those rules the brief does not go out.

```
Worktree: <path>, branch <branch>. Diff: `git -C <worktree> diff main...HEAD`. Rules: <worktree>/CLAUDE.md.
L1 and your probes, ONLY like this: <command with lock>. L2, never run: <command>.

## The issue (#<n>), verbatim
<text, scenarios included>
<decisions given to the builder, if any>

## Dig here
<2-4 suspicious points of this change: startup, missing data, thresholds that cross, permissions, loops over all the data>
```

Second round, to the same arbiter:

```
Re-review #<n>, round 2: commit <sha> addresses your rejection. Decided fixes (don't relitigate): <list>.
Verify only: the criticals are really fixed, the fixes didn't add new risks (<which ones you suspect>), new tests not tautological, L1. Same evidence rule, same output format.
```
