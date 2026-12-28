# Homelab

Two tools, one job each: **OpenTofu** creates the machine on Proxmox, **Ansible** sets it up.
With an Ubuntu 24.04 already there, skip to [Set it up](#set-it-up).

## Create the machine on Proxmox

> Not tried on a real Proxmox yet: the files are valid and the plan is right, that is all we know.
> If you try it, tell us in an issue.

You need [OpenTofu](https://opentofu.org/docs/intro/install/) (Terraform works too) on your computer.

1. On Proxmox, as root, create a user and a token for it. Copy the token: it is shown once.

   ```bash
   pveum role add Tofu -privs "VM.Allocate VM.Audit VM.PowerMgmt VM.Config.CPU VM.Config.Memory VM.Config.Disk VM.Config.Network VM.Config.Options Datastore.Audit Datastore.AllocateSpace Datastore.AllocateTemplate SDN.Audit SDN.Use Sys.Audit Sys.Modify"
   pveum user add tofu@pve
   pveum aclmod / -user tofu@pve -role Tofu
   pveum user token add tofu@pve mechanus --privsep=0
   ```

   If something is refused, the module's page has its
   [full list](https://github.com/bpg/terraform-provider-proxmox/blob/main/docs/index.md).

2. On your computer:

   ```bash
   cd tofu
   cp example.tfvars terraform.tfvars      # then edit it: address of Proxmox, node, network
   export PROXMOX_VE_API_TOKEN='tofu@pve!mechanus=the-token'
   tofu init
   tofu apply                              # shows what it creates and asks
   ```

   It prints the address and the Ansible command for the next step. `tofu destroy` deletes the
   machine **with everything in it**. If you change the SSH key later, add the new one on the machine by
   hand: OpenTofu does not rebuild it for that.

The container is unprivileged, with nesting: it is all a token is allowed to create. If Docker does
not start inside it, a privileged one made by hand works: see [Problems already met](#problems-already-met).

## Set it up

From your computer, in the `mechanus` folder (you need `ansible-core` and an SSH key on the machine):

```bash
DEEPSEEK_API_KEY=sk-... ansible-playbook -i 192.168.1.50, -u root ansible/playbook.yml
```

Or on the machine itself: `DEEPSEEK_API_KEY=sk-... bash bin/new-lxc.sh`.

At the end it prints the address; the password is on the machine, in `/etc/mechanus/web.env`. Then,
on the machine: `gh auth login && gh auth setup-git`.

You can run it again at any time: it changes only what is different.

| Add | To |
|---|---|
| `--check --diff` | see what would change, without doing it |
| `--tags config` | run one step: base, docker, apparmor, dns, opencode, config, agents, password, service |
| `-e mechanus_port=8080` | change a value; all of them are in `ansible/roles/mechanus/defaults/main.yml` |
| `-e mechanus_opencode_upgrade=true` | move OpenCode to the version MECHANUS was tried with |

## Update

```bash
git -C /workspace/mechanus pull
bash /workspace/mechanus/bin/new-lxc.sh
```

OpenCode is upgraded only if you ask: from 2.5 to 2.6 its database cannot go back, so the data is
copied first, next to the original.

## A machine set up before December 2026

Take a snapshot on Proxmox, then update as above. Key, password, port, projects and history stay.
The four agents move from `opencode.json` to one file each, with the default models: if you had
changed them, the old file is kept next to the new one, with the date in its name.

## Behind Traefik, without a login

The service is published at **https://ai.yourdomain.com** through Traefik, which
terminates TLS and **injects OpenCode's basic auth on every request**, so the web
UI works with **no login and no pairing** (permanently — OpenCode V2 has no
"unsecured" mode, so the proxy supplies the credentials). Access stays restricted
to the LAN via an `ipAllowList`. Example Traefik dynamic config:

```yaml
http:
  middlewares:
    lan-only:
      ipAllowList:
        sourceRange:
          - "192.168.0.0/16"
          - "100.64.0.0/10"
    opencode-auth:
      headers:
        customRequestHeaders:
          Authorization: "Basic <base64(opencode:<password>)>"
  routers:
    ai:
      rule: Host(`ai.yourdomain.com`)
      entryPoints: [websecure]
      service: opencode
      middlewares: [lan-only@file, opencode-auth@file]
  services:
    opencode:
      loadBalancer:
        servers:
          - url: "http://<LAN_IP>:4096"
```

`<base64(opencode:<password>)>` = `printf 'opencode:%s' "$PW" | base64`.
Anyone on the LAN can use the web UI without logging in; to require SSO again,
add an `oauth@file` middleware to the router.

## Problems already met

- **Old CPU (no AVX2)**: bun-compiled binaries built for AVX2 crash with `SIGILL`.
  Prefer Go/Rust/C or Python tools, or Docker images, when adding software.
- **Docker + AppArmor in LXC**: `lxc.apparmor.profile: unconfined` alone is NOT
  enough — Docker still fails to load its `docker-default` profile. The working fix
  is `mv /usr/sbin/apparmor_parser /usr/sbin/apparmor_parser.disabled` (a future
  `apt upgrade` may restore it).
- **NetBird rewrites `/etc/resolv.conf`** to its own IP (`100.67.x.x`), which breaks
  DNS (and thus `netbird up` itself). Fix: pin `resolv.conf` (`chattr +i`) or set a
  DNS nameserver in the NetBird dashboard.
- **NetBird setup keys are one-time** — a `netbird down` followed by `up` can get
  stuck in "login backoff" until DNS is fixed AND a fresh setup key is used.
- **Docker in a privileged container**: create it by hand with nesting, then on the Proxmox host
  `echo 'lxc.apparmor.profile: unconfined' >> /etc/pve/lxc/<ID>.conf && pct reboot <ID>`.
