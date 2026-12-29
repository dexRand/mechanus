# MECHANUS

A small team of AI agents that works on your code **one issue at a time**: one agent plans, a cheap
one builds, another one tries to prove the work wrong. You decide and merge.

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![OpenCode 2](https://img.shields.io/badge/OpenCode-2-blue.svg)](https://opencode.ai)
[Italiano](README.it.md)

In our trials an issue costs a few cents with DeepSeek. About one approved issue in four still had
a defect that only a stronger reviewer found: see [Before you trust it](#before-you-trust-it).

## Start: pick one

| You want | You need | Go to |
|---|---|---|
| to try it on your computer, now | Docker | [Docker](#docker) |
| a machine at home that is always on | Proxmox, or any Ubuntu 24.04 | [Homelab](#homelab) |
| only the method, in the tool you already use | Claude Code or OpenCode | [Just the method](#just-the-method) |

A model key is optional: without one, the OpenCode agents use a free model, enough for a few issues
before its [usage limit](docs/models.md#free-models).

### Docker

```bash
git clone https://github.com/dexRand/mechanus.git && cd mechanus
WORKSPACE=~/my-project DEEPSEEK_API_KEY=sk-... docker compose up
```

The first time it builds for a few minutes, then it prints the address, the user and the password.
Log in to GitHub once, from another terminal in the same folder:

```bash
docker compose exec mechanus gh auth login
docker compose exec mechanus gh auth setup-git
```

Open the page, choose the agent **MONOLITH-00** and write: *work issue #1*.
More: [docs/docker.md](docs/docker.md).

### Homelab

You already have an Ubuntu 24.04 (a container, a virtual machine or a server). On it, as root:

```bash
apt-get update && apt-get install -y git
git clone https://github.com/dexRand/mechanus.git /workspace/mechanus
DEEPSEEK_API_KEY=sk-... bash /workspace/mechanus/bin/new-lxc.sh
```

You have Proxmox and no machine yet: OpenTofu creates it and Ansible sets it up, both from your
computer. Follow [docs/homelab.md](docs/homelab.md).

### Just the method

```bash
git clone https://github.com/dexRand/mechanus.git && cd mechanus
./install.sh claude       # or: ./install.sh opencode
```

Then, in your project:

- **Claude Code**: write *work issue #1 with mechanus*. It uses Claude's own models.
- **OpenCode**: choose the agent **MONOLITH-00** and write *work issue #1*.

Run it again to update; `./install.sh remove claude` (or `opencode`) takes everything back.

## Architecture

```mermaid
flowchart TB
        M[MONOLITH-00<br/>orchestrator<br/>deepseek-flash]
        A[ASU-001<br/>builder · L0/L1<br/>deepseek-flash]
        R[ARBITER<br/>refutes · no edits<br/>deepseek-flash]
        C[RECON<br/>vision<br/>deepseek-flash]
    M -->|brief| A
    M -->|issue + code| R
    M -->|screenshot| C
    R -->|reject: fixes, max 2| A
    M -->|PR| CI[(CI gate · L2)]
    CI -->|log tail, max 2| M
```

## Agents

| Agent | Role | OpenCode | Claude Code |
|-------|------|---------------|-------------|
| **MONOLITH-00** | Orchestrator — talks to you, writes issues and briefs, takes product decisions, merges, reports | `deepseek/deepseek-flash#high` | the session itself |
| **ASU-001** | Builder — one issue in its own worktree, every scenario tested, L0/L1 only, commits, never pushes | `deepseek/deepseek-flash#low` | `builder` (Sonnet) |
| **ARBITER** | Arbiter — clean context, tries to **refute** the diff against the issue, measures; cannot edit | `deepseek/deepseek-flash#low` | `arbiter` (Opus) |
| **RECON** | Vision — inspects screenshots and reports in text; cannot edit | `deepseek/deepseek-flash` | not needed (Claude sees images) |

The swarm runs on one model: a clean context matters more than a different name. For issues on
security, money or real data, add a review by a **strong model of another family** (it catches
different errors); a weaker one is worse than the same model with a clean context.

## Models

In OpenCode each agent is a file in `~/.config/opencode/agents`, with its model inside.
`./install.sh model` changes it for all four: DeepSeek, a free model, or any other one.
Details, efforts and costs: [docs/models.md](docs/models.md).

## Workflow

1. **Interview** (only for vague requests): `interview-me`, one question at a time.
2. **Issue**: what, why, when it is done, what NOT to do. The issue is memory and
   resume point. Product decisions are yours or MONOLITH's, never the builder's.
3. **Triage**: testable logic → builder; UI taste, real systems, unknown APIs and
   few-line touches → orchestrator. Trivial issues skip the arbiter. Issues touching
   the same files never run in parallel.
4. **Worktree** per issue (`<type>/<n>-<slug>`); check that tests run there first.
5. **Builder** gets a brief from `brief-builder.md`: start files, decisions already
   taken, exact commands, red lines.
6. **Arbiter** gets the issue and the code (never the builder's reasoning) from
   `brief-arbiter.md`, runs L1 and its own probes, approves only if it fails to
   refute.
7. **Loop**: fixes go back to the same builder session; **max 2 rejections**, then you.
8. **Merge**: one PR at a time; only the orchestrator rebases, updates
   CHANGELOG/TODO, pushes and closes the issue.
9. **Measure**: tokens, time, arbiter rounds, CI rounds per issue.

```mermaid
flowchart LR
    U[you] -->|issue| M[MONOLITH-00]
    M -->|brief| A[ASU-001]
    A -->|diff| R[ARBITER]
    R -->|reject · max 2| A
    R -->|approve| M
    M -->|push + PR| G[(CI gate)]
    G -->|red · log tail · max 2| M
    G -->|green| P[PR ready for you]
```

### Check levels: why it stays cheap and fast

Each project's `AGENTS.md` names three commands (template in the root `AGENTS.md`):

| Level | What | Time | Who |
|-------|------|------|-----|
| L0 | lint, types, build | seconds | builder while working |
| L1 | tests of what you touch | minutes | builder at the end, arbiter with its probes |
| L2 | full suite / e2e | minutes… hours | **once per PR**: pre-push if short, **CI** if long |

Agents never run L2. Test output is the heaviest thing in a context, and on a project
with a 2-hour gate the old loop ran it up to three times per review round.

Long test suites run in the CI, and a script waits for them without using a model:
[docs/ci.md](docs/ci.md).

## Before you trust it

What we measured in December 2026, on real issues of one project, with DeepSeek Flash:

- An issue costs about 4 cents and takes 5 to 10 minutes. The issues were written with care, with
  *Given / When / Then* scenarios: vague ones do worse.
- The arbiter approved almost everything. Reviewed again by a stronger model, **about one approved
  issue in four had a real defect**. For changes that touch data, keys, money or installation, have
  a strong model of another family, or a person, look at the PR before you merge.
- Free models: 2 issues out of 5 finished, as good as with DeepSeek, then the usage limit.
- Not tried: the Proxmox part on a real Proxmox.
- Mac: the installer passed only part of its tests there. If you have one,
  [help is welcome](https://github.com/dexRand/mechanus/issues/55).

## Layout

| Folder | What |
|---|---|
| `install.sh` | installs the skill and the agents in Claude Code or OpenCode |
| `skills/mechanus/` | the method: procedure and brief templates |
| `agents/`, `claude/agents/` | the agents, for OpenCode and for Claude Code |
| `ansible/` | sets up a machine; Docker uses the same steps |
| `tofu/` | creates the machine on Proxmox |
| `tests/` | what the [CI](docs/ci.md) runs; `bash tests/quick.sh` before you push |
| `docker/`, `docker-compose.yml` | the container |
| `bin/` | `loop.sh` (a list of issues, then the CI), `issue.sh`, `screenshot.sh`, `new-lxc.sh` |
| `AGENTS.md`, `templates/` | index of your projects, CI template |

## Principles

- **Issue-driven** — the issue is memory and state.
- **Separate who builds from who checks** — clean context, mandate to refute, measure.
- **Decisions stay with humans** — the builder executes, it never decides what is an error.
- **Slow gates once** — agents run L0/L1; L2 runs once per PR, waited for by a script.
- **Hard limits, not just words** — step caps, edit denied to the arbiter, max rounds counted by the script.
- **Minimal tokens** — load only what is needed, short briefs, log tails instead of logs.
- **Atomic** — one worktree, one branch, one PR per issue.
- **Simple, not a framework** — one machine, one token, no sandbox ceremony.

## License

[GNU AGPL-3.0](./LICENSE) — Copyright (C) 2026 dexRand.
