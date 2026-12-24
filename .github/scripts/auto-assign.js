'use strict';

// Auto-assignment of pull requests and their issues (see CONTRIBUTING.md, 3.1).
// Pure functions only: the workflow fetches data from GitHub and passes it in.

const { parseReferences } = require('./issue-gate.js');

const MARKER = '<!-- auto-assign -->';

// Issue numbers of this repository that the pull request closes (GitHub's
// closingIssuesReferences, [{ number, repo }]) or references with `Refs`.
function linkedIssues({ body, closing = [], repo }) {
  const closes = closing.filter((c) => c.repo.toLowerCase() === repo.toLowerCase()).map((c) => Number(c.number));
  return [...new Set([...closes, ...parseReferences(body, repo).refs])];
}

function isBot({ login = '', type } = {}) {
  return type === 'Bot' || login.endsWith('[bot]');
}

// issues: { [number]: { state, assignees: string[] } | null } (null = not an issue).
// An existing assignee is never replaced.
function plan({ author, prAssignees, issues }) {
  const assign = [];
  const conflicts = [];
  for (const [key, issue] of Object.entries(issues)) {
    if (!issue || issue.state !== 'open') continue;
    const number = Number(key);
    if (issue.assignees.length === 0) assign.push(number);
    else if (!issue.assignees.some((a) => a.toLowerCase() === author.toLowerCase())) {
      conflicts.push({ number, assignees: issue.assignees });
    }
  }
  return { assignPr: prAssignees.length === 0, assign, conflicts };
}

function conflictComment(conflicts) {
  if (conflicts.length === 0) return null;
  const lines = conflicts.map((c) => `- #${c.number} is assigned to ${c.assignees.map((a) => `@${a}`).join(', ')}`);
  return (
    `${MARKER}\n### Someone else is assigned\n\n${lines.join('\n')}\n\n` +
    'Assignments were left unchanged. Coordinate with them before continuing.'
  );
}

module.exports = { MARKER, linkedIssues, isBot, plan, conflictComment };
