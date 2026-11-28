#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/shipkit-install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

INSTALL="$ROOT/install.sh"
UNINSTALL="$ROOT/uninstall.sh"

fail() { printf 'FAIL %s: %s\n' "${CASE:-init}" "$*" >&2; exit 1; }
ok() { printf 'ok   %s\n' "$*"; }

assert_file() { [[ -f "$1" ]] || fail "fichier absent : $1"; }
assert_no_file() { [[ ! -e "$1" ]] || fail "fichier présent alors qu'il ne devrait pas l'être : $1"; }
assert_eq() { [[ "$1" == "$2" ]] || fail "attendu « $2 », obtenu « $1 »"; }

make_fixture() {
  local src="$1"
  mkdir -p "$src/commands" "$src/templates/.github/workflows" "$src/templates/.shipkit" \
           "$src/prompts" "$src/src" "$src/schema"
  printf 'ship fixture\n' > "$src/commands/ship.md"
  printf 'steward fixture\n' > "$src/commands/steward.md"
  printf 'init fixture\n' > "$src/commands/init-shipkit.md"
  printf 'policy fixture\n' > "$src/templates/shipkit.yml"
  printf 'review fixture\n' > "$src/prompts/review.md"
  printf '1.1.0\n' > "$src/VERSION"
  cp "$UNINSTALL" "$src/uninstall.sh"
}

SRC="$TMP/src"
make_fixture "$SRC"

# ---------------------------------------------------------------------------
CASE=prerequis
[[ -f "$INSTALL" ]] || fail "$INSTALL n'existe pas"
[[ -f "$UNINSTALL" ]] || fail "$UNINSTALL n'existe pas"
[[ -f "$ROOT/README.md" ]] || fail "README.md n'existe pas"
[[ -f "$ROOT/VERSION" ]] || fail "VERSION n'existe pas"
ok "fichiers du dépôt présents"

# ---------------------------------------------------------------------------
CASE=home-temporaire
HOME_1="$TMP/home1"
bash "$INSTALL" --source "$SRC" --home "$HOME_1" >/dev/null
assert_file "$HOME_1/.config/opencode/commands/ship.md"
assert_file "$HOME_1/.config/opencode/commands/steward.md"
assert_file "$HOME_1/.config/opencode/commands/init-shipkit.md"
assert_file "$HOME_1/.local/share/shipkit/VERSION"
assert_file "$HOME_1/.local/share/shipkit/templates/shipkit.yml"
assert_eq "$(cat "$HOME_1/.config/opencode/commands/ship.md")" "ship fixture"
ok "installation dans un HOME temporaire"

# ---------------------------------------------------------------------------
CASE=idempotent
printf 'MODIFIED PAR L UTILISATEUR\n' > "$HOME_1/.config/opencode/commands/ship.md"
bash "$INSTALL" --source "$SRC" --home "$HOME_1" >/dev/null
assert_eq "$(cat "$HOME_1/.config/opencode/commands/ship.md")" "MODIFIED PAR L UTILISATEUR"
ok "second passage sans --force : aucune écrasement"

# ---------------------------------------------------------------------------
CASE=force
bash "$INSTALL" --source "$SRC" --home "$HOME_1" --force >/dev/null
assert_eq "$(cat "$HOME_1/.config/opencode/commands/ship.md")" "ship fixture"
ok "--force écrase effectivement"

# ---------------------------------------------------------------------------
CASE=refus-checksum
HOME_2="$TMP/home2"
ARCHIVE="$TMP/pkg.tar.gz"
(cd "$SRC" && tar -czf "$ARCHIVE" .)
printf '0000000000000000000000000000000000000000000000000000000000000000\n' > "$TMP/wrong.sha"
if bash "$INSTALL" --archive "$ARCHIVE" --sha256 "$TMP/wrong.sha" --home "$HOME_2" >/dev/null 2>&1; then
  fail "le checksum erroné a été accepté"
fi
assert_no_file "$HOME_2/.config/opencode/commands/ship.md"
ok "checksum erroné refusé, rien n'est installé"

# ---------------------------------------------------------------------------
CASE=version-semver
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "VERSION n'est pas semver : $VERSION"
ok "VERSION est semver ($VERSION)"

# ---------------------------------------------------------------------------
CASE=readme-commandes-et-chemins-valides
grep -Fq 'curl -fsSL' "$ROOT/README.md" || fail "README : commande curl absente"
grep -Fq 'https://opencode.ai/v2/install' "$ROOT/README.md" || fail "README : mauvaise URL d'install OpenCode"
grep -Fq 'commands/ship.md' "$ROOT/README.md" || fail "README : chemin commands/ship.md absent"
ok "README contient les commandes et chemins attendus"

# ---------------------------------------------------------------------------
CASE=uninstall-deux-fois-sans-erreur
bash "$UNINSTALL" --home "$HOME_1" >/dev/null
assert_no_file "$HOME_1/.config/opencode/commands/ship.md"
assert_no_file "$HOME_1/.local/share/shipkit/VERSION"
bash "$UNINSTALL" --home "$HOME_1" >/dev/null
ok "désinstallation idempotente"

# ---------------------------------------------------------------------------
CASE=uninstall-installe
HOME_3="$TMP/home3"
bash "$INSTALL" --source "$SRC" --home "$HOME_3" >/dev/null
assert_file "$HOME_3/.local/share/shipkit/uninstall.sh"
bash "$HOME_3/.local/share/shipkit/uninstall.sh" --home "$HOME_3" >/dev/null
assert_no_file "$HOME_3/.local/share/shipkit/uninstall.sh"
assert_no_file "$HOME_3/.config/opencode/commands/ship.md"
ok "désinstallateur installé et exécutable depuis le HOME"

# ---------------------------------------------------------------------------
CASE=readme-uninstall
grep -Fq -- 'bash ~/.local/share/shipkit/uninstall.sh' "$ROOT/README.md" || fail "README : chemin du désinstallateur installé absent"
ok "README : chemin du désinstallateur installé"

# ---------------------------------------------------------------------------
CASE=curl-bash-sans-argument
# Le bootstrap est téléchargé sans argument : on simule curl pour rester hors réseau.
FAKE_RELEASE="$TMP/fake-release"
BIN="$TMP/bin"
mkdir -p "$FAKE_RELEASE" "$BIN"
export FAKE_RELEASE
(cd "$SRC" && tar -czf "$FAKE_RELEASE/shipkit-1.1.0.tar.gz" .)
shasum -a 256 "$FAKE_RELEASE/shipkit-1.1.0.tar.gz" > "$FAKE_RELEASE/shipkit-1.1.0.tar.gz.sha256"
cat > "$BIN/curl" <<'CURL'
#!/usr/bin/env bash
set -euo pipefail
url=""
out=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o) out="${2:?}"; shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
case "$url" in
  */shipkit-*.tar.gz.sha256) cp "$FAKE_RELEASE/shipkit-1.1.0.tar.gz.sha256" "$out" ;;
  */shipkit-*.tar.gz)        cp "$FAKE_RELEASE/shipkit-1.1.0.tar.gz" "$out" ;;
  *) printf 'curl simulé : URL inattendue %s\n' "$url" >&2; exit 1 ;;
esac
CURL
chmod +x "$BIN/curl"

HOME_4="$TMP/home4"
if ! PATH="$BIN:$PATH" bash "$INSTALL" --home "$HOME_4" >/dev/null 2>&1; then
  fail "installation sans argument refusée"
fi
assert_file "$HOME_4/.config/opencode/commands/ship.md"
assert_file "$HOME_4/.local/share/shipkit/uninstall.sh"
assert_eq "$(cat "$HOME_4/.local/share/shipkit/VERSION")" "1.1.0"
ok "curl | bash sans argument : version épinglée installée"

printf '\nTous les tests de l’installateur passent.\n'
