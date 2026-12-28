# Models

## Change it

```bash
./install.sh model                 # asks
./install.sh model deepseek        # DeepSeek Flash, the one MECHANUS was tried with
./install.sh model free            # a free OpenCode model, no key
./install.sh model provider/name   # any model listed by: opencode models
```

For one agent only, edit the line `model:` in `~/.config/opencode/agents/<agent>.md`. Updates keep it.
A new provider: `opencode auth login <provider>`.

| Agent | Default | What it needs |
|---|---|---|
| MONOLITH-00 | `deepseek/deepseek-flash#high` | a good reasoner: it takes the decisions |
| ASU-001 | `deepseek/deepseek-flash#low` | a cheap model that writes code |
| ARBITER | `deepseek/deepseek-flash#low` | at least as strong as the builder |
| RECON | `deepseek/deepseek-flash` | a model that sees images |

After the `#` goes the reasoning effort. `low` for builder and arbiter cost about 19% less on the
same 14 issues, with no more defects.

## DeepSeek

`deepseek/deepseek-flash` always points to the latest Flash. Off-peak it costs half: the peak is
Mon-Fri 01:00-04:00 and 06:00-10:00 UTC, so run long queues outside it.

## Free models

They need no key: on 28 December 2026 two of them answered and ran commands. The whole team was
never tried with them. **Before using them on private code, check what the provider does with your
data**, and expect limits and changes without notice.

## Claude Code

`builder` uses Sonnet and `arbiter` uses Opus. Change them in `claude/agents/*.md`.
