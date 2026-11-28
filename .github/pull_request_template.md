## Ce que change cette PR

<!-- Une phrase. Pour les changements de sécurité ou de policy, ouvrir d'abord une issue. -->

## Vérifications

- [ ] Le test a été écrit avant le code et a été vu en échec.
- [ ] `npm test` passe.
- [ ] `bash tests/install.test.sh` passe.
- [ ] `bash tests/run-model.test.sh` passe.
- [ ] `bash tests/release.test.sh` passe.
- [ ] `bash tests/publish.test.sh` passe.
- [ ] `CHANGELOG.md` est mis à jour si le comportement change.

## Sécurité

- [ ] Aucun secret, jeton ou chemin absolu local n'est ajouté.
- [ ] Aucune décision d'approbation ne peut contourner `src/evaluate.js`.
- [ ] Le workflow de review n'a pas de droit `pull-requests: write`.
- [ ] Aucun auto-merge n'est introduit.
