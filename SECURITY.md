# Sécurité

## Versions prises en charge

| Version | Prise en charge |
| --- | --- |
| 1.1.x | Oui |
| 1.0.x | Correctifs de sécurité uniquement |
| < 1.0 | Non |

## Signaler une vulnérabilité

N'ouvre **pas** d'issue publique. Utilise le bouton **Report a vulnerability** dans l'onglet Security du dépôt, ou contacte le mainteneur via GitHub.

Include : version de ShipKit, composant concerné (`install.sh`, `src/evaluate.js`, `src/run-model.sh`, workflows), étapes de reproduction, impact attendu. Laisse un délai de correction avant toute divulgation publique.

## Périmètre

- **Dans le périmètre** : vérification SHA256 de l'installateur, non-écrasement des fichiers utilisateur, déterminisme du moteur de décision, séparation review/approbation, refus des sorties de modèle non validées, gestion du quota.
- **Hors périmètre** : l'exécution de code venant de la branche de base pendant la watch (documentée dans le README), la configuration de la branch protection du dépôt utilisateur, les clés API des modèles.

## Principe

Un agent ne s'auto-approuve jamais. Un signal produit par un modèle ne peut pas contourner `src/evaluate.js`. Les secrets ne sont jamais écrits dans les fichiers du dépôt.
