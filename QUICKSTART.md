# Quickstart — ShipKit in five minutes

This is the shortest path from zero to a PR showing **two independent checks**: one from the read-only model review, one from the deterministic approval engine.

## 1. Install (30 s)

```bash
curl -fsSL https://raw.githubusercontent.com/grand-chef/shipkit/v1.1.0/install.sh | bash
```

This verifies the SHA256 of `shipkit-1.1.0.tar.gz` before writing anything. Check the result:

```bash
cat ~/.local/share/shipkit/VERSION   # 1.1.0
```

## 2. Initialise a target repository (1 min)

In the repository you want to protect, open OpenCode and run `/init-shipkit`. It copies the policy, the engine and the two workflows without overwriting existing files.

Manual equivalent, if you prefer explicit commands:

```bash
mkdir -p .github/shipkit/src .github/shipkit/prompts \
         .github/shipkit/schema .github/shipkit/templates .github/workflows
SITE="$HOME/.local/share/shipkit"
cp "$SITE"/package*.json .github/shipkit/
cp -R "$SITE"/src/. .github/shipkit/src/
cp "$SITE"/prompts/review.md .github/shipkit/prompts/
cp "$SITE"/schema/policy.schema.json .github/shipkit/schema/
cp "$SITE"/templates/shipkit.yml .github/shipkit/templates/
cp "$SITE"/templates/.github/workflows/*.yml .github/workflows/
git add .github && git commit -m "Initialiser ShipKit" && git push origin main
```

Open the policy at `.github/shipkit/templates/shipkit.yml`. It starts in `observe`: nothing is blocked, nothing is approved. Leave it that way for this first test.

## 3. Open a test PR (30 s)

```bash
git checkout -b test-shipkit
printf '\nTest ShipKit.\n' >> README.md
git commit -am "Test ShipKit" && git push -u origin test-shipkit
gh pr create --fill
```

## 4. Read the two checks (2 min)

```bash
gh pr checks --watch
```

You should see:

- **ShipKit Review** — findings published as a check, never as an approval. On free-tier quota it becomes `neutral` with "review unavailable"; that is the expected degradation, not a failure.
- **ShipKit Approvals** — `neutral` in `observe` mode: the engine shows what it would decide. It never approves on behalf of a human.

To see the decision details:

```bash
SHA="$(gh pr view --json headRefOid --jq .headRefOid)"
gh api "repos/$(gh repo view --json nameWithOwner --jq .nameWithOwner)/commits/$SHA/check-runs" \
  --jq '.check_runs[] | select(.name | startswith("ShipKit")) | {name, conclusion, output}'
```

The verdict comes from `src/evaluate.js`, not from the model. A bot approval never fills a human seat.

## 5. What to do next

- Keep `observe` until you have configured branch protection: require a PR, at least one human approval, and the check you use for CI.
- To obtain a green review check instead of `neutral` on quota, configure the paid mode: repository variables `SHIPKIT_REVIEW_MODE = paid`, `SHIPKIT_REVIEW_MODEL = opencode/gpt-6.1-sol`, secret `OPENCODE_API_KEY`.
- Only switch the policy to `enforce` after a human has validated the seats and the branch protection.

See the [live example](https://github.com/grand-chef/shipkit-demo) and [README.md](README.md) for the full security model.
