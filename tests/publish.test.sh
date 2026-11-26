#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { printf 'FAIL %s: %s\n' "${CASE:-init}" "$*" >&2; exit 1; }
ok() { printf 'ok   %s\n' "$*"; }

# ---------------------------------------------------------------------------
CASE=runbook-commandes
RUNBOOK="$ROOT/docs/PUBLISH.md"
[[ -f "$RUNBOOK" ]] || fail "runbook absent : $RUNBOOK"
for token in \
  'git push origin v1.0.0' \
  'gh release create v1.0.0' \
  'shipkit-1.0.0.tar.gz.sha256' \
  'install.sh --version 1.0.0' \
  'branch protection'; do
  grep -Fq -- "$token" "$RUNBOOK" || fail "runbook : « $token » absent"
done
ok "runbook : commandes de publication présentes"

# ---------------------------------------------------------------------------
CASE=tag-local
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  fail "pas de dépôt git dans $ROOT"
fi
TAG="$(git rev-parse --verify -q 'refs/tags/v1.0.0' || true)"
[[ -n "$TAG" ]] || fail "tag v1.0.0 absent"
[[ "$(git cat-file -t "$TAG")" == "tag" ]] || fail "le tag v1.0.0 n'est pas annoté"
ok "tag annoté v1.0.0 présent"

# ---------------------------------------------------------------------------
CASE=contenu-tag
COMMIT="$(git rev-parse 'v1.0.0^{commit}')"
for file in install.sh uninstall.sh VERSION; do
  git cat-file -e "$COMMIT:$file" 2>/dev/null || fail "fichier absent du tag : $file"
done
ok "bootstrap et VERSION présents dans le tag"

# Les tests font partie du source publié ; seuls les artefacts de build sont exclus.
git cat-file -e "$COMMIT:tests/release.test.sh" 2>/dev/null || fail "tests/ absent du tag"
if git ls-tree -r --name-only "$COMMIT" | grep -Eq '^(dist|node_modules)/'; then
  fail "dist/ ou node_modules/ suivis dans le tag"
fi
ok "tests/ suivi, dist/ et node_modules/ exclus du tag"

# ---------------------------------------------------------------------------
CASE=slug-coherent
SLUG='grand-chef/shipkit'
for token in "$SLUG" "git@github.com:$SLUG.git" "SHIPKIT_REPO=$SLUG"; do
  grep -Fq -- "$token" "$RUNBOOK" || fail "runbook : « $token » absent"
done
for file in install.sh README.md docs/PUBLISH.md tests/release.test.sh; do
  if grep -Fq -- 'shipkit/shipkit' "$ROOT/$file"; then
    fail "ancien slug présent dans $file"
  fi
done
EXPECTED="$(awk 'NR==1 {print $1}' "$ROOT/dist/shipkit-1.0.0.tar.gz.sha256")"
grep -Fq -- "$EXPECTED" "$RUNBOOK" || fail "runbook : empreinte obsolète ($EXPECTED)"
ok "slug et empreinte cohérents"

printf '\nTous les tests de publication passent.\n'
