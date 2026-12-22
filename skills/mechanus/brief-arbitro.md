# Modello di brief per l'arbitro

Dagli l'issue e il codice, **non** il resoconto del builder.

Stance, controlli e formato del verdetto sono nel prompt dell'agente: qui va solo ciò che cambia. Con un agente generico incolla prima le regole di `claude/agents/arbiter.md` (nel repo mechanus, da cui viene questa skill). Se non trovi il file, fermati: senza quelle regole il brief non parte.

```
Worktree: <percorso>, branch <branch>. Diff: `git -C <worktree> diff main...HEAD`. Rules: <worktree>/CLAUDE.md.
L1 and your probes, ONLY like this: <comando con lucchetto>. L2, never run: <comando>.

## The issue (#<n>), verbatim
<testo, scenari compresi>
<decisioni date al builder, se ce ne sono>

## Dig here
<2-4 punti sospetti di questa modifica: avvio, dati mancanti, soglie che si incrociano, permessi, cicli su tutti i dati>
```

Secondo giro, all'arbitro stesso:

```
Re-review #<n>, round 2: commit <sha> addresses your rejection. Decided fixes (don't relitigate): <elenco>.
Verify only: the criticals are really fixed, the fixes didn't add new risks (<quali sospetti>), new tests not tautological, L1. Same evidence rule, same output format.
```
