# Intent: three ways to install MECHANUS

Agreed on 28 December 2026.

**Outcome.** MECHANUS is a public project with three independent ways to start.

| Way | Who it is for | What they get |
|---|---|---|
| Docker | "I want it on my computer, now" | one command, one container |
| Homelab | "I want a machine that is always on" | OpenTofu creates the LXC on Proxmox, Ansible sets it up. With an Ubuntu already there, only Ansible |
| Skill only | "I want just the method" | the skill and the agents inside Claude Code or OpenCode |

**Why now.** It was built around one machine, and in December 2026 a new installation did not even work.

**Success.** A stranger follows the README and in a few minutes has a first issue worked, from any of the three ways.

**Models.** A key given in the command means no questions. Otherwise the installer asks, and the free OpenCode models are one of the choices. With Claude Code the models are Claude's.

**Constraint.** Files anyone can read. The installation steps are written once, in Ansible: Docker reuses them.

**Language.** English, with an Italian README.

**Existing machine.** The Ansible role updates it and keeps keys, password, projects and history. Take a Proxmox snapshot first.

**Out of scope.** Kubernetes (one instance, a database in a file, tests in Docker: no gain today, and the image leaves the door open), other clouds, systems other than Ubuntu, a graphical installer.

**Order.** #32 English → #33 agents → #34 Ansible → #35 models → #36 Docker → #37 OpenTofu → #38 README.
