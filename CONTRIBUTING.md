# Contribuer à ShipKit

Merci. ShipKit est un projet de sécurité : une contribution qui détourne une décision d'approbation est refusée, même si elle « marche ».

## Mise en place

```bash
npm ci
npm test
bash tests/install.test.sh
bash tests/run-model.test.sh
bash tests/release.test.sh
bash tests/publish.test.sh
```

Node.js ≥ 18, npm, bash et git sont nécessaires. Les artefacts de release se construisent avec `bash scripts/release.sh --out dist`.

## Avant d'ouvrir une PR

- Écrire le test avant le code, le lancer en échec, puis implémenter ; ne cocher une case de `docs/PLAN.md` que lorsque le test passe réellement.
- Ne jamais modifier un test pour le faire passer sans corriger le code.
- Une tâche = un fichier ; si une idée touche plusieurs fichiers, la découper ou la décrire dans le plan pour validation.
- Ne pas ajouter de secret, de jeton ni de chemin local absolu dans les fichiers suivis.
- Ne pas faire confiance à une sortie de modèle : c'est le code qui décide. Aucun chemin ne doit permettre à un signal de devenir une approbation sans passer par `src/evaluate.js`.
- Ne pas ajouter d'auto-merge ni donner `pull-requests: write` au workflow de review.

## Règles de sécurité

- Le modèle émet des signaux ; `src/evaluate.js` calcule verdict, sièges et `canApprove`.
- La policy est lue sur la branche par défaut, jamais dans la PR évaluée.
- `observe` est le défaut ; `enforce` est opt-in et doit être documenté.
- Le quota d'un modèle gratuit produit un check `neutral`, jamais une approbation ni un `SUCCESS` trompeur.

## Processus

1. Ouvrir une issue pour les changements de sécurité ou de policy.
2. Proposer une PR avec le test correspondant et une entrée de `CHANGELOG.md`.
3. La CI `Tests` doit être verte ; une approbation humaine est requise par la branch protection.
4. Les changements de release (version, artefacts, tag) sont décidés par les mainteneurs.

Les vulnérabilités ne doivent pas être ouvertes publiquement : voir `SECURITY.md`.
