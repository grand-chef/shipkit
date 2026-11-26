# Publication de ShipKit 1.0.0

Le tag local `v1.0.0` et les artefacts `dist/` sont prêts. **Aucune commande de ce guide n'a été exécutée dans l'environnement de préparation** : à lancer depuis un environnement ayant accès en écriture au dépôt `grand-chef/shipkit`.

Empreinte attendue de l'archive (le fichier `.sha256` doit être uploadé tel quel) :

```
6001593fed644508af965975ff6d341ec8d84fec1fc07fb7e4318627b0157efe  shipkit-1.0.0.tar.gz
```

## 1. Créer le dépôt et pousser le tag

Le dépôt public `grand-chef/shipkit` doit exister sur GitHub. Depuis ce dossier :

```bash
git remote add origin git@github.com:grand-chef/shipkit.git
git push -u origin main
git push origin v1.0.0
```

Contrôler que le bootstrap est bien au tag :

```bash
git ls-tree -r --name-only v1.0.0 | grep -E '^(install\.sh|uninstall\.sh|VERSION)$'
```

À chaque release, mettre à jour `DEFAULT_VERSION` dans `install.sh` avant de tagguer : c'est la version installée par la commande `curl | bash` sans argument.

## 2. Publier les artefacts

Les deux fichiers doivent être uploadés **ensemble** : l'installateur télécharge le `.sha256` et refuse l'installation si l'empreinte ne correspond pas.

```bash
gh release create v1.0.0 \
  --title "ShipKit 1.0.0" \
  --notes-file CHANGELOG.md \
  dist/shipkit-1.0.0.tar.gz \
  dist/shipkit-1.0.0.tar.gz.sha256
```

## 3. Vérifier l'installation depuis la release

```bash
SHIPKIT_REPO=grand-chef/shipkit bash install.sh --version 1.0.0 --home /tmp/shipkit-verify
bash /tmp/shipkit-verify/.local/share/shipkit/uninstall.sh --home /tmp/shipkit-verify
```

Tester aussi la commande une ligne du README dans un HOME jetable :

```bash
curl -fsSL https://raw.githubusercontent.com/grand-chef/shipkit/v1.0.0/install.sh | bash
```

## 4. Branch protection

Dans `Settings > Branches > Add branch protection rule` sur `main` (branch protection) :

- exiger une pull request avec au moins **1 approbation humaine** ;
- exiger le check `ShipKit Approvals` ;
- ne pas compter l'approbation du bot comme siège humain.

Le workflow de review n'a pas `pull-requests: write` et l'approbation automatique ne remplace pas un reviewer humain. La policy lue sur `main` est en `observe` par défaut : ne passer en `enforce` qu'après cette configuration.

## 5. Check-list post-publication

- [ ] tag `v1.0.0` visible sur GitHub ;
- [ ] `shipkit-1.0.0.tar.gz` et `shipkit-1.0.0.tar.gz.sha256` présents dans la release ;
- [ ] `install.sh --version 1.0.0` réussi depuis un HOME vierge ;
- [ ] review et approbations déclenchés sur une PR de test, avec les droits attendus.
