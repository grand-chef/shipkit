# Publication de ShipKit 1.1.0

Le tag local `v1.1.0` et les artefacts `dist/` sont prêts. Ce guide décrit la procédure reproductible ; les versions déjà publiées sont visibles dans l'onglet Releases du dépôt `grand-chef/shipkit`.

Empreinte attendue de l'archive (le fichier `.sha256` doit être uploadé tel quel) :

```
2c159e32ebf59af38283ea6023606f45aa3d3f36ee6ab3206f10b72e490595b9  shipkit-1.1.0.tar.gz
```

## 1. Créer le dépôt et pousser le tag

Le dépôt public `grand-chef/shipkit` doit exister sur GitHub. Depuis ce dossier :

```bash
git remote add origin git@github.com:grand-chef/shipkit.git
git push -u origin main
git push origin v1.1.0
```

Contrôler que le bootstrap est bien au tag :

```bash
git ls-tree -r --name-only v1.1.0 | grep -E '^(install\.sh|uninstall\.sh|VERSION)$'
```

À chaque release, mettre à jour `DEFAULT_VERSION` dans `install.sh` avant de tagguer : c'est la version installée par la commande `curl | bash` sans argument.

## 2. Publier les artefacts

Les deux fichiers doivent être uploadés **ensemble** : l'installateur télécharge le `.sha256` et refuse l'installation si l'empreinte ne correspond pas.

```bash
gh release create v1.1.0 \
  --title "ShipKit 1.1.0" \
  --notes-file CHANGELOG.md \
  dist/shipkit-1.1.0.tar.gz \
  dist/shipkit-1.1.0.tar.gz.sha256
```

## 3. Vérifier l'installation depuis la release

```bash
SHIPKIT_REPO=grand-chef/shipkit bash install.sh --version 1.1.0 --home /tmp/shipkit-verify
bash /tmp/shipkit-verify/.local/share/shipkit/uninstall.sh --home /tmp/shipkit-verify
```

Tester aussi la commande une ligne du README dans un HOME jetable :

```bash
curl -fsSL https://raw.githubusercontent.com/grand-chef/shipkit/v1.1.0/install.sh | bash
```

## 4. Mode de revue du dépôt

Par défaut, `ShipKit Review` fonctionne en mode **gratuit** : aucun secret, modèles du registre vérifié, check `neutral` sur quota.

Pour passer en mode **payant**, configurer dans le dépôt cible :

- variable `SHIPKIT_REVIEW_MODE = paid` ;
- variable `SHIPKIT_REVIEW_MODEL = opencode/gpt-6.1-sol` (ou un autre modèle payant) ;
- secret `OPENCODE_API_KEY` (clé de compte de service Console recommandée pour la CI).

Dans les deux modes, `ShipKit Approvals` traite un check neutre comme `pending` et n'approuve jamais.

## 5. Branch protection

Dans `Settings > Branches > Add branch protection rule` sur `main` (branch protection) :

- exiger une pull request avec au moins **1 approbation humaine** ;
- exiger le check `Tests` (CI du dépôt) ;
- ne pas compter l'approbation du bot comme siège humain.

Les deux workflows ShipKit sont des **templates** destinés aux dépôt utilisateurs : ils ne sont pas actifs dans ce dépôt et ne doivent donc pas être exigés ici.

Le workflow de review n'a pas `pull-requests: write` et l'approbation automatique ne remplace pas un reviewer humain. La policy lue sur `main` est en `observe` par défaut : ne passer en `enforce` qu'après cette configuration.

## 6. Check-list post-publication

- [ ] tag `v1.1.0` visible sur GitHub ;
- [ ] `shipkit-1.1.0.tar.gz` et `shipkit-1.1.0.tar.gz.sha256` présents dans la release ;
- [ ] `install.sh --version 1.1.0` réussi depuis un HOME vierge ;
- [ ] review et approbations déclenchés sur une PR de test, avec les droits attendus.
