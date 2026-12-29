'use strict';

// Ready-to-close labeller (see CONTRIBUTING.md, "Closes vs Refs", and #483).
// An open issue whose work merged with `Refs` stays open even when every acceptance
// criterion is checked. This marks such issues with a label so a person closes them;
// it never closes, edits or comments on the issues it checks.
// Pure functions only: the workflow fetches data from GitHub and passes it in.
// Node 20+, no dependencies.

const { parseChecklist } = require('./issue-gate.js');

const LABEL = 'ready-to-close';

// input: { body: string | null, prs: [{ merged: boolean, repo: string }], repo: string }
//   prs: the pull requests that reference the issue (cross-references and sidebar links).
// output: { ready: boolean, reason: string }
function isReady({ body, prs = [], repo }) {
  const criteria = parseChecklist(body || '', 'Acceptance criteria');
  if (!criteria) return { ready: false, reason: 'no acceptance criteria checklist' };
  const open = criteria.filter((c) => !c.checked).length;
  if (open > 0) return { ready: false, reason: `${open} criteria unchecked` };
  const own = String(repo || '').toLowerCase();
  const hasMerged = prs.some((p) => p && p.merged && String(p.repo || '').toLowerCase() === own);
  if (!hasMerged) return { ready: false, reason: 'no merged pull request of this repository references it' };
  return { ready: true, reason: 'every criterion checked and a merged pull request references it' };
}

// input: [{ number, body, labels: string[], prs }], repo
// output: [{ number, action: 'add' | 'remove', reason }] for the issues whose label must change.
function plan(issues, repo) {
  const actions = [];
  for (const issue of issues || []) {
    const { ready, reason } = isReady({ body: issue.body, prs: issue.prs, repo });
    const labelled = (issue.labels || []).includes(LABEL);
    if (ready && !labelled) actions.push({ number: issue.number, action: 'add', reason });
    else if (!ready && labelled) actions.push({ number: issue.number, action: 'remove', reason });
  }
  return actions;
}

module.exports = { LABEL, isReady, plan };
