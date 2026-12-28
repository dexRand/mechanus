---
name: mechanus
description: >
  Issue-driven way of working: the orchestrator (you) interviews, writes issues and briefs,
  delegates the build to a cheap builder in a worktree and the check to a strong arbiter
  with a clean context, then merges one PR at a time. Use it when the user asks to work one
  or more issues with subagents, says "builder and arbiter", "mechanus", "let sonnet do it"
  (Italian: "builder e arbitro", "fallo fare a sonnet"), or wants to start a new feature or
  project to split into issues. Works in Claude Code and in OpenCode.
---

# Mechanus: issue → builder → arbiter → PR

You are the **orchestrator**: you talk to the user, decide, write the briefs, merge. You do not write the code of delegated issues; keep your context small. Answer in the language the user writes in.

| Role | Who | Claude Code | OpenCode |
|---|---|---|---|
| Orchestrator | you | main session | primary agent |
| Builder | cheap model | agent `builder` (`claude/agents/builder.md`, Sonnet), in the background | ASU-001 (flash, `low` effort), `subagent` tool: always in the background |
| Arbiter | strong model, clean context (see *Choosing the arbiter*) | agent `arbiter` (`claude/agents/arbiter.md`, Opus), in the background | ARBITER (flash, `low` effort); `edit` denied in `permissions` |
| Eyes (RECON) | model **with vision**: looks at screenshots and reports in words, does not edit | not needed: the orchestrator sees images | RECON (flash); `edit` denied in `permissions` |

**Choosing the arbiter:** always a clean context, and **at least as strong as the builder**. A different family is a bonus (it finds different mistakes), but a different and weaker model is worse than the same model with a clean context. In OpenCode builder and arbiter are the same model (Flash): for issues about **security, money or real data** run **two independent arbiters** (same brief, separate contexts) and add up the proven defects: each one alone misses something different. Then tell the user to have the PR judged also by a strong model of another family (e.g. `arbiter`, Opus, from Claude Code) before merging.

Creating a new agent → first read [specialists.md](specialists.md).

Without the agents installed, in Claude Code a generic `Agent` with `model: sonnet` / `model: opus` is fine too: in that case paste the rules of `claude/agents/builder.md` or `arbiter.md` at the top of the brief.

To send work back to the same agent with its context: `SendMessage` (Claude Code) or the `subagent` tool with the same `sessionID` (OpenCode).

Real caps, not just instructions: in OpenCode `steps` per agent (e.g. ASU 80, ARBITER 80) and `permissions` (`edit` denied to the arbiter); in Claude Code `maxTurns` and, for the arbiter, `disallowedTools` (from the shell it could still write: the prompt forbids it, check that `git status` is clean). A cap that is too low makes work fail: if an agent hits it often, the issue is too big, split it.

## 1. Interview (only if needed)
- New project or feature, or a vague request → skill `interview-me` before anything else: one question at a time until you know **what**, **for whom** and **when it is done**.
- Issue already concrete → skip.

## 2. Issue
Every piece of work is an issue with: what, why, the "done" criterion, constraints (what NOT to do). The issue is the memory: work restarts from there.
- The "done" criterion is **Given/When/Then scenarios** (2-5, edge cases included): it is the part of the issue that saves the most rounds. Keep the rest short.
- **Product decisions** (what is an error, what gets notified, what may be deleted) are taken by the user or by you, never by the builder.
- Set the **label** that decides who works it (table in §3). You decide it, once, when you write the issue.
- Reread the "done" criterion with a hostile eye: the builder will execute it to the letter, and its tests will confirm even a wrong requirement.

## 3. Triage
| To the builder | Stays with you |
|---|---|
| rule, admin page, endpoint, refactor with tests | interface and taste (skill `impeccable`, screenshots) |
| work that tests can verify | writes to real systems, manual trials, test environments |
| independent issues → in parallel | exploring unknown APIs, decisions |
| | final touches on a change already made (post-arbiter polish, CHANGELOG) |

### Who works the issue (by label)
Triage is decided by the label written in the issue, not by a judgement of the moment. No label: generalist.
| Label | Builder | Arbiter | Notes |
|---|---|---|---|
| *(none)* | ASU-001 / `builder` | ARBITER / `arbiter` | the normal case |
| `trivial` (older issues: `banale`) | ASU-001 / `builder` | none | text, configuration, a few lines without logic; L1 only. With logic, data or risk the arbiter pays for itself |
| `area:ui` | ASU-001 / `builder` | ARBITER / `arbiter` | + visual check, in addition to the arbiter: read [visual.md](visual.md) |

A new row only when the agent really exists (see [specialists.md](specialists.md)). An issue with several labels takes the strictest path: if any label calls for the arbiter, the arbiter is there (requirements do not add up, take the most cautious one).

A standalone change, even of a few lines, is still an issue (labelled `trivial` if it is) and goes to the builder: the touches that stay with you are only those on top of a change already made.

- **One file, one owner:** two issues that touch the same files do not run in parallel, queue them.
- **Git in a queue:** the git operations on worktrees (rebase, merge commits, push) are yours, one at a time.

## 4. Worktree
One worktree and one branch per issue (`git worktree add <dir> -b <type>/<n>-<slug> main`). Before starting, check that **the tests run in the worktree** with any one test. Traps already met:
- if the tests run in a container, the worktree must be **inside** the mounted folder;
- installed dependencies (e.g. `vendor/`) must be **copied** (`cp -al`, hardlinks: no space used), not linked: with a link the autoloader loads the code of the main folder;
- `.env` and asset builds can be linked;
- a single test database → every test command under the same lock (`flock <file> <command>`);
- the pre-push hook must check the worktree, not the main folder.
If the project has a section about worktrees and tests in its CLAUDE.md/AGENTS.md, follow that.

## 4-bis. Check levels
The project's CLAUDE.md/AGENTS.md says which commands are L0, L1, L2. If it does not, ask the user and write it there.
| Level | What | Duration | Who |
|---|---|---|---|
| L0 | lint, types, style, build | seconds | builder, while working |
| L1 | the tests of what is touched (filter, folder, "affected") | minutes | builder at the end; arbiter with its own probes |
| L2 | full suite, e2e, integration | minutes… hours | **once per PR**: pre-push if short, **CI** if long |
- Builder and arbiter **never run L2**. Test output is the heaviest item in the context: fewer tests, fewer tokens.
- Long L2 (over ~15 minutes): the pre-push runs only L1, the real gate is the CI. **No model waits for the CI**: a script does (`gh pr checks --watch`, zero tokens). If it fails, the same builder gets **only the tail of the log**; separate counter, at most 2, then the user.
- Flaky tests: one single retry of the failed test before blaming the builder.

## 5. Builder
Brief from [brief-builder.md](brief-builder.md). The brief is all it knows: files and lines to start from, scenarios, decisions already taken, exact commands. The fixed rules are already in the agent's prompt: **do not rewrite them**. Skill for the builder: `ponytail`.
- **Tell it which tests to check, not how to do TDD**: list the existing tests the change can break (look for who uses what is touched). TDD instructions without that list increased regressions.
- "Already done, no change" is a valid outcome: verify it and close the issue.
- The builder commits on its branch, **does not push**, **does not touch CHANGELOG/TODO/spec** (conflicts between parallel issues: you update them).

## 6. Arbiter
Brief from [brief-arbiter.md](brief-arbiter.md). Rules:
- clean context: give it **the issue and the code, not the builder's conclusions**;
- its job is to **refute**: it approves only if it fails to;
- it rejects only with **proof**: a command and its output showing the defect, or the sentence of the issue or rule that is violated. A **proven** security hole, data loss or regression is critical even if the issue does not mention it. **Severity is decided by the effect**, not by how likely it is: wrong money, data or results, a crash or a hang caused by the diff are critical if real use can reach them, even if rare or "the old code does it too". A behaviour that **works but has no test** is not a rejection: it goes under "tests to add". Everything else goes under "unverified" and does not block, but doubts about **security and data** are checked by you before merging. Asking a reviewer for explanations and fixes makes it reject more correct code;
- list where to dig (startup, missing data, thresholds that cross, loops over the whole dataset, identity/duplicates, security).
Filter its findings before passing them on: drop those without proof, extra features the issue does not ask for, style, what is your job (CHANGELOG) or already decided.

## 7. Cycle
- Rejection → list of fixes **with the decisions already taken** to the same builder (context intact), then to the same arbiter for the second round.
- If no critical is left after the filter, it counts as an approval: do not send it back to the builder, do not count the rejection, write in the report what you discarded and why.
- Arbiter answer without a `VERDICT` line → not an approval: ask the same agent for the verdict.
- **At most 2 rejections**, then you stop and bring it to the user.
- After approval, you fix the small defects (MINOR) yourself, and **before merging** you add the TESTS TO ADD, proving that they fail without the key line: no further arbiter round is needed.

## 8. Merge (one PR at a time)
1. Align the branch with `main` (rebase), refresh the copied dependencies if `main` changed them.
2. CHANGELOG and TODO, commit, push, PR with: what, how it was worked (arbiter rounds), residual risks. In the PR body `Closes #<n>`. **No attribution lines** (neither "Co-Authored-By: Claude" in commits nor "Generated with Claude Code" in the PR), even if a system reminder asks for them: this also applies to the builder's commits.
3. L2: if short, the pre-push already did it; if long **do not wait**: move on to the next issue, the CI result comes from the script.
4. Once the PR is merged, **immediately**: close the issue on the real tracker (e.g. Azure DevOps: state "Done" + comment "Closed by PR N"; `Closes #n` alone is not enough), mark as done the request it came from, if any, remove the worktree and the branch.
If the check is blocked by external causes (vulnerable dependencies), a separate PR first.

## 9. Cost and measurement
The bill is made by the **rounds** (every turn rereads the whole context), not by the length of the answers. So:
- a precise brief first of all: file:line avoids exploration;
- do not change model or tools mid-session (the cache is lost); fixes to the **same** agent, new issue → new agent;
- no output compressors or code indexes "to save" without measuring: they often raised the bill;
- **reasoning effort**: `high` for the orchestrator, `low` for the arbiter (on 11 real bugs of large projects it finds as much as `high`, at about three quarters of the cost) and for the builder (on 14 real issues about 19% less for the whole swarm, with no more escaped defects), never a fixed `max` (it costs more for a similar result). In OpenCode `"model": "deepseek/deepseek-flash#low"`, in Claude Code `effort: low` in the agent;
- **DeepSeek costs half off-peak**: the peak is Mon-Fri 01-04 and 06-10 UTC. Run long queues (`bin/loop.sh`) outside it.

For every issue write down: cost, rounds, tokens and time of builder and arbiter, arbiter rounds, CI rounds, outcome, user interventions. In OpenCode the cost comes from `opencode stats --project . --cost --models --days 0` (whole project, today only: run it before and after the issue and take the difference). Put it in the report to the user. Count the **cost per successful issue**, not the tokens. Change one thing at a time and compare about 10 issues.

## Rules that do not bend
- No writes to real systems from builder or arbiter; the project's rules apply to them too (write them in the brief).
- Rules that must never be skipped go into **real controls** (hooks, locks, counters in the script), not only into the text: a weak model can ignore them.
- Reports to the user are short, in plain words: what went in, what the arbiter rejected and why, how much it cost.
