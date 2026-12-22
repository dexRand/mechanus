# Creare un agente specializzato

Un agente nuovo (builder o arbitro) si crea **solo se cambia qualcosa che un prompt non può cambiare**: il **modello** (es. visione, più forte per i dati, più economico per i testi), gli **strumenti/permessi** (es. `bin/screenshot.sh`, `edit` negato) o i **tetti** (`steps`, lucchetti). RECON è il caso tipico: ha `edit` negato e un modello che deve avere la visione.
- Tutto il resto (convenzioni, checklist di un tipo di lavoro) va in una **skill** o nel brief, non in una "personalità": lo stesso modello con un'altra persona resta lo stesso modello, e N prompt da tenere allineati divergono.
- Il nome dice la funzione (`ASU-UI`, `ARBITER-SEC`), non un numero: l'orchestratore sceglie anche dal nome.
- Il prompt dello specialista parte da una **copia** di quello generico (`agents/ASU-001.md` o `agents/ARBITER.md`; in Claude Code `claude/agents/builder.md` o `arbiter.md`) e aggiunge la differenza: il brief non ripete più le regole comuni.
- La specializzazione rende di più in **revisione**: un arbitro con una checklist stretta (sicurezza, dati) trova ciò che uno generico salta.
- **Uno alla volta, misurato**: un nuovo specialista lavora circa 10 issue della sua etichetta; confronta con il generalista token, giri dell'arbitro ed esito (SKILL.md §9). Se non vince, si toglie. Se resta, aggiungi la sua riga nella tabella di SKILL.md §3.
