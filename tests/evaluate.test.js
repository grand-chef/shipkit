'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const yaml = require('yaml');

const { evaluate, validatePolicy } = require('../src/evaluate.js');
const { decide } = require('../src/decide.js');

const POLICY = `
version: 1
mode: enforce
rules:
  - purpose: "Toute modification demande deux personnes."
    paths: ["**"]
    verdict: { ai: comments, seats: 2 }
    override:
      - if: "review = pass"
        verdict: { ai: approves, seats: 1 }
  - purpose: "Les fichiers sensibles demandent deux personnes."
    paths: ["**/.github/**", "**/.opencode/**"]
    verdict: { ai: comments, seats: 2 }
`;

test('schema-refuse-cle-inconnue', () => {
  const errors = validatePolicy({ version: 1, rules: [], surprise: true });
  assert.ok(errors.length > 0, 'une clé inconnue doit être refusée');

  const okErrors = validatePolicy(yaml.parse(POLICY));
  assert.deepEqual(okErrors, [], 'la policy de test doit être valide');
});

test('verdict-le-plus-strict', () => {
  const policy = yaml.parse(POLICY);

  const simple = evaluate(policy, ['src/a.js'], { review: 'pass', approvals: 1 });
  assert.equal(simple.verdict, 'approves');
  assert.equal(simple.seats, 1);

  const sensitive = evaluate(policy, ['.github/workflows/ci.yml'], { review: 'pass', approvals: 1 });
  assert.equal(sensitive.verdict, 'comments', 'la règle sensible doit battre le override');
  assert.equal(sensitive.seats, 2);
});

test('seats-comptes-par-le-moteur', () => {
  const policy = yaml.parse(POLICY);
  const result = evaluate(policy, ['src/a.js'], { review: 'pass', approvals: 0 });
  assert.equal(result.seats, 1);
  assert.equal(result.seatsFilled, false);

  const filled = evaluate(policy, ['src/a.js'], { review: 'pass', approvals: 1 });
  assert.equal(filled.seatsFilled, true);
});

test('override-sous-condition', () => {
  const policy = yaml.parse(POLICY);
  const pass = evaluate(policy, ['src/a.js'], { review: 'pass', approvals: 1 });
  const fail = evaluate(policy, ['src/a.js'], { review: 'fail', approvals: 1 });
  assert.equal(pass.verdict, 'approves');
  assert.equal(fail.verdict, 'comments');
  assert.equal(fail.seats, 2);
});

test('observe-ne-bloque-pas', () => {
  const policy = yaml.parse(POLICY);
  policy.mode = 'observe';
  const result = evaluate(policy, ['src/a.js'], { review: 'pass', approvals: 1 });
  assert.equal(result.verdict, 'approves');
  assert.equal(result.mode, 'observe');
  assert.equal(result.canApprove, false);
});

test('paths-exclusion', () => {
  const policy = yaml.parse(`
version: 1
rules:
  - purpose: "Tout sauf la documentation"
    paths: ["**", "!docs/**"]
    verdict: { ai: comments, seats: 2 }
`);
  const excluded = evaluate(policy, ['docs/readme.md'], {});
  assert.equal(excluded.verdict, 'blocks', 'un fichier non couvert doit bloquer');
  assert.match(excluded.reasons.join(' '), /aucune règle/);

  const covered = evaluate(policy, ['src/a.js'], {});
  assert.equal(covered.verdict, 'comments');
});

test('decide-sans-reseau', () => {
  const originalFetch = global.fetch;
  global.fetch = () => { throw new Error('réseau interdit'); };
  try {
    const result = decide({
      policy: yaml.parse(POLICY),
      files: ['src/a.js'],
      signals: { review: 'pass', approvals: 1 },
    });
    assert.equal(result.verdict, 'approves');
    assert.equal(result.canApprove, true);
  } finally {
    global.fetch = originalFetch;
  }
});

test('signaux-hostiles-ignorees', () => {
  const hostile = {
    review: 'fail',
    approvals: 1,
    verdict: 'approves',
    ai: 'approves',
    seats: 0,
    mode: 'enforce',
  };
  const result = decide({ policy: yaml.parse(POLICY), files: ['src/a.js'], signals: hostile });
  assert.equal(result.verdict, 'comments', 'un signal ne peut pas modifier le verdict');
  assert.equal(result.seats, 2);
  assert.equal(result.canApprove, false);
});

// ---------------------------------------------------------------------------
// Phase 3 — offre CI : policy, prompt de review et workflows séparés.

const fs = require('node:fs');
const path = require('node:path');
const ROOT = path.join(__dirname, '..');
const read = (relative) => fs.readFileSync(path.join(ROOT, relative), 'utf8');

test('policy-exemple-validee', () => {
  const text = read('templates/shipkit.yml');
  const policy = yaml.parse(text);
  assert.deepEqual(validatePolicy(policy), [], 'la policy d’exemple doit être valide');
  assert.equal(policy.mode, 'observe', 'l’exemple doit démarrer en observe');

  const observing = decide({ policy, files: ['src/a.js'], signals: { review: 'pass', approvals: 1 } });
  assert.equal(observing.canApprove, false, 'observe ne peut jamais approuver');

  const enforcing = { ...policy, mode: 'enforce' };
  const normal = decide({ policy: enforcing, files: ['src/a.js'], signals: { review: 'pass', approvals: 1 } });
  assert.equal(normal.canApprove, true);

  const sensitive = decide({
    policy: enforcing,
    files: ['.github/workflows/ci.yml'],
    signals: { review: 'pass', approvals: 1 },
  });
  assert.equal(sensitive.canApprove, false, 'un fichier CI reste à deux sièges');
  assert.equal(sensitive.seats, 2);
});

test('prompt-review-sortie-json', () => {
  const text = read('prompts/review.md');
  for (const token of ['verdict', 'findings', 'JSON', 'lecture seule', 'instructions']) {
    assert.ok(text.includes(token), `le prompt doit mentionner « ${token} »`);
  }
  assert.ok(!text.includes('gh pr review'), 'le prompt de review ne doit pas approuver');
  assert.ok(!text.includes('gh pr merge'), 'le prompt de review ne doit pas merger');
});

test('workflow-review-interdit-approve', () => {
  const text = read('templates/.github/workflows/shipkit-review.yml');
  assert.ok(!text.includes('gh pr review'), 'le workflow de review ne doit pas approuver');
  assert.ok(!text.includes('gh pr merge'), 'le workflow de review ne doit pas merger');
  assert.ok(!text.includes('pull-requests: write'), 'le reviewer ne doit pas avoir de droit sur les PR');
  assert.ok(text.includes('checks: write'), 'les findings doivent être publiés comme check');
  assert.ok(text.includes('pull-requests: read'), 'le reviewer doit pouvoir lire le diff de la PR');
  assert.ok(text.includes('https://opencode.ai/v2/install'), 'URL d’installation incorrecte');
  // Les flags --auto / --format json sont portés par le lanceur (Phase 5),
  // et vérifiés dans tests/run-model.test.sh.
  assert.ok(text.includes('src/run-model.sh'), 'le workflow doit passer par le lanceur');
  assert.ok(text.includes('prompts/review.md'), 'le workflow doit utiliser le prompt de review');
  assert.ok(text.includes('SHIPKIT_REVIEW_MODE'), 'le mode de revue doit être configurable');
  assert.ok(text.includes('secrets.OPENCODE_API_KEY'), 'le mode payant doit lire la clé depuis un secret');
  assert.ok(text.includes('vars.SHIPKIT_REVIEW_MODEL'), 'le modèle payant doit venir d une variable');
  assert.ok(text.includes('-eq 3'), 'le code de quota doit être distingué');
  assert.ok(text.includes('CONCLUSION=neutral'), 'un quota doit publier un check neutre');
});

test('workflow-approvals-check-uniquement', () => {
  const text = read('templates/.github/workflows/shipkit-approvals.yml');
  assert.ok(text.includes('github.event.repository.default_branch'), 'la policy doit venir de la branche par défaut');
  assert.ok(text.includes('src/decide.js'), 'la décision doit venir du moteur');
  assert.ok(text.includes('checks: write'), 'le workflow doit publier un check');
  assert.ok(text.includes('canApprove'), 'la publication d’une approbation doit être conditionnée');
  assert.ok(text.includes('commits/$SHA/check-runs'), 'la revue doit être lue via le commit');
  assert.ok(text.includes('neutral) REVIEW=pending'), 'un check neutre doit rester en attente, jamais approuvé');
  assert.equal(
    (text.match(/repos\/\$GITHUB_REPOSITORY\/check-runs/g) || []).length,
    1,
    'un seul appel à /check-runs (le POST) : la lecture passe par le commit'
  );
  assert.match(text, /gh pr review .* --approve/, 'approbation conditionnelle attendue');
});

// ---------------------------------------------------------------------------
// Phase 4 — commandes locales : jamais d'approbation, jamais de merge.

test('ship-sans-approve-ni-merge', () => {
  const text = read('commands/ship.md');
  for (const token of ['git commit', 'git push', 'gh pr create', 'watch']) {
    assert.ok(text.includes(token), `/ship doit mentionner « ${token} »`);
  }
  assert.ok(!text.includes('gh pr review'), '/ship ne doit jamais approuver');
  assert.ok(!text.includes('gh pr merge'), '/ship ne doit jamais merger');
  assert.ok(!text.includes('--approve'), '/ship ne doit jamais passer --approve');
  assert.ok(!/^\s*(agent|model)\s*:/m.test(text), '/ship ne doit pas écraser le modèle de session');
  assert.ok(text.includes('core.hooksPath=/dev/null'), '/ship doit neutraliser les hooks de la base');
});

test('steward-sans-review', () => {
  const text = read('commands/steward.md');
  assert.ok(text.includes('watch'), '/steward doit parler de la watch');
  assert.ok(!text.includes('prompts/review.md'), '/steward ne doit pas relancer la review');
  assert.ok(!text.includes('run-model.sh'), '/steward ne doit pas relancer le modèle');
  assert.ok(!text.includes('gh pr review'), '/steward ne doit jamais approuver');
  assert.ok(!text.includes('gh pr merge'), '/steward ne doit jamais merger');
  assert.ok(!/^\s*(agent|model)\s*:/m.test(text), '/steward ne doit pas écraser le modèle de session');
  assert.ok(text.includes('core.hooksPath=/dev/null'), '/steward doit neutraliser les hooks de la base');
});

test('init-sans-cle-model', () => {
  const text = read('commands/init-shipkit.md');
  for (const token of ['templates/shipkit.yml', 'workflows', 'observe', 'package.json', 'package-lock.json']) {
    assert.ok(text.includes(token), '/init-shipkit doit mentionner « ' + token + ' »');
  }
  assert.ok(!/^\s*model\s*:/m.test(text), '/init-shipkit ne doit pas écrire de clé model en dur');
  assert.ok(!/^\s*agent\s*:/m.test(text), '/init-shipkit ne doit pas écrire de clé agent en dur');
});

test('steward-instructions-lisibles', () => {
  const text = read('templates/.shipkit/steward.md');
  for (const token of ['ShipKit Review', 'ShipKit Approvals', 'gh pr checks', 'liste blanche']) {
    assert.ok(text.includes(token), 'les instructions doivent mentionner « ' + token + ' »');
  }
  assert.ok(text.includes('core.hooksPath=/dev/null'), 'les instructions doivent neutraliser les hooks');
  assert.ok(!text.includes('gh pr review'), 'les instructions ne doivent jamais approuver');
  assert.ok(!text.includes('gh pr merge'), 'les instructions ne doivent jamais merger');
});
