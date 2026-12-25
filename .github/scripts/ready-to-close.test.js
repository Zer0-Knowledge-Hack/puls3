'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { LABEL, isReady, plan } = require('./ready-to-close.js');

const REPO = 'Zer0-Knowledge-Hack/puls3';
const body = (...items) => `### Acceptance criteria\n${items.join('\n')}\n\n### Tests\nN/A\n`;
const merged = { merged: true, repo: REPO };

test('every criterion checked and a merged PR of this repo: ready', () => {
  assert.equal(isReady({ body: body('- [x] A', '- [X] B'), prs: [merged], repo: REPO }).ready, true);
});

test('a criterion unchecked: not ready', () => {
  const r = isReady({ body: body('- [x] A', '- [ ] B'), prs: [merged], repo: REPO });
  assert.equal(r.ready, false);
  assert.match(r.reason, /unchecked/);
});

test('no acceptance criteria checklist: not ready', () => {
  const r = isReady({ body: '### Summary\nNo lists', prs: [merged], repo: REPO });
  assert.equal(r.ready, false);
  assert.match(r.reason, /no acceptance criteria/);
});

test('no PR references the issue: not ready', () => {
  const r = isReady({ body: body('- [x] A'), prs: [], repo: REPO });
  assert.equal(r.ready, false);
  assert.match(r.reason, /no merged pull request/);
});

test('referencing PRs not merged: not ready', () => {
  const r = isReady({ body: body('- [x] A'), prs: [{ merged: false, repo: REPO }], repo: REPO });
  assert.equal(r.ready, false);
});

test('merged PR from another repository: not ready', () => {
  const r = isReady({ body: body('- [x] A'), prs: [{ merged: true, repo: 'someone/fork' }], repo: REPO });
  assert.equal(r.ready, false);
});

test('repository match ignores case', () => {
  const r = isReady({ body: body('- [x] A'), prs: [{ merged: true, repo: REPO.toUpperCase() }], repo: REPO });
  assert.equal(r.ready, true);
});

test('checkboxes in HTML comments or outside the criteria section do not count', () => {
  const b = '### Deliverables\n- [ ] D\n\n### Acceptance criteria\n- [x] A\n<!-- - [ ] hint -->\n';
  assert.equal(isReady({ body: b, prs: [merged], repo: REPO }).ready, true);
});

test('plan: adds the label to ready issues and removes it from issues that no longer qualify', () => {
  const actions = plan(
    [
      { number: 1, body: body('- [x] A'), labels: [], prs: [merged] },
      { number: 2, body: body('- [x] A'), labels: [LABEL], prs: [merged] },
      { number: 3, body: body('- [ ] A'), labels: [LABEL], prs: [merged] },
      { number: 4, body: body('- [ ] A'), labels: [], prs: [merged] },
    ],
    REPO,
  );
  assert.deepEqual(
    actions.map(({ number, action }) => ({ number, action })),
    [
      { number: 1, action: 'add' },
      { number: 3, action: 'remove' },
    ],
  );
});

test('plan: a null body is treated as an empty issue', () => {
  assert.deepEqual(plan([{ number: 5, body: null, labels: [], prs: [merged] }], REPO), []);
});

const { REPORT_MARKER, report } = require('./ready-to-close.js');

const pr = (number, extra = {}) => ({ number, merged: true, repo: REPO, author: 'dev', body: 'Refs #1', ...extra });
const issue = (number, items, prs) => ({ number, body: body(...items), prs });

test('report: lists an issue referenced with Refs by a merged PR, with PRs, authors and unchecked count', () => {
  const text = report([issue(1, ['- [ ] A', '- [x] B'], [pr(10), pr(11, { author: 'other' })])], REPO);
  assert.match(text, /- #1: 1 of 2 criteria unchecked\. #10 \(`dev`\), #11 \(`other`\)/);
  assert.ok(text.includes(REPORT_MARKER));
  assert.doesNotMatch(text, /@dev/);
});

test('report: an issue with every criterion checked is listed to be closed', () => {
  const text = report([issue(1, ['- [x] A'], [pr(10)])], REPO);
  assert.match(text, /### Ready to close\n\n- #1: every criterion checked\. #10/);
});

test('report: a PR that only mentions the issue, or uses Refs for another one, does not list it', () => {
  for (const prBody of ['Follow-up of #1', 'Refs #2', null]) {
    assert.equal(report([issue(1, ['- [ ] A'], [pr(10, { body: prBody })])], REPO), null);
  }
});

test('report: unmerged PRs, other repositories and issues without criteria are left out', () => {
  assert.equal(report([issue(1, ['- [ ] A'], [pr(10, { merged: false })])], REPO), null);
  assert.equal(report([issue(1, ['- [ ] A'], [pr(10, { repo: 'someone/fork' })])], REPO), null);
  assert.equal(report([{ number: 1, body: 'No lists', prs: [pr(10)] }], REPO), null);
});

test('report: nothing to list is null', () => {
  assert.equal(report([], REPO), null);
});
