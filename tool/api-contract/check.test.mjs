// Run: node --test tool/api-contract/
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { check, expandContract } from './check.mjs';

const contract = JSON.parse(
  readFileSync(new URL('../../contract/api-contract.json', import.meta.url), 'utf8'),
);

/** Builds an OpenAPI spec that satisfies the contract exactly. */
function specFromContract({ prefix = '' } = {}) {
  const paths = {};
  const expanded = expandContract(contract);
  for (const op of expanded.operations) {
    if (op.external) continue;
    const root = { type: 'object', properties: {} };
    for (const [field, expect] of Object.entries(op.response)) {
      const types = expect.replace(/\?$/, '').split('|');
      let node = root;
      const segs = field.split('.');
      segs.forEach((seg, i) => {
        const isArray = seg.endsWith('[]');
        const name = isArray ? seg.slice(0, -2) : seg;
        node.properties ??= {};
        node.properties[name] ??= {};
        let target = node.properties[name];
        if (isArray) {
          target.type = 'array';
          target.items ??= { type: 'object', properties: {} };
          target = target.items;
        } else if (i === segs.length - 1) {
          if (types.length > 1) target.type = types;
          else target.type = types[0];
          if (types[0] === 'array') target.items ??= { type: 'string' };
          const known = op.enums?.[field];
          if (known) target.enum = [...known];
        } else {
          target.type = 'object';
        }
        node = target;
      });
    }
    const path = op.path.slice(prefix.length);
    const params = (path.match(/\{(\w+)\}/g) ?? []).map((m) => ({
      name: m.slice(1, -1),
      in: 'path',
      required: true,
      schema: op.pathParams?.[m.slice(1, -1)]
        ? { type: 'string', enum: [...op.pathParams[m.slice(1, -1)]] }
        : { type: 'string' },
    }));
    for (const q of op.query ?? []) params.push({ name: q, in: 'query', schema: { type: 'string' } });
    paths[path] ??= {};
    const existing = paths[path][op.method.toLowerCase()];
    if (existing) {
      // Same endpoint with two item shapes (lists): describe as oneOf.
      const a = existing.responses['200'].content['application/json'].schema;
      const merged = structuredClone(a);
      merged.properties.items = {
        type: 'array',
        items: { oneOf: [a.properties.items.items, root.properties.items.items] },
      };
      existing.responses['200'].content['application/json'].schema = merged;
      continue;
    }
    paths[path][op.method.toLowerCase()] = {
      parameters: params,
      responses: { 200: { content: { 'application/json': { schema: root } } } },
    };
  }
  return {
    openapi: '3.1.0',
    info: { title: 'test', version: '1.0.0' },
    servers: prefix ? [{ url: `https://castcasket.com${prefix}` }] : [],
    paths,
  };
}

const errors = (r) => r.findings.filter((f) => f.level === 'error');
const warnings = (r) => r.findings.filter((f) => f.level === 'warning');
const props = (spec, path, method = 'get') =>
  spec.paths[path][method].responses['200'].content['application/json'].schema.properties;

test('a spec built from the contract passes', () => {
  const r = check(specFromContract(), contract);
  assert.deepEqual(errors(r), []);
  assert.deepEqual(warnings(r), []);
  assert.equal(r.ok, true);
});

test('paths relative to a /api/v1 server URL are matched', () => {
  const spec = specFromContract({ prefix: '/api/v1' });
  assert.ok(spec.paths['/search']);
  const r = check(spec, contract);
  assert.deepEqual(errors(r), []);
});

test('a removed endpoint breaks its feature', () => {
  const spec = specFromContract();
  delete spec.paths['/api/v1/person/{id}'];
  const r = check(spec, contract);
  assert.equal(r.ok, false);
  assert.deepEqual(r.brokenFeatures, ['person']);
});

test('renamed path parameters still match', () => {
  const spec = specFromContract();
  spec.paths['/api/v1/person/{personId}'] = spec.paths['/api/v1/person/{id}'];
  delete spec.paths['/api/v1/person/{id}'];
  assert.equal(check(spec, contract).ok, true);
});

test('removing a required field is an error, an optional one a warning', () => {
  const spec = specFromContract();
  const p = props(spec, '/api/v1/person/{id}');
  delete p.name;
  delete p.biography;
  const r = check(spec, contract);
  assert.match(errors(r)[0].message, /"name" is gone/);
  assert.ok(warnings(r).some((w) => /"biography" is gone/.test(w.message)));
});

test('a missing parent is reported once, not for every child', () => {
  const spec = specFromContract();
  delete props(spec, '/api/v1/search').results;
  const r = check(spec, contract);
  assert.equal(errors(r).length, 1);
});

test('a type change is an error', () => {
  const spec = specFromContract();
  props(spec, '/api/v1/search').results.items.properties.id.type = 'string';
  const r = check(spec, contract);
  assert.match(errors(r)[0].message, /changed type/);
});

test('integer and number are interchangeable', () => {
  const spec = specFromContract();
  props(spec, '/api/v1/search').results.items.properties.id.type = 'number';
  assert.equal(check(spec, contract).ok, true);
});

test('nullable fields are fine', () => {
  const spec = specFromContract();
  props(spec, '/api/v1/search').results.items.properties.poster.type = ['string', 'null'];
  assert.equal(check(spec, contract).ok, true);
});

test('$ref and allOf are followed', () => {
  const spec = specFromContract();
  const schema = spec.paths['/api/v1/movie/{id}'].get.responses['200'].content['application/json'].schema;
  const { stats, ...rest } = schema.properties;
  spec.components = { schemas: { Stats: stats, Base: { type: 'object', properties: rest } } };
  spec.paths['/api/v1/movie/{id}'].get.responses['200'].content['application/json'].schema = {
    allOf: [{ $ref: '#/components/schemas/Base' }, { type: 'object', properties: { stats: { $ref: '#/components/schemas/Stats' } } }],
  };
  assert.deepEqual(errors(check(spec, contract)), []);
});

test('a new required query parameter is an error', () => {
  const spec = specFromContract();
  spec.paths['/api/v1/search'].get.parameters.push({ name: 'lang', in: 'query', required: true });
  const r = check(spec, contract);
  assert.match(errors(r)[0].message, /required query parameter "lang"/);
});

test('dropping a list name the app uses is an error', () => {
  const spec = specFromContract();
  const p = spec.paths['/api/v1/lists/{name}'].get.parameters.find((x) => x.name === 'name');
  p.schema.enum = p.schema.enum.filter((v) => v !== 'most-gone');
  const r = check(spec, contract);
  assert.match(errors(r)[0].message, /most-gone/);
});

test('new enum values are a warning', () => {
  const spec = specFromContract();
  props(spec, '/api/v1/person/{id}').status.enum.push('missing');
  const r = check(spec, contract);
  assert.equal(r.ok, true);
  assert.match(warnings(r)[0].message, /missing/);
});

test('a method change on an existing path is an error', () => {
  const spec = specFromContract();
  const item = spec.paths['/api/v1/search'];
  item.post = item.get;
  delete item.get;
  assert.match(errors(check(spec, contract))[0].message, /no longer accepts GET/);
});

test('Better Auth endpoints outside the spec are skipped, not failed', () => {
  const r = check(specFromContract(), contract);
  const auth = r.findings.filter((f) => f.feature === 'auth');
  assert.ok(auth.length > 0);
  assert.ok(auth.every((f) => f.level === 'info'));
});

test('free-form objects are noted, not failed', () => {
  const spec = specFromContract();
  props(spec, '/api/v1/person/{id}').photo = { type: 'object' };
  const r = check(spec, contract);
  assert.equal(r.ok, true);
  assert.ok(r.findings.some((f) => f.level === 'info' && /photo/.test(f.message)));
});

test('the app is compatible with the pinned website spec it was built against', () => {
  // contract/openapi.snapshot.json: publicSpec() from mrpatg/cast-casket.
  // Refresh it with scripts/dump-openapi.mjs in the website repo when the app adopts a newer API.
  const snapshot = JSON.parse(
    readFileSync(new URL('../../contract/openapi.snapshot.json', import.meta.url), 'utf8'),
  );
  const r = check(snapshot, contract);
  assert.deepEqual(errors(r), []);
});
