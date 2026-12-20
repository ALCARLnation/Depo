// Run from repository root. No Rails boot, credentials or remote queries.
import { readFileSync, statSync } from 'node:fs'
import { dirname, resolve } from 'node:path'
import assert from 'node:assert/strict'

const read = path => readFileSync(path, 'utf8')
const road = read('docs/ROADMAP.md')
const state = read('docs/STATE.md')
const statuses = new Set(['Planned', 'In progress', 'Implemented on branch',
  'Awaiting review', 'Merged', 'Acceptance pending', 'Accepted', 'Blocked', 'Deferred'])
const rows = new Map()
const lines = road.split('\n').filter(line => line.trim().startsWith('|'))
for (const line of lines) {
  if (line.startsWith('|ID|') || /^\|[-|]+$/.test(line)) continue
  const cells = line.split('|').slice(1, -1).map(x => x.trim())
  assert(cells.length === 9 && cells.every(Boolean), 'Incomplete row ' + line)
  const [id, , status, parent, , , , , evidence] = cells
  assert(/^M\d+(?:\.\d+)?$/.test(id) && !rows.has(id), 'Invalid or duplicate ' + id)
  assert(statuses.has(status), 'Invalid status for ' + id)
  rows.set(id, {status, parent})
  if (status === 'Accepted') {
    const file = evidence.match(/^\[[^\]]+\]\((evidence\/[\w.-]+\.md)\)$/)?.[1]
    assert(file, 'Missing evidence link for ' + id)
    const record = read('docs/' + file)
    assert(record.split('\n').includes('Milestone: ' + id), 'Wrong evidence for ' + id)
    for (const field of [/^Date: \d{4}-\d\d-\d\d$/m, /^Commit: [a-f0-9]{40}$/m,
      /^PR: #[1-9]\d*$/m, /^CI: https:\/\/github\.com\/ALCARLnation\/Depo\/actions\/runs\/\d+$/m,
      /^Level: [B-E]$/m, /^Result: Pass$/m, /^Approved by: \S.+$/m]) {
      assert(field.test(record), id + ' missing ' + field)
    }
  }
}
const ids = [...rows.keys()]
for (const [id] of rows) {
  const seen = new Set()
  for (let key = id; key !== '-'; key = rows.get(key).parent) {
    assert(rows.has(key), 'Unknown prerequisite ' + key)
    assert(!seen.has(key), 'Dependency cycle at ' + key)
    seen.add(key)
  }
}
ids.forEach((id, i) => assert.equal(rows.get(id).parent, ids[i - 1] ?? '-', 'Sequence ' + id))
// Intentional scope changes must update the approved sequence in review.
const approved = Array.from({length: 6}, (_, i) => 'M' + i)
for (const [phase, count] of [10, 8, 6, 6, 7, 7].entries()) {
  for (let n = 0; n < count; n++) approved.push('M' + (phase + 6) + '.' + n)
}
assert.deepEqual(ids, approved, 'Approved milestone sequence changed')
const current = state.match(/^Current: (\S+) \| /m)?.[1]
assert(rows.has(current), 'Unknown current milestone')
const next = ids[ids.indexOf(current) + 1]
for (const [label, id] of [['Current', current], ['Next', next]]) {
  const matches = state.split('\n').filter(line => line.startsWith(label + ':'))
  assert.deepEqual(matches, [label + ': ' + (id ? id + ' | ' + rows.get(id).status : 'None')])
}
const docs = ['VISION', 'ARCHITECTURE', 'STATE', 'DECISIONS', 'SECURITY', 'ACCEPTANCE',
  'TECHNICAL_DEBT', 'M6']
for (const name of docs) assert(road.includes('](' + name + '.md)'), 'Missing link ' + name)
for (const file of ['AGENTS.md', 'docs/ROADMAP.md', 'docs/STATE.md', 'docs/M6.md',
  'docs/ACCEPTANCE.md', 'docs/SECURITY.md', 'docs/TECHNICAL_DEBT.md', 'docs/CHANGELOG.md']) {
  const body = read(file)
  for (const [id] of body.replaceAll("M6.md", "").matchAll(/\bM\d+(?:\.\d+)?\b/g)) {
    assert(rows.has(id), file + ' references unknown ' + id)
  }
  for (const [, link] of body.matchAll(/\]\(([^)#]+\.md)(?:#[^)]*)?\)/g)) {
    if (!link.includes('://')) assert(statSync(resolve(dirname(file), link)).isFile(), link)
  }
}
console.log('Validated ' + rows.size + ' milestones and handoff for ' + current)
