'use strict';

// Ready-to-close labeller (see CONTRIBUTING.md, "Closes vs Refs", and #483).
// An open issue whose work merged with `Refs` stays open even when every acceptance
// criterion is checked. This marks such issues with a label so a person closes them;
// it never closes, edits or comments on the issues it lists. `report` builds the body of
// the weekly issue that lists merged work whose issue is still open (#612).
// Pure functions only: the workflow fetches data from GitHub and passes it in.
// Node 20+, no dependencies.

const { parseChecklist, parseReferences } = require('./issue-gate.js');

const LABEL = 'ready-to-close';
// Identifies the weekly report issue, so the next run can close it.
const REPORT_MARKER = '<!-- open-merged-work-report -->';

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

// input: [{ number, body, prs: [{ number, merged, repo, author, body }] }], repo
// output: the report body, or null when there is nothing to list. Only a merged pull
// request of this repository that says `Refs #N` counts: a plain mention does not.
// Authors are written as code so the report notifies nobody.
function report(issues, repo) {
  const own = String(repo || '').toLowerCase();
  const ready = [];
  const unchecked = [];
  for (const issue of issues || []) {
    const criteria = parseChecklist(issue.body || '', 'Acceptance criteria');
    if (!criteria) continue;
    const prs = (issue.prs || []).filter(
      (p) =>
        p.merged &&
        String(p.repo || '').toLowerCase() === own &&
        parseReferences(p.body, repo).refs.includes(issue.number),
    );
    if (prs.length === 0) continue;
    const links = prs.map((p) => `#${p.number} (\`${p.author}\`)`).join(', ');
    const open = criteria.filter((c) => !c.checked).length;
    if (open === 0) ready.push(`- #${issue.number}: every criterion checked. ${links}`);
    else unchecked.push(`- #${issue.number}: ${open} of ${criteria.length} criteria unchecked. ${links}`);
  }
  if (ready.length + unchecked.length === 0) return null;
  const parts = [
    REPORT_MARKER,
    'Open issues whose work already merged with `Refs`. Close the finished ones, and ask the author about the rest.',
  ];
  if (ready.length) parts.push('### Ready to close', ready.join('\n'));
  if (unchecked.length) parts.push('### Criteria still unchecked', unchecked.join('\n'));
  return parts.join('\n\n');
}

module.exports = { LABEL, REPORT_MARKER, isReady, plan, report };
