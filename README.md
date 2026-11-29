# ShipKit

[![Tests](https://github.com/grand-chef/shipkit/actions/workflows/tests.yml/badge.svg)](https://github.com/grand-chef/shipkit/actions/workflows/tests.yml)

Open-source alternative to Claude Ship for OpenCode. AI-assisted review, **deterministic approval decisions made by code**.

**Security model:** the model emits signals, the code makes the decision. Review, correction and approval are three separate roles. No agent approves itself; a local `/ship` never approves or merges.

[Quickstart](QUICKSTART.md) · [Français](README.fr.md) · [Live example](https://github.com/grand-chef/shipkit-demo) · [Releases](https://github.com/grand-chef/shipkit/releases)

## Why ShipKit

| Component | Role | Permissions |
| --- | --- | --- |
| Review | Finds issues, publishes findings as a check | Read-only, never `gh pr review` |
| Approvals | Applies the policy and publishes a check | Deterministic engine, never approves on behalf of a human |
| `/ship` | Commit, push, open PR, then watch | No approve, no merge |
| `/steward` | Resume the watch without re-running review | Same |

```text
PR diff ──> ShipKit Review (read-only model) ──> signals (JSON)
                                                    │
policy on default branch ──> evaluate.js ─────────> verdict · seats · canApprove
                                                    │
                                     check "ShipKit Approvals" ──> a HUMAN merges
```

The policy starts in `observe`: it shows what it would decide without blocking. `enforce` is opt-in. The strictest verdict wins, and seats are counted by the engine, never by the model. There is **no auto-merge**.

## Install

One line, pinned to release `v1.1.0`:

```bash
curl -fsSL https://raw.githubusercontent.com/grand-chef/shipkit/v1.1.0/install.sh | bash
```

The script downloads the release archive and its `.sha256`, verifies the hash before any write, then installs into your home. To install a specific version from a given repository:

```bash
SHIPKIT_REPO=grand-chef/shipkit bash install.sh --version 1.1.0
```

It installs:

- commands into `~/.config/opencode/commands/`: `ship.md`, `steward.md`, `init-shipkit.md` (see `commands/ship.md`);
- templates, prompt and engine into `~/.local/share/shipkit/`.

Without `--force`, no existing file is overwritten. Hash verification is mandatory before any write. Uninstall with `bash ~/.local/share/shipkit/uninstall.sh`.

## Quickstart

See [QUICKSTART.md](QUICKSTART.md) for a five-minute path: install → `/init-shipkit` → open a test PR → read the two checks. A [live example repository](https://github.com/grand-chef/shipkit-demo) has the workflows enabled.

## Prerequisites

- OpenCode v2 — official script: `curl -fsSL https://opencode.ai/v2/install | bash` (note: `https://opencode.ai` serves the website, not the script).
- Node.js ≥ 18 and `npm` for the decision engine.
- GitHub CLI `gh` ≥ 2.63, authenticated, and git ≥ 2.38.
- A `templates/shipkit.yml` policy on the default branch of the target repository.

## Review mode: free or paid

The choice belongs to each repository maintainer:

- **Free (default):** no secret required. The launcher tries the verified free models (`opencode/big-pickle`, then `opencode/hy4-flash-free`). Free-tier quota is shared and not guaranteed, so a limit publishes a **neutral** check — "review unavailable". The PR is not blocked and the approval engine stays pending.
- **Paid (optional):** set repository variable `SHIPKIT_REVIEW_MODE = paid`, variable `SHIPKIT_REVIEW_MODEL` (e.g. `opencode/gpt-6.1-sol`) and secret `OPENCODE_API_KEY` (a Console service-account key is recommended for CI). A quota hit publishes the same neutral check.

In both modes, no `SUCCESS` is emitted on error, and `ShipKit Approvals` never treats a neutral check as an approval.

## Known limits

- Automated approval never replaces a human reviewer. On fork PRs the `GITHUB_TOKEN` stays read-only, and a bot approval never counts as a human seat. Configure branch protection accordingly.
- No auto-merge: the final decision to merge stays human.
- During watch, code from the base branch can run locally with your credentials. Use watch only on repositories whose mergers you trust.
- ShipKit reproduces the separation of responsibilities of Claude Ship, not its interface.

## Release

Artifacts are built locally, with no tag and no push:

```bash
bash scripts/release.sh --out dist
shasum -a 256 dist/shipkit-1.1.0.tar.gz
bash tests/release.test.sh
```

`release.sh` produces `dist/shipkit-1.1.0.tar.gz` and its `.sha256` from a fixed file list, with a byte-identical build on macOS and Linux. The `.sha256` must be published beside the archive: the installer downloads it and refuses to install if the hash does not match. See `docs/PUBLISH.md` for the publication procedure.

## Development

```bash
npm ci && npm test
bash tests/install.test.sh
bash tests/run-model.test.sh
bash tests/release.test.sh
bash tests/publish.test.sh
```

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first: tests before code, one task per file, no approval decision outside the deterministic engine. Report vulnerabilities through [SECURITY.md](SECURITY.md), never in a public issue. Issue and PR templates live in `.github/`.
