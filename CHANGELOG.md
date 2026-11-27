# Changelog

Toutes les modifications notables sont documentées ici. Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le versioning [SemVer](https://semver.org/).

## 1.0.1 — 2026-11-27

Hotfix de la 1.0.0, après validation sur un dépôt GitHub réel.

### Corrigé

- Workflow Review : ajout de `pull-requests: read`, nécessaire à `gh pr diff`.
- Workflow Approvals : lecture de la revue via `commits/<sha>/check-runs` ; l'ancien endpoint `repos/<repo>/check-runs` renvoyait 404.
- Lanceur de modèles : `opencode run --format json` émet des événements JSONL, pas un document unique. Le lanceur extrait désormais `part.text` des événements `type: text` et n'écrit qu'un JSON validé.
- `/init-shipkit` : copie aussi `package.json` et `package-lock.json` dans `.github/shipkit/`, requis par `npm ci`.

### Limites connues

- La revue modèle dépend de la disponibilité du modèle gratuit : en cas de quota, le check échoue sans jamais produire de `SUCCESS` trompeur.
- Validation effectuée sur un dépôt de test : review bloquée par quota amont ; le chemin déterministe des approbations passe.

## 1.0.0 — 2026-11-26

Première release publique. Le modèle émet des signaux, le code prend la décision.

### Ajouté

- Installateur épinglé : vérification SHA256 avant toute écriture, non-écrasement par défaut, `--force` explicite, désinstallateur idempotent.
- Moteur de décision déterministe : policy validée par schéma, glob avec exclusions, verdict le plus strict, sièges comptés par le code, `observe` par défaut et `enforce` opt-in. Signaux hostiles ignorés.
- Deux workflows GitHub séparés : review en lecture seule (findings en check) et approbations lisant la policy sur la branche par défaut, avec approbation conditionnée au moteur.
- Commandes locales `/ship`, `/steward`, `/init-shipkit` : watch sans approbation ni merge, hooks neutralisés, aucun modèle imposé.
- Lanceur de modèles headless : registre vérifié date, repli, détection de quota et refus des sorties non JSON. Aucun `SUCCESS` sur erreur.
- Licence MIT et script de build de release reproductible avec empreinte SHA256.

### Limites connues

- L'approbation automatique ne remplace pas un reviewer humain ; la branch protection reste à configurer.
- Aucun auto-merge : la décision finale de merger reste humaine.
- La watch peut exécuter du code venant de la branche de base avec les identifiants de l'utilisateur : dépôts de confiance uniquement.
- Validation end-to-end des workflows sur un vrai dépôt GitHub à faire avant publication.
