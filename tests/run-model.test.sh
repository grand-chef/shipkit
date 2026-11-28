#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/shipkit-run-model.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

LAUNCHER="$ROOT/src/run-model.sh"
MODELS="$ROOT/src/models.js"

fail() { printf 'FAIL %s: %s\n' "${CASE:-init}" "$*" >&2; exit 1; }
ok() { printf 'ok   %s\n' "$*"; }

CASE=prerequis
[[ -f "$LAUNCHER" ]] || fail "$LAUNCHER n'existe pas"
[[ -f "$MODELS" ]] || fail "$MODELS n'existe pas"
ok "lanceur et registre présents"

# ---------------------------------------------------------------------------
CASE=registre-modeles-actifs
LIST="$(node "$MODELS")"
[[ -n "$LIST" ]] || fail "registre vide"
grep -Fxq 'opencode/big-pickle' <<<"$LIST" || fail "big-pickle absent du registre actif"
grep -Fxq 'opencode/hy4-flash-free' <<<"$LIST" || fail "hy4-flash-free absent du registre actif"
if grep -Eq 'glm-4\.7-free|kimi-k2\.5-free' <<<"$LIST"; then
  fail "un modèle retiré est encore dans le registre actif"
fi
grep -Eq '[0-9]{4}-[0-9]{2}-[0-9]{2}' "$MODELS" || fail "date de vérification absente du registre"
while IFS= read -r model; do
  [[ -z "$model" ]] && continue
  [[ "$model" =~ ^[a-z0-9._-]+/[a-z0-9._-]+$ ]] || fail "identifiant de modèle invalide : $model"
done <<<"$LIST"
ok "registre vérifié (date, modèles retirés exclus)"

# Stub de opencode : journalise les arguments et simule les échecs.
STUB="$TMP/bin"
mkdir -p "$STUB"
cat > "$STUB/opencode" <<'STUB_EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FAKE_LOG"
for bad in ${FAKE_REJECT:-}; do
  if [[ " $* " == *" $bad "* ]]; then
    printf 'error: model not found: %s\n' "$bad" >&2
    exit 1
  fi
done
if [[ -n "${FAKE_RESPONSE:-}" ]]; then
  printf '%s\n' "$FAKE_RESPONSE"
else
  printf '%s\n' '{"verdict":"pass","findings":[]}'
fi
exit "${FAKE_EXIT:-0}"
STUB_EOF
chmod +x "$STUB/opencode"

export PATH="$STUB:$PATH"
export FAKE_LOG="$TMP/opencode.log"

PROMPT="$TMP/prompt.md"
printf 'Tu es un reviewer en lecture seule.\n' > "$PROMPT"
INPUT="$TMP/input.diff"
printf -- '-diff a src/a.js\n+diff b src/a.js\n' > "$INPUT"

run_launcher() {
  local out="$1"; shift
  ( cd "$ROOT" && bash "$LAUNCHER" --prompt "$PROMPT" --file "$INPUT" --out "$out" "$@" )
}

# ---------------------------------------------------------------------------
CASE=succes-json
OUT="$TMP/out.json"
LOG_OUT="$(run_launcher "$OUT" 2>"$TMP/err")" || fail "le lanceur a échoué alors que le modèle répond"
grep -q 'SUCCESS' <<<"$LOG_OUT" || fail "SUCCESS absent sur succès"
grep -q "$OUT" <<<"$LOG_OUT" || fail "chemin de sortie absent du message"
[[ -f "$OUT" ]] || fail "fichier de sortie absent"
grep -q 'verdict' "$OUT" || fail "contenu du modèle absent du fichier de sortie"
grep -q -- '--auto' "$FAKE_LOG" || fail "--auto absent de l'invocation"
grep -q -- '--format json' "$FAKE_LOG" || fail "--format json absent de l'invocation"
grep -q -- '--standalone' "$FAKE_LOG" || fail "--standalone absent de l'invocation"
ok "succès : JSON écrit, flags headless transmis"

# ---------------------------------------------------------------------------
CASE=repli-modele
: > "$FAKE_LOG"
export SHIPKIT_MODELS=$'opencode/test-a\nopencode/test-b'
export FAKE_REJECT='opencode/test-a'
OUT2="$TMP/out2.json"
LOG_OUT="$(run_launcher "$OUT2" 2>"$TMP/err2")" || fail "le repli a échoué"
grep -q 'SUCCESS' <<<"$LOG_OUT" || fail "SUCCESS absent après repli"
grep -q 'opencode/test-b' <<<"$LOG_OUT" || fail "le modèle de repli n'est pas annoncé"
grep -q 'opencode/test-a' "$FAKE_LOG" || fail "premier modèle non tenté"
grep -q 'opencode/test-b' "$FAKE_LOG" || fail "modèle de repli non tenté"
unset SHIPKIT_MODELS FAKE_REJECT
ok "repli : premier modèle puis second"

# ---------------------------------------------------------------------------
CASE=modele-inexistant
: > "$FAKE_LOG"
export FAKE_REJECT='opencode/big-pickle opencode/hy4-flash-free'
OUT3="$TMP/out3.json"
if LOG_OUT="$(run_launcher "$OUT3" 2>"$TMP/err3")"; then
  fail "succès alors qu'aucun modèle n'est disponible"
fi
if grep -q 'SUCCESS' <<<"$LOG_OUT"; then fail "SUCCESS affiché sur erreur"; fi
[[ ! -e "$OUT3" ]] || fail "fichier de sortie écrit malgré l'échec"
grep -Eqi 'échec|echec|failed|error' "$TMP/err3" || fail "aucune explication d'erreur"
unset FAKE_REJECT
ok "modèle inexistant : échec explicite, aucun SUCCESS"

# ---------------------------------------------------------------------------
CASE=quota-masque-par-code-zero
: > "$FAKE_LOG"
export FAKE_RESPONSE='{"error":"rate limit exceeded, quota exhausted"}'
export FAKE_EXIT=0
OUT4="$TMP/out4.json"
if LOG_OUT="$(run_launcher "$OUT4" 2>"$TMP/err4")"; then
  fail "quota accepté alors que le code de sortie est 0"
fi
if grep -q 'SUCCESS' <<<"$LOG_OUT"; then fail "SUCCESS affiché sur quota"; fi
grep -Eqi 'quota|limite|rate limit' "$TMP/err4" || fail "quota non détecté"
[[ ! -e "$OUT4" ]] || fail "sortie écrite malgré le quota"
unset FAKE_RESPONSE FAKE_EXIT
ok "quota détecté malgré un code de sortie 0"

# ---------------------------------------------------------------------------
CASE=code-zero-trompeur
: > "$FAKE_LOG"
export FAKE_RESPONSE='error: something failed but exit code is zero'
export FAKE_EXIT=0
OUT5="$TMP/out5.json"
if LOG_OUT="$(run_launcher "$OUT5" 2>"$TMP/err5")"; then
  fail "sortie non-JSON acceptée"
fi
if grep -q 'SUCCESS' <<<"$LOG_OUT"; then fail "SUCCESS affiché sur sortie invalide"; fi
unset FAKE_RESPONSE FAKE_EXIT
ok "code de sortie trompeur refusé (JSON invalide)"

# ---------------------------------------------------------------------------
CASE=evenements-jsonl
: > "$FAKE_LOG"
export FAKE_RESPONSE='{"type":"step_start","part":{"type":"step-start"}}
{"type":"text","part":{"type":"text","text":"```json\n{\"verdict\":\"pass\",\"findings\":[]}\n```"}}
{"type":"step_finish","part":{"type":"step-finish"}}'
OUT6="$TMP/out6.json"
if ! LOG_OUT="$(run_launcher "$OUT6" 2>"$TMP/err6")"; then
  fail "événements JSONL refusés : $(tr '\n' ' ' < "$TMP/err6")"
fi
grep -q 'SUCCESS' <<<"$LOG_OUT" || fail "SUCCESS absent sur événements JSONL"
grep -q '"verdict"' "$OUT6" || fail "verdict absent de la sortie extraite"
unset FAKE_RESPONSE
ok "événements JSONL : texte extrait et JSON validé"

# ---------------------------------------------------------------------------
CASE=quota-code-exit-3
: > "$FAKE_LOG"
export FAKE_RESPONSE='{"error":"rate limit exceeded, quota exhausted"}'
export FAKE_EXIT=0
OUT7="$TMP/out7.json"
if run_launcher "$OUT7" 2>"$TMP/err7" >/dev/null; then
  fail "quota accepté alors qu'un code dédié est attendu"
else
  QUOTA_CODE=$?
fi
[[ "$QUOTA_CODE" -eq 3 ]] || fail "code de sortie quota : attendu 3, obtenu $QUOTA_CODE"
[[ ! -e "$OUT7" ]] || fail "sortie écrite malgré le quota"
unset FAKE_RESPONSE FAKE_EXIT
ok "quota : code de sortie dédié 3"

printf '\nTous les tests du lanceur passent.\n'
