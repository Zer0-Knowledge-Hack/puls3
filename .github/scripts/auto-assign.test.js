'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { MARKER, linkedIssues, isBot, plan, conflictComment } = require('./auto-assign.js');

const repo = 'owner/name';
const open = (assignees = []) => ({ state: 'open', assignees });

test('links issues the pull request closes or references in this repository', () => {
  const closing = [
    { number: 1, repo },
    { number: 9, repo: 'other/repo' },
  ];
  assert.deepEqual(linkedIssues({ body: 'Refs #2\nRefs other/repo#3\nRefs #1', closing, repo }), [1, 2]);
});

test('assigns the author to the pull request and to every unassigned open issue', () => {
  const result = plan({ author: 'ana', prAssignees: [], issues: { 1: open(), 2: open() } });
  assert.deepEqual(result, { assignPr: true, assign: [1, 2], conflicts: [] });
});

test('never touches an existing assignee', () => {
  const result = plan({ author: 'ana', prAssignees: ['bob'], issues: { 1: open(['bob', 'eve']) } });
  assert.deepEqual(result, {
    assignPr: false,
    assign: [],
    conflicts: [{ number: 1, assignees: ['bob', 'eve'] }],
  });
});

test('an issue already assigned to the author is not a conflict', () => {
  const result = plan({ author: 'Ana', prAssignees: [], issues: { 1: open(['ana', 'bob']) } });
  assert.deepEqual(result.assign, []);
  assert.deepEqual(result.conflicts, []);
});

test('ignores closed issues and references that are not issues', () => {
  const result = plan({
    author: 'ana',
    prAssignees: [],
    issues: { 1: { state: 'closed', assignees: [] }, 2: null },
  });
  assert.deepEqual(result.assign, []);
  assert.deepEqual(result.conflicts, []);
});

test('recognises bot authors', () => {
  assert.equal(isBot({ login: 'dependabot[bot]', type: 'Bot' }), true);
  assert.equal(isBot({ login: 'renovate[bot]' }), true);
  assert.equal(isBot({ login: 'ana', type: 'User' }), false);
});

test('writes one marked comment naming each conflicting issue and its assignees', () => {
  assert.equal(conflictComment([]), null);
  const body = conflictComment([{ number: 1, assignees: ['bob', 'eve'] }]);
  assert.ok(body.startsWith(MARKER));
  assert.match(body, /#1 is assigned to @bob, @eve/);
});
