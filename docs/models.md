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

They need no key and cost nothing: good to try MECHANUS, not to work with it every day.

The whole team was tried on 29 December 2026 with the one the installer picks,
`opencode/deepseek-v4.1-flash-free`. The two issues it finished were like DeepSeek's on the same
issues, down to the same one defect found by a stronger model. It reads images too. Then OpenCode answered **Free usage limit reached**, during the fourth issue and
after about 270 answers of the model. Almost all the free models share that limit, so changing model
rarely helps, and OpenCode does not say when it starts again.

When it stops you, the branch and its commits are still there. Wait, or add a DeepSeek key (an issue
costs a few cents) and run `./install.sh opencode` again: the agents move to it by themselves, unless
you had chosen the free model yourself (then `./install.sh model deepseek`).

**Your code goes to the provider of the model.** For the one above
[OpenCode says](https://opencode.ai/docs/zen/) that nothing is kept or used for training; for others
it is kept, and used to improve the model. Read that page before using them on private code. They
are free "for a limited time": they can change or disappear.

## Claude Code

`builder` uses Sonnet and `arbiter` uses Opus. Change them in `claude/agents/*.md`.
