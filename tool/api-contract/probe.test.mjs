// Run: node --test 'tool/api-contract/*.test.mjs'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { probe } from './probe.mjs';

const contract = JSON.parse(readFileSync(new URL('../../contract/api-contract.json', import.meta.url), 'utf8'));
// The example response from the website's own OpenAPI spec (GET /api/v1/movie/{id}).
const movie = JSON.parse(readFileSync(new URL('./fixtures/movie.json', import.meta.url), 'utf8'));

// Only probe the movie endpoint in these tests.
const movieOnly = {
  ...contract,
  operations: contract.operations.filter((o) => o.id === 'movie'),
};

const respond = (status, body) => async () => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => (typeof body === 'function' ? body() : body),
});

const errors = (r) => r.findings.filter((f) => f.level === 'error');

test('the website\'s own example movie response passes', async () => {
  const r = await probe('https://example.test', movieOnly, respond(200, movie));
  assert.deepEqual(errors(r), []);
  assert.equal(r.ok, true);
});

test('a missing required field in the live response is an error', async () => {
  const body = structuredClone(movie);
  for (const c of body.cast) delete c.name;
  const r = await probe('https://example.test', movieOnly, respond(200, body));
  assert.match(errors(r)[0].message, /"cast\[\]\.name" is missing/);
});

test('a type change in the live response is an error', async () => {
  const body = structuredClone(movie);
  body.id = String(body.id);
  const r = await probe('https://example.test', movieOnly, respond(200, body));
  assert.match(errors(r)[0].message, /"id" is string/);
});

test('a missing optional object does not flag its children', async () => {
  const body = structuredClone(movie);
  for (const c of body.cast) c.photo = null;
  const r = await probe('https://example.test', movieOnly, respond(200, body));
  assert.deepEqual(errors(r), []);
});

test('a removed endpoint (404) is an error', async () => {
  const r = await probe('https://example.test', movieOnly, respond(404, {}));
  assert.deepEqual(r.brokenFeatures, ['title']);
});

test('rate limiting is not a failure', async () => {
  const r = await probe('https://example.test', movieOnly, respond(429, {}));
  assert.equal(r.ok, true);
});

test('an unreachable site throws instead of passing', async () => {
  await assert.rejects(
    probe('https://example.test', movieOnly, async () => {
      throw new Error('ECONNREFUSED');
    }),
  );
});
