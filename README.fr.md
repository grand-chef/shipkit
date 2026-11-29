# ShipKit

[![Tests](https://github.com/grand-chef/shipkit/actions/workflows/tests.yml/badge.svg)](https://github.com/grand-chef/shipkit/actions/workflows/tests.yml)

Alternative open-source à Claude Ship pour OpenCode. Revue assistée par IA, **décision d'approbation déterministe prise par le code**.

**Principe de sécurité :** le modèle émet des signaux, le code prend la décision. La revue, la correction et l'approbation sont trois rôles séparés. Aucun agent ne s'auto-approuve ; un `/ship` local n'approuve ni ne merge.

[Démarrage rapide](QUICKSTART.md) · [English](README.md) · [Exemple en direct](https://github.com/grand-chef/shipkit-demo) · [Releases](https://github.com/grand-chef/shipkit/releases)

## Pourquoi ShipKit

| Composant | Rôle | Droits |
| --- | --- | --- |
| Review | Trouve des problèmes, publie des findings | Lecture seule, jamais `gh pr review` |
| Approvals | Applique la policy et publie un check | Décision déterministe, n'approuve jamais à la place d'un humain |
| `/ship` | Commit, push, ouverture de PR, puis watch | Aucun approve, aucun merge |
| `/steward` | Reprend la watch sans relancer la revue | Idem |

```text
Diff de la PR ──> ShipKit Review (modèle en lecture seule) ──> signaux (JSON)
                                                              │
policy sur la branche par défaut ──> evaluate.js ────────────> verdict · sièges · canApprove
                                                              │
                              check "ShipKit Approvals" ──> un HUMAIN merge
```

La policy démarre en `observe` : elle affiche sa décision sans bloquer. Le passage en `enforce` est explicite. Le verdict le plus strict gagne, et les sièges sont comptés par le moteur, jamais par le modèle. Il n'y a **aucun auto-merge**.

## Installation

Une ligne, épinglée sur la release `v1.1.0` :

```bash
curl -fsSL https://raw.githubusercontent.com/grand-chef/shipkit/v1.1.0/install.sh | bash
```

Le script télécharge l'archive de la release et son `.sha256`, vérifie l'empreinte avant toute écriture, puis installe dans ton HOME. Pour installer une version précise depuis un dépôt donné :

```bash
SHIPKIT_REPO=grand-chef/shipkit bash install.sh --version 1.1.0
```

Il installe :

- les commandes dans `~/.config/opencode/commands/` : `ship.md`, `steward.md`, `init-shipkit.md` (voir `commands/ship.md`) ;
- les templates, le prompt et le moteur dans `~/.local/share/shipkit/`.

Sans `--force`, aucun fichier existant n'est écrasé. La vérification d'empreinte est obligatoire avant toute écriture. Désinstallation : `bash ~/.local/share/shipkit/uninstall.sh`.

## Démarrage rapide

Voir [QUICKSTART.md](QUICKSTART.md) : installer → `/init-shipkit` → ouvrir une PR de test → lire les deux checks. Un [dépôt d'exemple](https://github.com/grand-chef/shipkit-demo) a les workflows actifs.

## Prérequis

- OpenCode v2 — script officiel : `curl -fsSL https://opencode.ai/v2/install | bash` (attention : `https://opencode.ai` sert le site, pas le script).
- Node.js ≥ 18 et `npm` pour le moteur de décision.
- GitHub CLI `gh` ≥ 2.63 authentifié, et git ≥ 2.38.
- Une policy `templates/shipkit.yml` sur la branche par défaut du dépôt cible.

## Mode de revue : gratuit ou payant

Le choix appartient au mainteneur de chaque dépôt :

- **Gratuit (défaut)** : aucun secret requis. Le lanceur essaie les modèles gratuits vérifiés (`opencode/big-pickle`, puis `opencode/hy4-flash-free`). Le quota étant partagé, une limite atteinte publie un check **neutre** « revue indisponible » : la PR n'est pas bloquée et le moteur reste en attente.
- **Payant (optionnel)** : variable `SHIPKIT_REVIEW_MODE = paid`, variable `SHIPKIT_REVIEW_MODEL` (ex. `opencode/gpt-6.1-sol`) et secret `OPENCODE_API_KEY` (clé de compte de service Console recommandée en CI). Un quota atteint publie le même check neutre.

Dans les deux cas, aucun `SUCCESS` n'est émis sur erreur, et `ShipKit Approvals` ne traite jamais un check neutre comme une approbation.

## Limites connues

- L'approbation automatique ne remplace pas un reviewer humain. Sur les PR de fork, le `GITHUB_TOKEN` reste en lecture seule, et une approbation de bot ne compte pas comme siège humain.
- Aucun auto-merge : la décision finale de merger reste humaine.
- Pendant la watch, du code de la branche de base peut s'exécuter avec tes identifiants : dépôts de confiance uniquement.
- ShipKit reproduit la séparation des responsabilités de Claude Ship, pas son interface.

## Release et développement

```bash
bash scripts/release.sh --out dist
shasum -a 256 dist/shipkit-1.1.0.tar.gz
bash tests/release.test.sh

npm ci && npm test
bash tests/install.test.sh
bash tests/run-model.test.sh
bash tests/release.test.sh
bash tests/publish.test.sh
```

La procédure de publication est dans `docs/PUBLISH.md`.

## Contribuer

Les contributions sont bienvenues : lis [CONTRIBUTING.md](CONTRIBUTING.md) (tests d'abord, une tâche = un fichier, aucune décision d'approbation hors du moteur). Vulnérabilités : [SECURITY.md](SECURITY.md), jamais une issue publique. Templates dans `.github/`.
