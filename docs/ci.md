# Tests in the CI

## Waiting for CI without a model (`bin/loop.sh`)

`bin/loop.sh` works the issues first, then waits for every PR's CI with `gh pr checks --watch` (no model, zero tokens), hands MONOLITH only the tail of a failing log, and stops after `MAX_CI_ROUNDS` (default 2) fix rounds. Green PRs are listed, never auto-merged.

## CI gate on GitHub (`templates/github/gate.yml`)

One workflow for every project: L0 first, then the full suite split into parallel shards.
**Public repos** run on GitHub-hosted `ubuntu-latest` (free, 4 CPU / 16 GB). **Private repos** run on a self-hosted, ephemeral runner in its own LXC (no GitHub minutes, RAM of your choice), chosen automatically by `github.event.repository.private`. Never attach a self-hosted runner to a public repo.

Runner LXC (separate from the MECHANUS one): `bin/new-runner-lxc.sh`, then a fine-grained PAT ("Administration: read and write" on those repos) in `/etc/gh-runner.env`, then one `systemctl enable --now gh-runner@<owner>--<repo>--<n>` per parallel shard. Each instance takes one job, wipes its workspace and registers again.

## The CI of MECHANUS itself (`.github/workflows/ci.yml`)

Before you push: `bash tests/quick.sh` (a few seconds, needs [uv](https://docs.astral.sh/uv/)).

| Job | What it does | When |
|---|---|---|
| `quick` | scripts, installer, links between documents, agent headers | always |
| `docker` | builds the image, starts it, uses git in it, starts it again with a key | the image, the role or the installer changed |
| `machine` | sets up a real Ubuntu 24.04 twice, then changes the port | the role or the installer changed |
| `tofu` | the OpenTofu files are valid | `tofu/` changed |
| `macos` | the installer on a Mac | the installer, the agents or the skill changed |
| `ci` | green if all the needed ones are, except `macos` that can wait long for a free Mac: the only one to require | always |

It should go red only for a defect: versions are fixed, downloads are tried again, tests are not.
To move to newer tools, change the date in `UV_EXCLUDE_NEWER` and the versions next to the commands,
in a PR of its own.
