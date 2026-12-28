# Tests in the CI

## Waiting for CI without a model (`bin/loop.sh`)

`bin/loop.sh` works the issues first, then waits for every PR's CI with `gh pr checks --watch` (no model, zero tokens), hands MONOLITH only the tail of a failing log, and stops after `MAX_CI_ROUNDS` (default 2) fix rounds. Green PRs are listed, never auto-merged.

## CI gate on GitHub (`templates/github/gate.yml`)

One workflow for every project: L0 first, then the full suite split into parallel shards.
**Public repos** run on GitHub-hosted `ubuntu-latest` (free, 4 CPU / 16 GB). **Private repos** run on a self-hosted, ephemeral runner in its own LXC (no GitHub minutes, RAM of your choice), chosen automatically by `github.event.repository.private`. Never attach a self-hosted runner to a public repo.

Runner LXC (separate from the MECHANUS one): `bin/new-runner-lxc.sh`, then a fine-grained PAT ("Administration: read and write" on those repos) in `/etc/gh-runner.env`, then one `systemctl enable --now gh-runner@<owner>--<repo>--<n>` per parallel shard. Each instance takes one job, wipes its workspace and registers again.
