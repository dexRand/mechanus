# Creating a specialised agent

A new agent (builder or arbiter) is created **only if it changes something a prompt cannot change**: the **model** (e.g. vision, stronger for data, cheaper for text), the **tools/permissions** (e.g. `bin/screenshot.sh`, `edit` denied) or the **caps** (`steps`, locks). RECON is the typical case: it has `edit` denied and a model that must have vision.
- Everything else (conventions, the checklist of a kind of work) goes into a **skill** or into the brief, not into a "personality": the same model with another persona is still the same model, and N prompts to keep aligned drift apart.
- The name says the function (`ASU-UI`, `ARBITER-SEC`), not a number: the orchestrator also chooses by name.
- The specialist's prompt starts from a **copy** of the generic one (`agents/ASU-001.md` or `agents/ARBITER.md`; in Claude Code `claude/agents/builder.md` or `arbiter.md`) and adds the difference: the brief no longer repeats the common rules.
- Specialisation pays off most in **review**: an arbiter with a narrow checklist (security, data) finds what a generic one skips.
- **One at a time, measured**: a new specialist works about 10 issues of its label; compare tokens, arbiter rounds and outcome with the generalist (SKILL.md §9). If it does not win, it goes. If it stays, add its row to the table in SKILL.md §3.
