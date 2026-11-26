# Changelog

Toutes les modifications notables sont documentées ici. Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le versioning [SemVer](https://semver.org/).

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
