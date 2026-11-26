# ShipKit

Alternative open-source à Claude Ship, pour OpenCode et GitHub.

**Principe de sécurité** : le modèle produit des signaux, le code prend la décision. La revue, la correction et l'approbation sont trois rôles séparés. Aucun agent ne s'auto-approuve, aucun `/ship` local n'approuve ni ne merge.

## Installation

Une ligne, épinglée sur la release `v1.0.0` :

```bash
curl -fsSL https://raw.githubusercontent.com/grand-chef/shipkit/v1.0.0/install.sh | bash
```

Le script télécharge l'archive de la release et son fichier `.sha256`, vérifie l'empreinte avant toute écriture, puis installe dans ton HOME. Pour installer une version précise depuis un dépôt donné :

```bash
SHIPKIT_REPO=grand-chef/shipkit bash install.sh --version 1.0.0
```

Le script installe :

- les commandes dans `~/.config/opencode/commands/` : `ship.md`, `steward.md`, `init-shipkit.md` (voir `commands/ship.md`) ;
- les templates, prompts et le moteur dans `~/.local/share/shipkit/`.

Sans `--force`, aucun fichier existant n'est écrasé. Vérification d'empreinte obligatoire avant toute écriture. Désinstallation : `bash ~/.local/share/shipkit/uninstall.sh` (le script est installé avec le reste des données).

## Prérequis

- OpenCode v2 — script officiel : `curl -fsSL https://opencode.ai/v2/install | bash` (attention : `https://opencode.ai` sert le site, pas le script).
- Node.js ≥ 18 et `npm` pour le moteur de décision.
- GitHub CLI `gh` ≥ 2.63, authentifié, et git ≥ 2.38.
- Une policy `templates/shipkit.yml` sur la branche par défaut du dépôt.

## Ce que fait ShipKit

| Composant | Rôle | Droits |
| --- | --- | --- |
| Review | Trouve des problèmes, publie des findings | Lecture seule, aucun `gh pr review` |
| Approvals | Applique la policy et publie un check GitHub | Décision déterministe, pas d'approbation automatique d'un humain |
| `/ship` | Commit, push, ouverture de PR, puis watch | Aucun approve, aucun merge |
| `/steward` | Reprend la watch sans relancer la revue | Idem |

La policy démarre en mode `observe` : elle affiche ce qu'elle déciderait sans bloquer. Le passage en `enforce` est explicite. Le verdict retenu est le plus strict parmi les règles qui correspondent aux fichiers modifiés ; les sièges sont comptés par le moteur, pas par le modèle.

## Limites connues

- L'approbation automatique ne remplace pas un reviewer humain. Sur les PR de fork, le `GITHUB_TOKEN` reste en lecture seule, et une approbation de bot ne compte pas comme un siège humain. Configure la branch protection en conséquence.
- Aucun auto-merge : la décision finale de merger reste humaine.
- Pendant la watch, du code venant de la branche de base peut s'exécuter localement avec tes identifiants. Utilise la watch uniquement sur des dépôts dont tu fais confiance aux mergeurs.
- Ce dépôt ne reproduit pas l'interface de Claude Ship, seulement son modèle de séparation des responsabilités.

## Release

Les artefacts sont construits localement, sans tag ni push :

```bash
bash scripts/release.sh --out dist
shasum -a 256 dist/shipkit-1.0.0.tar.gz
bash tests/release.test.sh
```

`release.sh` produit `dist/shipkit-1.0.0.tar.gz` et son `.sha256` avec une liste de fichiers figée et un build reproductible. Le fichier `.sha256` doit être publié avec l'archive : l'installateur le télécharge et refuse toute installation si l'empreinte ne correspond pas. La procédure de publication (tag `v1.0.0`, upload des deux artefacts) reste à faire par un mainteneur.

## Développement

```bash
npm ci && npm test
bash tests/install.test.sh
bash tests/run-model.test.sh
bash tests/release.test.sh
```
