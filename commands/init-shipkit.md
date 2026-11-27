---
description: Initialiser ShipKit dans un dépôt en copiant les templates et la policy d'exemple.
---

# /init-shipkit

Initialise la configuration ShipKit d'un dépôt en copiant les fichiers du projet. Ne rien inventer, ne rien durcir sans accord.

## Actions

1. Copier `templates/shipkit.yml` vers `.github/shipkit/shipkit.yml` (ou l'emplacement convenu).
2. Copier les deux workflows depuis `templates/.github/workflows/` vers `.github/workflows/`.
3. Copier `prompts/review.md`, le moteur (`src/`), le schéma (`schema/`), `package.json` et `package-lock.json` dans `.github/shipkit/` : les workflows font `npm ci --prefix .github/shipkit`.
4. Copier les instructions de watch vers `.shipkit/steward.md`.

## Règles

- La policy d'exemple démarre en `observe` : ne pas passer en `enforce` sans validation humaine explicite.
- Ne pas fixer de modèle dans la configuration : le modèle reste celui de la session OpenCode.
- Ne pas écraser un fichier existant sans demander confirmation.
- Ne jamais ajouter de secret ni de jeton dans les fichiers copiés.
- Ne pas ajouter de clé nommant un agent dans les commandes locales.

Après l'initialisation, rappeler que l'approbation automatique ne remplace pas un reviewer humain et que la branch protection reste à configurer.
