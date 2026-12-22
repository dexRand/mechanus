# Modello di brief per il builder

Compila le parti tra `<>`. Scrivilo nella lingua che il modello rende meglio (l'inglese costa meno token); le stringhe dell'interfaccia restano nella lingua del progetto.

Le regole fisse (dove si edita, niente push, niente L2, sprechi, resoconto) sono nel prompt dell'agente: qui va solo ciò che cambia. Con un agente generico incolla prima le regole di `claude/agents/builder.md` (nel repo mechanus, da cui viene questa skill). Se non trovi il file, fermati: senza quelle regole il brief non parte.

```
Worktree: <percorso assoluto>, branch <branch>. Commit: <lingua e formato>.
L0: <comando>. L1: <comando esatto, con lucchetto e cartella>. L2, never run: <comando suite completa>.
Real systems you must not touch: <quali>.

## Issue #<n> — <titolo>
<testo dell'issue>

## Done when
<scenari Given/When/Then, casi limite e "must NOT happen" inclusi>

## Decisions already taken (do not re-decide)
<classi/nomi, chiavi, limiti di validazione, rotte, cosa succede nei casi limite>

## Start here
<file:riga da cui partire, codice esistente da riusare, punti di chiamata da cambiare>

## Tests at risk
<test esistenti che la modifica può rompere: percorsi esatti>
```

Per un rifiuto, al builder stesso:

```
ARBITER rejected #<n> (round <k> of max 2). Fix in the same worktree/branch, new commit, same test rules.
<se main è cambiato: rebase + riaggiorna le dipendenze copiate>
1. CRITICAL — <problema, prova: comando e output>. Fix (decided): <soluzione>. Test: <caso>.
...
Report: commit, tests.
```
