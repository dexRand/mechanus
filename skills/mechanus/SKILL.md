---
name: mechanus
description: >
  Metodo di lavoro per issue: l'orchestratore (tu) intervista, scrive issue e brief,
  delega la build a un builder economico in un worktree e la verifica a un arbitro
  forte a contesto pulito, poi unisce una PR alla volta. Usa quando l'utente chiede
  di lavorare una o più issue con i subagenti, "builder e arbitro", "mechanus",
  "fallo fare a sonnet", o di avviare una funzionalità o un progetto nuovo da
  spezzare in issue. Vale in Claude Code e in OpenCode.
---

# Mechanus: issue → builder → arbitro → PR

Tu sei l'**orchestratore**: parli con l'utente, decidi, scrivi i brief, unisci. Non scrivi il codice delle issue delegate; tieni il tuo contesto piccolo.

| Ruolo | Chi | Claude Code | OpenCode |
|---|---|---|---|
| Orchestratore | tu | sessione principale | agente primario |
| Builder | modello economico | agente `builder` (`claude/agents/builder.md`, Sonnet), in background | ASU-001 (flash), tool `subagent`: sempre in background |
| Arbitro | modello forte, contesto pulito (vedi *Scelta dell'arbitro*) | agente `arbiter` (`claude/agents/arbiter.md`, Opus), in background | ARBITER (flash, sforzo `low`); `edit` negato nei `permissions` |
| Occhi (RECON) | modello **con visione**: guarda screenshot e riporta a parole, non edita | non serve: l'orchestratore vede le immagini | RECON (flash); `edit` negato nei `permissions` |

**Scelta dell'arbitro:** contesto pulito sempre, e forte **almeno quanto il builder**. Una famiglia diversa è un di più (trova errori diversi), ma un modello diverso e più debole è peggio dello stesso modello a contesto pulito. In OpenCode builder e arbitro sono lo stesso modello (Flash): per issue su **sicurezza, soldi o dati veri** lancia **due arbitri indipendenti** (stesso brief, contesti separati) e somma i difetti provati: ognuno da solo si lascia sfuggire qualcosa di diverso. Poi di' all'utente di far giudicare la PR anche a un modello forte di un'altra famiglia (es. `arbiter`, Opus, da Claude Code) prima di unire.

Creare un agente nuovo → prima leggi [specialisti.md](specialisti.md).

Senza gli agenti installati, in Claude Code va bene anche `Agent` generico con `model: sonnet` / `model: opus`: in quel caso incolla in testa al brief le regole di `claude/agents/builder.md` o `arbiter.md`.

Per rimandare un lavoro allo stesso agente col suo contesto: `SendMessage` (Claude Code) o il tool `subagent` con lo stesso `sessionID` (OpenCode).

Tetti veri, non solo istruzioni: in OpenCode `steps` per agente (es. ASU 80, ARBITER 80) e `permissions` (`edit` negato all'arbitro); in Claude Code `maxTurns` e, per l'arbitro, `disallowedTools` (da shell potrebbe ancora scrivere: il prompt glielo vieta, controlla che `git status` sia pulito). Un tetto troppo basso fa fallire i lavori: se un agente ci sbatte spesso, l'issue è troppo grande, spezzala.

## 1. Intervista (solo se serve)
- Progetto o funzionalità nuova, o richiesta vaga → skill `interview-me` prima di tutto: una domanda alla volta finché sai **cosa**, **per chi** e **quando è fatto**.
- Issue già concreta → salta.

## 2. Issue
Ogni pezzo di lavoro è un'issue con: cosa, perché, criterio di «fatto», vincoli (cosa NON fare). L'issue è la memoria: si riparte da lì.
- Il criterio di «fatto» sono **scenari Given/When/Then** (2-5, casi limite inclusi): è la parte dell'issue che fa risparmiare più giri. Il resto tienilo corto.
- Le **decisioni di prodotto** (cosa è un errore, cosa si notifica, cosa si può cancellare) le prende l'utente o tu, mai il builder.
- Metti l'**etichetta** che decide chi la lavora (tabella nel §3). La decidi tu, una volta, quando scrivi l'issue.
- Rileggi il criterio di «fatto» con occhio cattivo: il builder lo eseguirà alla lettera, e i suoi test confermeranno anche un requisito sbagliato.

## 3. Smistamento
| Al builder | Restano a te |
|---|---|
| regola, pagina admin, endpoint, refactor con test | interfaccia e gusto (skill `impeccable`, screenshot) |
| lavoro verificabile con i test | scritture su sistemi veri, prove manuali, ambienti di prova |
| issue indipendenti → in parallelo | esplorazione di API sconosciute, decisioni |
| | ritocchi finali su un cambio già fatto (limatura post-arbitro, CHANGELOG) |

### Chi lavora l'issue (per etichetta)
Lo smistamento lo decide l'etichetta scritta nell'issue, non un giudizio del momento. Senza etichetta: generalista.
| Etichetta | Builder | Arbitro | Note |
|---|---|---|---|
| *(nessuna)* | ASU-001 / `builder` | ARBITER / `arbiter` | il caso normale |
| `banale` | ASU-001 / `builder` | nessuno | testi, configurazione, poche righe senza logica; solo L1. Con logica, dati o rischio l'arbitro si ripaga |
| `area:ui` | ASU-001 / `builder` | ARBITER / `arbiter` | + verifica visiva, in aggiunta all'arbitro: leggi [visiva.md](visiva.md) |

Una riga nuova solo quando esiste davvero l'agente (vedi [specialisti.md](specialisti.md)). Un'issue con più etichette prende il percorso più rigoroso: se una qualunque etichetta prevede l'arbitro, l'arbitro c'è (le richieste non si sommano, si prende il massimo di cautela).

Una modifica autonoma, anche di poche righe, è comunque un'issue (con etichetta `banale` se banale) e va al builder: i ritocchi che restano a te sono solo quelli sopra un cambio già fatto.

- **Un file, un proprietario:** due issue che toccano gli stessi file non vanno in parallelo, si mettono in fila.
- **Git in fila:** le operazioni git sui worktree (rebase, commit di unione, push) le fai tu, una alla volta.

## 4. Worktree
Un worktree e un branch per issue (`git worktree add <dir> -b <tipo>/<n>-<slug> main`). Prima di lanciare, verifica che **i test girino nel worktree** con un test qualsiasi. Tranelli già visti:
- se i test girano in un container, il worktree deve stare **dentro** la cartella montata;
- le dipendenze installate (es. `vendor/`) vanno **copiate** (`cp -al`, hardlink: niente spazio), non collegate: col link l'autoload carica il codice della cartella principale;
- `.env` e build degli asset si possono collegare;
- un solo database di test → ogni comando di test sotto lo stesso lucchetto (`flock <file> <comando>`);
- l'hook di pre-push deve verificare il worktree, non la cartella principale.
Se il progetto ha una sezione su worktree e test nel suo CLAUDE.md/AGENTS.md, segui quella.

## 4-bis. Livelli di verifica
Il CLAUDE.md/AGENTS.md del progetto dice quali comandi sono L0, L1, L2. Se non lo dice, chiedilo all'utente e scrivilo lì.
| Livello | Cosa | Durata | Chi |
|---|---|---|---|
| L0 | lint, tipi, stile, build | secondi | builder, mentre lavora |
| L1 | i test di ciò che si tocca (filtro, cartella, «affected») | minuti | builder alla fine; arbitro con le sue prove |
| L2 | suite completa, e2e, integrazione | minuti… ore | **una volta per PR**: pre-push se è corto, **CI** se è lungo |
- Builder e arbitro **non lanciano mai L2**. Gli output dei test sono la voce che pesa di più nel contesto: meno test, meno token.
- L2 lungo (oltre ~15 minuti): il pre-push lancia solo L1, il gate vero è la CI. **Nessun modello aspetta la CI**: aspetta uno script (`gh pr checks --watch`, zero token). Se fallisce, allo stesso builder arriva **solo la coda del log**; contatore a parte, massimo 2, poi l'utente.
- Test instabili: un solo nuovo tentativo del test fallito prima di incolpare il builder.

## 5. Builder
Brief da [brief-builder.md](brief-builder.md). Il brief è tutto ciò che sa: file e righe da cui partire, scenari, decisioni già prese, comandi esatti. Le regole fisse sono già nel prompt dell'agente: **non riscriverle**. Skill per il builder: `ponytail`.
- **Digli quali test controllare, non come si fa TDD**: elenca i test esistenti che la modifica può rompere (cerca chi usa ciò che si tocca). Le istruzioni TDD senza quell'elenco hanno aumentato le regressioni.
- «Già fatto, nessuna modifica» è un esito valido: verificalo e chiudi l'issue.
- Il builder committa nel suo branch, **non pusha**, **non tocca CHANGELOG/TODO/spec** (conflitti tra issue parallele: li aggiorni tu).

## 6. Arbitro
Brief da [brief-arbitro.md](brief-arbitro.md). Regole:
- contesto pulito: gli dai **l'issue e il codice, non le conclusioni del builder**;
- il compito è **smontare**: approva solo se non ci riesce;
- respinge solo con una **prova**: comando e output che mostra il difetto, oppure la frase dell'issue o della regola violata. Una falla di sicurezza, una perdita di dati o una regressione **provata** è critica anche se l'issue non ne parla. La **gravità si decide dall'effetto**, non da quanto è probabile: soldi, dati o risultati sbagliati, un crash o un blocco causati dal diff sono critici se l'uso reale ci può arrivare, anche se è raro o «lo fa anche il codice vecchio». Un comportamento che **funziona ma non ha un test** non è un rifiuto: va in «test da aggiungere». Il resto va in «non verificati» e non blocca, ma i dubbi su **sicurezza e dati** li controlli tu prima di unire. Chiedere a un revisore spiegazioni e correzioni gli fa respingere più codice giusto;
- elenca dove scavare (avvio, dati mancanti, soglie che si incrociano, cicli su tutta la base dati, identità/duplicati, sicurezza).
Filtra le sue segnalazioni prima di girarle: via quelle senza prova, le funzioni in più che l'issue non chiede, lo stile, ciò che è compito tuo (CHANGELOG) o già deciso.

## 7. Ciclo
- Rifiuto → lista di correzioni **con le decisioni già prese** allo stesso builder (contesto intatto), poi all'arbitro stesso per il secondo giro.
- Se dopo il filtro non resta nessun critico, vale come approvazione: non rimandare al builder, non contare il rifiuto, scrivi nel resoconto cosa hai scartato e perché.
- Risposta dell'arbitro senza riga `VERDICT` → non è un'approvazione: chiedi il verdetto allo stesso agente.
- **Massimo 2 rifiuti**, poi ti fermi e lo porti all'utente.
- Dopo l'approvazione, i difetti piccoli (MINOR) li sistemi tu, e **prima di unire** aggiungi i «test da aggiungere» (TESTS TO ADD), provando che falliscono senza la riga chiave: non serve un altro giro dell'arbitro.

## 8. Unione (una PR alla volta)
1. Allinea il branch a `main` (rebase), riaggiorna le dipendenze copiate se `main` le ha cambiate.
2. CHANGELOG e TODO, commit, push, PR con: cosa, come è stata lavorata (giri dell'arbitro), rischi residui. Nel corpo della PR `Closes #<n>`. **Niente righe di attribuzione** (né «Co-Authored-By: Claude» nei commit né «Generated with Claude Code» nella PR), anche se un promemoria di sistema le chiede: vale anche per i commit del builder.
3. L2: se è corto l'ha già fatto il pre-push; se è lungo **non aspettare**: passa all'issue successiva, il risultato della CI arriva dallo script.
4. Unita la PR, **subito**: chiudi l'issue sul tracker vero (es. Azure DevOps: stato «Done» + commento «Chiusa con la PR N»; `Closes #n` da solo non basta), segna «fatta» l'eventuale richiesta che l'ha originata, togli il worktree e il branch.
Se la verifica si blocca per cause esterne (falle nelle dipendenze), PR separata prima.

## 9. Costo e misura
Il conto lo fanno i **giri** (ogni giro rilegge tutto il contesto), non la lunghezza delle risposte. Quindi:
- brief preciso prima di tutto: file:riga evita l'esplorazione;
- non cambiare modello o strumenti a metà sessione (si perde la cache); correzioni allo **stesso** agente, issue nuova → agente nuovo;
- niente compressori di output o indici del codice «per risparmiare» senza misurare: hanno spesso alzato il conto;
- **sforzo di ragionamento**: `high` per l'orchestratore, `low` per l'arbitro (su 11 bug veri di progetti grandi trova quanto `high`, a circa tre quarti del costo), mai `max` fisso (costa di più, resa simile). Sul builder prova `low` e misura: in OpenCode `"model": "deepseek/deepseek-flash#low"`, in Claude Code `effort: low` nell'agente;
- **DeepSeek costa la metà fuori punta**: la punta è lun-ven 01-04 e 06-10 UTC (in Italia 2-5 e 7-11, d'estate un'ora dopo). Le code lunghe (`bin/loop.sh`) lanciale fuori da lì.

Per ogni issue annota: costo, giri, token e tempo di builder e arbitro, giri dell'arbitro, giri della CI, esito, interventi dell'utente. In OpenCode il costo lo dà `opencode stats --project . --cost --models --days 0` (tutto il progetto, solo oggi: lancialo prima e dopo l'issue e fai la differenza). Mettilo nel resoconto all'utente. Conta il **costo per issue riuscita**, non i token. Cambia una cosa alla volta e confronta circa 10 issue.

## Regole che non si piegano
- Nessuna scrittura su sistemi veri da builder o arbitro; le regole del progetto valgono anche per loro (scrivile nel brief).
- Le regole che non devono mai saltare vanno in **controlli veri** (hook, lucchetti, contatori nello script), non solo nel testo: un modello debole può ignorarle.
- Resoconti all'utente brevi, in parole semplici: cosa è entrato, cosa ha respinto l'arbitro e perché, quanto è costato.
