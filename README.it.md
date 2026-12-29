# MECHANUS

Una piccola squadra di agenti AI che lavora sul tuo codice **un'issue alla volta**: uno pianifica, uno
economico costruisce, un altro prova a dimostrare che il lavoro è sbagliato. Tu decidi e unisci.

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![OpenCode 2](https://img.shields.io/badge/OpenCode-2-blue.svg)](https://opencode.ai)
[English](README.md)

Nelle nostre prove un'issue costa pochi centesimi con DeepSeek. Circa un'issue approvata su quattro
aveva ancora un difetto, trovato solo da un revisore più forte: leggi
[Prima di fidarti](#prima-di-fidarti).

## Per iniziare, scegli

| Vuoi | Ti serve | Vai a |
|---|---|---|
| provarlo sul tuo computer, adesso | Docker | [Docker](#docker) |
| una macchina a casa sempre accesa | Proxmox, o una Ubuntu 24.04 qualsiasi | [Homelab](#homelab) |
| solo il metodo, nello strumento che già usi | Claude Code o OpenCode | [Solo il metodo](#solo-il-metodo) |

La chiave di un modello è facoltativa: senza, gli agenti di OpenCode usano un modello gratuito,
che basta per qualche issue prima del suo [limite d'uso](docs/models.md#free-models).

### Docker

```bash
git clone https://github.com/dexRand/mechanus.git && cd mechanus
WORKSPACE=~/mio-progetto DEEPSEEK_API_KEY=sk-... docker compose up
```

La prima volta costruisce per qualche minuto, poi scrive indirizzo, utente e password.
Accedi a GitHub una volta sola, da un altro terminale nella stessa cartella:

```bash
docker compose exec mechanus gh auth login
docker compose exec mechanus gh auth setup-git
```

Apri la pagina, scegli l'agente **MONOLITH-00** e scrivi: *lavora la issue #1*.
Di più: [docs/docker.md](docs/docker.md) (in inglese).

### Homelab

Hai già una Ubuntu 24.04 (container, macchina virtuale o server). Lì sopra, come root:

```bash
apt-get update && apt-get install -y git
git clone https://github.com/dexRand/mechanus.git /workspace/mechanus
DEEPSEEK_API_KEY=sk-... bash /workspace/mechanus/bin/new-lxc.sh
```

Hai Proxmox e ancora nessuna macchina: OpenTofu la crea e Ansible la configura, tutti e due dal tuo
computer. Segui [docs/homelab.md](docs/homelab.md) (in inglese).

### Solo il metodo

```bash
git clone https://github.com/dexRand/mechanus.git && cd mechanus
./install.sh claude       # oppure: ./install.sh opencode
```

Poi, nel tuo progetto:

- **Claude Code**: scrivi *lavora la issue #1 con mechanus*. Usa i modelli di Claude.
- **OpenCode**: scegli l'agente **MONOLITH-00** e scrivi *lavora la issue #1*.

Rilancialo per aggiornare; `./install.sh remove claude` (o `opencode`) toglie tutto.

## Come funziona

| Agente | Cosa fa | OpenCode | Claude Code |
|---|---|---|---|
| **MONOLITH-00** | parla con te, scrive issue e istruzioni, decide, unisce, riporta | `deepseek/deepseek-flash#high` | la sessione stessa |
| **ASU-001** | costruisce un'issue nella sua cartella separata, la prova, non pubblica niente | `deepseek/deepseek-flash#low` | `builder` (Sonnet) |
| **ARBITER** | riparte da zero e prova a **smontare** il lavoro; non può modificare file | `deepseek/deepseek-flash#low` | `arbiter` (Opus) |
| **RECON** | guarda gli screenshot e li descrive; non può modificare file | `deepseek/deepseek-flash` | non serve |

```mermaid
flowchart LR
    U[tu] -->|issue| M[MONOLITH-00]
    M -->|istruzioni| A[ASU-001]
    A -->|modifica| R[ARBITER]
    R -->|respinta · max 2| A
    R -->|approvata| M
    M -->|PR| G[(test nella CI)]
    G -->|rossi · max 2| M
    G -->|verdi| P[PR pronta per te]
```

1. **Domande**, solo se la richiesta è vaga.
2. **Issue**: cosa, perché, quando è finita. Le decisioni di prodotto sono tue, mai del builder.
3. **Costruzione** in una cartella e un ramo separati, un'issue per volta sugli stessi file.
4. **Controllo**: l'arbitro vede l'issue e il codice, non le spiegazioni di chi l'ha scritto, e
   respinge solo con una prova.
5. **Massimo due rifiuti**, poi la questione torna a te.
6. **Unione** una PR alla volta. I test lunghi girano una volta sola nella CI e li aspetta uno
   script, senza spendere: [docs/ci.md](docs/ci.md).

Ogni progetto dice nel suo `AGENTS.md` quali comandi sono veloci (L0), quali provano ciò che si
tocca (L1) e qual è la suite completa (L2): gli agenti non lanciano mai la L2.

## Modelli

In OpenCode ogni agente è un file in `~/.config/opencode/agents`, con dentro il suo modello.
`./install.sh model` lo cambia per tutti e quattro: DeepSeek, uno gratuito o uno qualsiasi.
Dettagli e costi: [docs/models.md](docs/models.md).

## Prima di fidarti

Quello che abbiamo misurato a dicembre 2026, su issue vere di un solo progetto, con DeepSeek Flash:

- Un'issue costa circa 4 centesimi e richiede da 5 a 10 minuti. Le issue erano scritte con cura, con
  scenari *Given / When / Then*: con richieste vaghe va peggio.
- L'arbitro ha approvato quasi tutto. Ricontrollate da un modello più forte, **circa una su quattro
  aveva un difetto vero**. Se una modifica tocca dati, chiavi, soldi o installazioni, fai guardare
  la PR a un modello forte di un'altra famiglia, o a una persona, prima di unire.
- Modelli gratuiti: 2 issue finite su 5, buone come con DeepSeek, poi il limite d'uso.
- Non provata: la parte Proxmox su un Proxmox vero.
- Mac: lì l'installazione ha passato solo una parte dei test. Se ne hai uno,
  [una mano è benvenuta](https://github.com/dexRand/mechanus/issues/55).

## Cosa c'è nel repo

| Cartella | Cosa |
|---|---|
| `install.sh` | installa la skill e gli agenti in Claude Code o in OpenCode |
| `skills/mechanus/` | il metodo: procedura e modelli delle istruzioni |
| `agents/`, `claude/agents/` | gli agenti, per OpenCode e per Claude Code |
| `ansible/` | configura una macchina; Docker usa gli stessi passi |
| `tofu/` | crea la macchina su Proxmox |
| `tests/` | quello che lancia la [CI](docs/ci.md); `bash tests/quick.sh` prima di un push |
| `docker/`, `docker-compose.yml` | il container |
| `bin/` | `loop.sh` (una lista di issue, poi la CI), `issue.sh`, `screenshot.sh`, `new-lxc.sh` |
| `AGENTS.md`, `templates/` | indice dei tuoi progetti, modello per la CI |

## Licenza

[GNU AGPL-3.0](./LICENSE) — Copyright (C) 2026 dexRand.
