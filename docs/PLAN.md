# Plan — ShipKit, alternative open-source à Claude Ship

Objectif : reproduire le **modèle de sécurité** de Claude Ship (review / correction / décision d'approbation séparés), pas son interface. Differentiateur : le LLM produit des **signaux**, le **code prend la décision**. Aucun agent ne s'auto-approuve.

Périmètre : dépôt autonome installable en une ligne, commandes OpenCode locales, deux workflows GitHub séparés, policy file déterministe. Nom provisoire remplaçable.

## Phase 1 — Socle et installation sûre
- [x] Écrire le test de l'installer avant le code (HOME temporaire, chemins, idempotence, refus de checksum) — fichier : `tests/install.test.sh` — test : `bash tests/install.test.sh` (échoue : `install.sh` absent)
- [x] Écrire le README (commande curl épinglée, prérequis, modèle de sécurité, limitations) — fichier : `README.md` — test : `install.test.sh::readme-commandes-et-chemins-valides`
- [x] Figer la version du dépôt — fichier : `VERSION` — test : `install.test.sh::version-semver`
- [x] Installer : tarball épinglé, SHA256 vérifié, `--force`, pas d'écrasement silencieux — fichier : `install.sh` — test : `bash tests/install.test.sh` (vert)
- [x] Désinstallateur idempotent qui ne touche que nos fichiers — fichier : `uninstall.sh` — test : `install.test.sh::uninstall-deux-fois-sans-erreur`

## Phase 2 — Moteur de décision déterministe (le cœur)
- [x] Écrire les tests du moteur avant le code (matching `paths`, verdict le plus strict, seats, override, observe/enforce, entrée hostile) — fichier : `tests/evaluate.test.js` — test : `npm test` (échoue : module absent)
- [x] Déclarer Node ≥ 18, dépendance unique `yaml`, script `test` — fichier : `package.json` — test : `npm ci && npm test`
- [x] Schéma JSON de la policy, refus des clés inconnues — fichier : `schema/policy.schema.json` — test : `evaluate.test.js::schema-refuse-cle-inconnue`
- [x] Moteur sans effet de bord : `paths` → règles applicables → verdict le plus strict → seats → override → mode — fichier : `src/evaluate.js` — test : `npm test` (vert)
- [x] Adaptateur de décision : policy + signaux externes → JSON de décision, zéro appel réseau — fichier : `src/decide.js` — test : `evaluate.test.js::decide-sans-reseau`

## Phase 3 — Offre CI : review et approbation séparées
- [x] Policy d'exemple, `observe` par défaut, seats humains, signal `review = pass` — fichier : `templates/shipkit.yml` — test : `evaluate.test.js::policy-exemple-validee`
- [x] Prompt de review multi-lenses avec sortie JSON strictement validée — fichier : `prompts/review.md` — test : `evaluate.test.js::prompt-review-sortie-json`
- [x] Workflow review : agent en lecture seule, findings en commentaires, **jamais** `gh pr review` — fichier : `templates/.github/workflows/shipkit-review.yml` — test : `evaluate.test.js::workflow-review-interdit-approve`
- [x] Workflow approbations : lit la policy de la branche par défaut, publie un check, n'approuve que si le moteur le dit — fichier : `templates/.github/workflows/shipkit-approvals.yml` — test : `evaluate.test.js::workflow-approvals-check-uniquement`

## Phase 4 — Commandes locales (jamais d'approbation)
- [x] `/ship` : commit, push, ouverture de PR puis watch — sans approve ni merge — fichier : `commands/ship.md` — test : `evaluate.test.js::ship-sans-approve-ni-merge`
- [x] `/steward` : reprise de la watch sans relancer la review — fichier : `commands/steward.md` — test : `evaluate.test.js::steward-sans-review`
- [x] `/init-shipkit` : copie des templates, pas de clé `model` écrite en dur — fichier : `commands/init-shipkit.md` — test : `evaluate.test.js::init-sans-cle-model`
- [x] Instructions de watch du dépôt (checks prioritaires, commandes autorisées) — fichier : `templates/.shipkit/steward.md` — test : `evaluate.test.js::steward-instructions-lisibles`

## Phase 5 — Robustesse du lanceur de modèles
- [x] Écrire le test du lanceur avant le code (modèle inexistant, quota, code de sortie trompeur) — fichier : `tests/run-model.test.sh` — test : `bash tests/run-model.test.sh` (échoue : lanceur absent)
- [x] Registre des modèles gratuits vérifiés, avec date de vérification — fichier : `src/models.js` — test : `run-model.test.sh::registre-modeles-actifs`
- [x] Lanceur : modèle courant puis repli, détection de quota dans la sortie, jamais de `SUCCESS` sur erreur — fichier : `src/run-model.sh` — test : `bash tests/run-model.test.sh` (vert)

## Phase 6 — Release 1.0.0 (artefacts locaux, sans tag ni push)
- [x] Écrire le test de release avant le code (contenu du tarball, version, SHA256, absence de `node_modules`/secrets, idempotence) — fichier : `tests/release.test.sh` — test : `bash tests/release.test.sh` (échoue : script absent)
- [x] Script de build déterministe : `dist/shipkit-1.0.0.tar.gz` + `.sha256`, liste de fichiers figée — fichier : `scripts/release.sh` — test : `release.test.sh::artefacts-release`
- [x] CHANGELOG de la 1.0.0 (phases 1 à 5, limites connues) — fichier : `CHANGELOG.md` — test : `release.test.sh::changelog-version`
- [x] Licence MIT — fichier : `LICENSE` — test : `release.test.sh::licence-mit`
- [x] README : URL d'install réelle `shipkit/shipkit`, version épinglée, commandes de build/vérification — fichier : `README.md` — test : `release.test.sh::readme-release`
- [x] Ignorer les dépendances et artefacts de build — fichier : `.gitignore` — test : `release.test.sh::gitignore-artefacts`

## Phase 7 — Corrections pré-publication
- [x] Test rouge : le désinstallateur est installé et le README pointe sur son chemin — fichier : `tests/install.test.sh` — test : `install.test.sh::uninstall-installe` (échoue : fichier absent)
- [x] Installer `uninstall.sh` dans `$HOME/.local/share/shipkit/` — fichier : `install.sh` — test : `install.test.sh::uninstall-installe`
- [x] Test rouge : empreinte sans chemin absolu et archive contenant `uninstall.sh` — fichier : `tests/release.test.sh` — test : `release.test.sh::sha-relatif` (échoue : chemin absolu)
- [x] Build : inclure `uninstall.sh` dans la liste figée et écrire `.sha256` à nom relatif — fichier : `scripts/release.sh` — test : `release.test.sh::sha-relatif`
- [x] README : remplacer `bash uninstall.sh` par le chemin installé — fichier : `README.md` — test : `install.test.sh::readme-uninstall`
- [x] Régénérer les artefacts (archive + `.sha256`) après correction — fichier : `dist/shipkit-1.0.0.tar.gz` — test : `bash tests/release.test.sh` (vert)

## Phase 8 — Runbook et dépôt local prêt à publier
- [x] Test rouge : runbook complet et tag local `v1.0.0` présent — fichier : `tests/publish.test.sh` — test : `bash tests/publish.test.sh` (échoue : guide et tag absents)
- [x] Runbook de publication : création du dépôt, push du tag, upload des deux artefacts, vérification `install.sh --version`, branch protection — fichier : `docs/PUBLISH.md` — test : `publish.test.sh::runbook-commandes`
- [x] Initialiser le dépôt git, committer les sources, créer le tag annoté `v1.0.0` — fichier : `.git/` — test : `publish.test.sh::tag-local`
- [x] Contrôler que le tag contient `install.sh`/`uninstall.sh`/`VERSION` et `tests/`, et que `dist/`/`node_modules/` ne sont pas suivis — fichier : `tests/publish.test.sh` — test : `publish.test.sh::contenu-tag`

## Phase 9 — Corriger le chemin `curl | bash`
- [x] Test rouge : l'installateur sans argument installe la version épinglée du bootstrap (curl simulé, sans réseau) — fichier : `tests/install.test.sh` — test : `install.test.sh::curl-bash-sans-argument` (échoue : « aucune source spécifiée »)
- [x] Défaut `VERSION_ARG` à la version du bootstrap quand aucune source n'est donnée, usage mis à jour — fichier : `install.sh` — test : `install.test.sh::curl-bash-sans-argument`
- [x] Runbook : rappeler de mettre à jour la version par défaut à chaque release — fichier : `docs/PUBLISH.md` — test : `publish.test.sh::runbook-commandes`
- [x] Amender le commit et déplacer le tag `v1.0.0` pour inclure le correctif — fichier : `.git/` — test : `publish.test.sh::tag-local`

## Phase 10 — Adapter le slug à `grand-chef/shipkit`
- [x] Test rouge : le runbook exige le nouveau slug et l'empreinte réelle de `dist/` — fichier : `tests/publish.test.sh` — test : `publish.test.sh::slug-coherent` (échoue : ancien slug et empreinte)
- [x] Contract de release : remplacer `shipkit/shipkit` par `grand-chef/shipkit` — fichier : `tests/release.test.sh` — test : `release.test.sh::readme-release`
- [x] Bootstrap : défaut et usage sur `grand-chef/shipkit` — fichier : `install.sh` — test : `install.test.sh::curl-bash-sans-argument`
- [x] README : URL d'install et `SHIPKIT_REPO` sur `grand-chef/shipkit` — fichier : `README.md` — test : `release.test.sh::readme-release`
- [x] Runbook : dépôt distant, commandes de vérification et empreinte à jour — fichier : `docs/PUBLISH.md` — test : `publish.test.sh::slug-coherent`
- [x] Régénérer l'archive et vérifier l'empreinte inchangée (README non embarqué) — fichier : `dist/shipkit-1.0.0.tar.gz` — test : `release.test.sh::artefacts-release`
- [x] Amender le commit et déplacer le tag `v1.0.0` — fichier : `.git/` — test : `publish.test.sh::tag-local`

## Phase 11 — Correctifs révélés par la validation GitHub
- [x] Test rouge : permissions du review et endpoint des checks conformes — fichier : `tests/evaluate.test.js` — test : `npm test` (échoue)
- [x] Review : ajouter `pull-requests: read` (nécessaire à `gh pr diff`) — fichier : `templates/.github/workflows/shipkit-review.yml` — test : `evaluate.test.js::workflow-review-interdit-approve`
- [x] Approvals : lire la revue via `commits/$SHA/check-runs`, pas `repos/.../check-runs` — fichier : `templates/.github/workflows/shipkit-approvals.yml` — test : `evaluate.test.js::workflow-approvals-check-uniquement`
- [x] `/init-shipkit` : copier aussi `package.json` et `package-lock.json` dans `.github/shipkit/` — fichier : `commands/init-shipkit.md` — test : `evaluate.test.js::init-sans-cle-model`
- [x] Rejouer la PR de test sur le dépôt `shipkit-validation` avec les templates corrigés — fichier : `.github/workflows/` du dépôt de validation — test : `gh pr checks 1` (approvals passe ; review bloqué par quota amont, refus correct)
- [x] Test rouge : le lanceur accepte les événements JSONL (`type: text`, `part.text`) de `opencode run --format json` — fichier : `tests/run-model.test.sh` — test : `run-model.test.sh::evenements-jsonl` (échoue : sortie non JSON)
- [x] Lanceur : extraire le texte des événements JSONL et n'écrire qu'un JSON valide — fichier : `src/run-model.sh` — test : `run-model.test.sh::evenements-jsonl`

## Phase 12 — Release 1.0.1 et publication
- [x] Version portée à 1.0.1 — fichier : `VERSION` — test : `install.test.sh::version-semver`
- [x] Dépendances : version du paquet à 1.0.1 — fichier : `package.json` — test : `npm test`
- [x] CHANGELOG : section 1.0.1 (deux correctifs de workflows) — fichier : `CHANGELOG.md` — test : `release.test.sh::changelog-version`
- [x] README : URL et version épinglées en 1.0.1 — fichier : `README.md` — test : `release.test.sh::readme-release`
- [x] Bootstrap : `DEFAULT_VERSION=1.0.1` — fichier : `install.sh` — test : `install.test.sh::curl-bash-sans-argument`
- [x] Fixtures et tokens de release alignés sur 1.0.1 — fichiers : `tests/install.test.sh`, `tests/release.test.sh` — test : suites vertes
- [x] Runbook : version 1.0.1 et nouvelle empreinte — fichier : `docs/PUBLISH.md` — test : `publish.test.sh::slug-coherent`
- [x] Régénérer archive et `.sha256` — fichier : `dist/shipkit-1.0.1.tar.gz` — test : `release.test.sh::artefacts-release`
- [x] Commit, tag `v1.0.1`, push, release avec les deux artefacts — fichier : `.git/` — test : `gh release view v1.0.1`
- [x] Vérifier `install.sh --version 1.0.1` et le `curl | bash` épinglé sur la vraie release — fichier : `docs/PUBLISH.md` — test : installation dans un HOME jetable

## Phase 13 — Repli de modèle gratuit (supersédée par la Phase 14)
- [ ] Test rouge : le registre contient `opencode/hy4-flash-free` en repli — fichier : `tests/run-model.test.sh` — test : `run-model.test.sh::registre-modeles-actifs` (échoue)
- [ ] Registre : ajouter le repli vérifié, date portée à 2026-11-27 — fichier : `src/models.js` — test : `run-model.test.sh::registre-modeles-actifs`
- [ ] Relancer la review sur le dépôt de validation avec le registre mis à jour — fichier : `.github/shipkit/src/models.js` du dépôt de validation — test : `gh pr checks 1`

## Phase 14 — Mode de revue au choix du mainteneur (1.1.0)
- [x] Remplacer la Phase 13 : le choix gratuit/payant appartient au mainteneur de chaque dépôt, pas au produit — fichier : `docs/PLAN.md` — test : relecture du plan
- [x] Test rouge : le quota sort avec un code dédié (3) — fichier : `tests/run-model.test.sh` — test : `run-model.test.sh::quota-code-exit-3` (échoue : code 1)
- [x] Lanceur : distinguer quota (exit 3) des autres échecs — fichier : `src/run-model.sh` — test : `run-model.test.sh::quota-code-exit-3`
- [x] Test rouge : workflow pilote `SHIPKIT_REVIEW_MODE` et publie un check `neutral` sur quota — fichier : `tests/evaluate.test.js` — test : `npm test` (échoue)
- [x] Review : mode `free` par défaut, `paid` via secret `OPENCODE_API_KEY` + variable `SHIPKIT_REVIEW_MODEL`, `neutral` sur quota — fichier : `templates/.github/workflows/shipkit-review.yml` — test : `evaluate.test.js::workflow-review-interdit-approve`
- [x] Approvals : `neutral` est traité comme `pending`, jamais comme approbation — fichier : `templates/.github/workflows/shipkit-approvals.yml` — test : `evaluate.test.js::workflow-approvals-check-uniquement`
- [x] Registre : `opencode/hy4-flash-free` comme repli gratuit, date 2026-11-27 — fichier : `src/models.js` — test : `run-model.test.sh::registre-modeles-actifs`
- [x] Documenter les deux modes (gratuit par défaut, payant optionnel, quota neutre) — fichier : `README.md` — test : `release.test.sh::readme-release`
- [x] Runbook : configuration du secret et de la variable — fichier : `docs/PUBLISH.md` — test : `publish.test.sh::slug-coherent`
- [x] Version 1.1.0 et changelog — fichiers : `VERSION`, `package.json`, `package-lock.json`, `CHANGELOG.md` — test : `release.test.sh::changelog-version`
- [x] Bootstrap et tests alignés sur 1.1.0 — fichiers : `install.sh`, `tests/install.test.sh`, `tests/release.test.sh`, `tests/publish.test.sh` — test : suites vertes
- [x] Régénérer l'archive et publier tag `v1.1.0` + release — fichiers : `dist/shipkit-1.1.0.tar.gz`, `.git/` — test : `install.sh --version 1.1.0`

## Phase 15 — Contribution-ready
- [x] CI du dépôt : `npm test` + 4 suites shell sur chaque PR — fichier : `.github/workflows/tests.yml` — test : `gh run list --workflow tests.yml` (vert sur `main`)
- [x] Guide contributeur : setup, tests, release, règles de sécurité — fichier : `CONTRIBUTING.md` — test : relecture
- [x] Procédure de signalement d'une vulnérabilité — fichier : `SECURITY.md` — test : relecture
- [x] Template d'issue — fichier : `.github/ISSUE_TEMPLATE/bug_report.yml` — test : relecture
- [x] Template de PR (check-list tests + sécurité) — fichier : `.github/pull_request_template.md` — test : relecture
- [x] README : section Contribuer, badge CI, correction de la phrase « reste à faire » — fichier : `README.md` — test : `install.test.sh::readme-commandes-et-chemins-valides`
- [x] Métadonnées GitHub : description et topics — fichier : dépôt `grand-chef/shipkit` — test : `gh repo view --json description,repositoryTopics`
- [x] Branch protection : exiger le check `Tests` une fois la CI active sur `main` — fichier : dépôt `grand-chef/shipkit` — test : `gh api repos/.../branches/main/protection`
- [x] Décision sur le dépôt jetable `shipkit-validation` : conservé comme preuve des checks — fichier : dépôt `shipkit-validation` — test : `gh pr checks 1`

## Phase 16 — Découvrabilité et premier usage
- [x] README.md en anglais avec promesse, schéma sécurité, démonstration et liens — fichier : `README.md` — test : `install.test.sh` + `release.test.sh`
- [x] README.fr.md : traduction fidèle du README anglais — fichier : `README.fr.md` — test : relecture
- [x] QUICKSTART.md : premier parcours en 5 minutes — fichier : `QUICKSTART.md` — test : relecture
- [x] Dépôt d'exemple public avec les workflows actifs et une PR de démonstration — fichier : dépôt `grand-chef/shipkit-demo` — test : `gh pr checks 1 -R grand-chef/shipkit-demo` (review et approvals verts)
- [x] Activer les Discussions sur le dépôt principal — fichier : dépôt `grand-chef/shipkit` — test : `gh api repos/grand-chef/shipkit --jq .has_discussions`
- [x] Semer 3 issues `good first issue` réelles et utiles — fichier : dépôt `grand-chef/shipkit` — test : `gh issue list --label "good first issue"`
- [x] Lier QUICKSTART, README.fr et le dépôt d'exemple depuis le README — fichier : `README.md` — test : relecture

## Journal

| Décision | Raison |
| --- | --- |
| Le LLM émet des signaux, `evaluate.js` décide | Empêche l'injection de prompt dans un diff de transformer un `comments` en `approves` |
| Review et Approvals sont deux workflows distincts | Reproduit la séparation Claude Ship ; le reviewer n'a aucun droit `pull-requests: write` |
| Policy lue sur la branche par défaut | Une PR ne peut pas modifier ses propres règles avant d'être évaluée |
| `observe` par défaut, `enforce` opt-in | Évite un auto-merge sans humain ; miroir du comportement officiel |
| Verdict le plus strict des règles qui matchent | Un fichier sensible ne peut pas être assoupli par une règle large |
| Appui sur `opencode run --standalone --auto --format json` | `--auto` autorise les outils en headless, `--format json` rend la sortie parsable |
| Installer épinglé + SHA256 + `--force` | Release produite localement, sans tag ni push | Artefacts vérifiables d'abord ; publication décidée ensuite |
| `curl \| bash` non vérifié = supply chain ; pas d'écrasement silencieux des configs utilisateur |

| Piège identifié | Mitigation |
| --- | --- |
| `https://opencode.ai` sert le site, pas le script d'install | Utiliser `https://opencode.ai/v2/install` |
| `glm-4.7-free` / `kimi-k2.5-free` n'existent plus dans le catalogue | Registre vérifié en Phase 5, testé |
| `if opencode run` valide l'exécution, pas la décision | Parser le JSON et détecter le quota dans la sortie |
| `GITHUB_TOKEN` en read-only sur les PR de fork ; approval bot non compté | Documenter : l'approbation automatique ne remplace pas un reviewer humain ; branch protection à configurer |
| `agent: build` peut écraser le modèle de session | Omettre `agent` dans les commandes locales |
| `mode: enforce` dans un YAML non natif est cosmétique | Le moteur porte réellement `observe`/`enforce` |
| Watch exécute du code venant de la base avec les credentials utilisateur | Avertissement README + `git -c core.hooksPath=/dev/null` + liste blanche de commandes |
| Le désinstallateur doit être livré dans l'archive et installé dans le HOME | Le README doit donner un chemin qui existe réellement après `curl \| bash` |
| `.sha256` écrit avec un nom de fichier relatif | Évite de publier le chemin absolu local dans un artefact public |
| Toute modification de la liste figée change l'empreinte de l'archive | Régénérer `dist/` et relancer `release.test.sh` avant publication |
| Runbook écrit avant tout git init/commit/tag | Aucune action d'historique sans procédure de publication vérifiable |
| Tag local uniquement, aucun push ni upload | Ni remote ni CLI `gh` ici ; le mainteneur exécute la publication depuis son environnement |
| `dist/` et `node_modules/` ignorés par git | Les assets de release sont uploadés séparément, jamais commités |
| Bootstrap sans argument = version épinglée | `curl \| bash` doit fonctionner tel quel ; la version est celle du tag qui sert le script |
| Aucun push effectué : amend + déplacement de tag sans risque | Le tag local doit contenir le correctif avant publication |
| Slug adapté au compte `grand-chef` | Le README et l'installateur pointent vers un dépôt réellement contrôlé par le mainteneur |
| README absent de l'archive figée | Changer son slug ne modifie pas l'empreinte ; la cohérence runbook/artefact est tout de même testée |
| Validation sur un dépôt réel avant correction | `gh pr diff` exige `pull-requests: read` ; `GET /repos/{repo}/check-runs` n'existe pas |
| Hotfix 1.0.1 plutôt qu'une correction silencieuse sur main | Les utilisateurs de 1.0.0 doivent pouvoir installer une release corrigée |
| `--format json` émet des événements JSONL | Le lanceur extrait `part.text` et n'écrit qu'un JSON valide |
| Quota amont sur `big-pickle` pendant la PR de test | Le refus est correct : aucun SUCCESS, aucun check de review trompeur |
| `hy4-flash-free` vérifié dans la doc officielle (2026-11-27) | Repli gratuit, mais quota journalier partagé avec les autres modèles gratuits |
| Choix gratuit/payant laissé au mainteneur | Mode `free` par défaut sans secret ; mode `paid` activé par `OPENCODE_API_KEY` + `SHIPKIT_REVIEW_MODEL` |
| Quota = check `neutral`, jamais `failure` ni approbation | Une limite externe ne doit ni bloquer une PR ni produire un `SUCCESS` trompeur |
| Version 1.1.0 pour le choix de mode | Ajout de fonctionnalité configurable, pas simple correction |
| Build reproductible inter-plateformes via writers Node | `tar` et `gzip` système produisent des octets différents entre macOS et Linux |
| CI `Tests` requise en branch protection | Aucun check n'existait dans ce dépôt ; les workflows ShipKit restent des templates |
| PR de validation : CI verte, fusion `BLOCKED` | La protection exige bien une approbation humaine, pas seulement le check |
| README anglais en entrée, français en traduction | La découvertabilité open-source passe d'abord par l'anglais |
| Dépôt de démonstration avec PR vivante | Voir les deux checks en action convertit mieux qu'une documentation |
| 429 sur le script d'install OpenCode en CI | Erreur externe transitoire : relancer le job, ne pas assouplir le workflow |
