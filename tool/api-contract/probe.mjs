#!/usr/bin/env node
// Calls the live API with the sample requests in contract/api-contract.json
// ("probe") and checks the real responses have the fields and types the app
// needs. Works even when the site serves no openapi.json.
//
//   node tool/api-contract/probe.mjs --base https://castcasket.com
//
// Options: --base <url> (default https://castcasket.com), --contract <file>,
// --strict, --json. Exit codes as check.mjs: 0 ok, 1 breaking, 2 bad input
// (site unreachable).

import { appendFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { expandContract, loadJson, markdown } from './check.mjs';

const here = dirname(fileURLToPath(import.meta.url));

function typeOf(v) {
  if (v === null) return 'null';
  if (Array.isArray(v)) return 'array';
  if (Number.isInteger(v)) return 'integer';
  return typeof v; // string, number, boolean, object
}

/** All values at a contract path, e.g. "cast[].photo.small". */
function valuesAt(root, path) {
  let nodes = [{ v: root, present: true }];
  const segs = path.split('.');
  for (const seg of segs) {
    const isArray = seg.endsWith('[]');
    const name = isArray ? seg.slice(0, -2) : seg;
    const next = [];
    for (const n of nodes) {
      if (!n.present || n.v === null || typeof n.v !== 'object' || Array.isArray(n.v)) continue;
      const present = Object.prototype.hasOwnProperty.call(n.v, name);
      const v = n.v[name];
      if (isArray) {
        if (Array.isArray(v)) v.forEach((x) => next.push({ v: x, present: true }));
        else next.push({ v, present, notArray: present && v !== null });
      } else {
        next.push({ v, present });
      }
    }
    nodes = next;
  }
  return nodes;
}

export function checkResponse(op, body, add) {
  for (const [field, expect] of Object.entries(op.response)) {
    const optional = expect.endsWith('?');
    const types = expect.replace(/\?$/, '').split('|');
    const level = optional ? 'warning' : 'error';
    const parent = field.includes('.') ? field.slice(0, field.lastIndexOf('.')) : null;
    const vals = valuesAt(body, field);
    if (vals.length === 0) continue; // parent absent/null/empty: reported there
    if (vals.some((n) => n.notArray)) {
      add(level, op, `"${field.split('[]')[0]}" is not an array.`);
      continue;
    }
    const missing = vals.filter((n) => !n.present).length;
    // Children of an optional object only matter when the object is there.
    if (missing && !optional) {
      add('error', op, `Response field "${field}" is missing${missing < vals.length ? ` in ${missing} of ${vals.length} items` : ''}.`);
      continue;
    }
    const nulls = vals.filter((n) => n.present && n.v === null).length;
    if (nulls && !optional && !parent?.endsWith('[]') && types[0] !== 'object') {
      add('warning', op, `Response field "${field}" is null${vals.length > 1 ? ` in ${nulls} of ${vals.length} items` : ''}.`);
    }
    const wrong = vals.filter((n) => {
      if (!n.present || n.v === null) return false;
      const t = typeOf(n.v);
      return !types.some((e) => e === t || (e === 'number' && t === 'integer') || (e === 'integer' && t === 'number'));
    });
    if (wrong.length) {
      add(level, op, `Response field "${field}" is ${typeOf(wrong[0].v)}, app expects ${types.join('|')}.`);
    }
    const known = op.enums?.[field];
    if (known) {
      const extra = [...new Set(vals.filter((n) => typeof n.v === 'string' && !known.includes(n.v)).map((n) => n.v))];
      if (extra.length) add('warning', op, `Field "${field}" has values the app does not know: ${extra.join(', ')}.`);
    }
  }
}

export async function probe(base, rawContract, fetchImpl = fetch) {
  const contract = expandContract(rawContract);
  const findings = [];
  const add = (level, op, message) =>
    findings.push({ level, operation: op.id, feature: op.feature, endpoint: `${op.method} ${op.probe ?? op.path}`, message });
  let reached = 0;
  for (const op of contract.operations) {
    if (!op.probe) continue;
    const url = new URL(op.probe, base).toString();
    let res;
    try {
      res = await fetchImpl(url, { headers: { accept: 'application/json', 'user-agent': 'castcasket-mobile-api-watch' } });
    } catch (e) {
      add('info', op, `Request failed: ${e.message}`);
      continue;
    }
    reached++;
    if (res.status === 429) {
      add('info', op, 'Rate limited (429); not checked.');
      continue;
    }
    if (res.status === 404 || res.status === 405 || res.status === 410) {
      add('error', op, `Endpoint returned HTTP ${res.status}.`);
      continue;
    }
    if (!res.ok) {
      add('warning', op, `Endpoint returned HTTP ${res.status}; not checked.`);
      continue;
    }
    let body;
    try {
      body = await res.json();
    } catch {
      add('error', op, 'Response is not JSON.');
      continue;
    }
    checkResponse(op, body, add);
  }
  if (reached === 0) throw new Error(`Could not reach ${base}`);
  const errors = findings.filter((f) => f.level === 'error');
  const warnings = findings.filter((f) => f.level === 'warning');
  const uniq = (xs) => [...new Set(xs)].sort();
  return {
    ok: errors.length === 0,
    contractVersion: contract.contractVersion,
    source: `Live responses from ${base} · contract v${contract.contractVersion}`,
    brokenFeatures: uniq(errors.map((f) => f.feature)),
    degradedFeatures: uniq(warnings.map((f) => f.feature)).filter((f) => !errors.some((e) => e.feature === f)),
    findings,
  };
}

async function main(argv) {
  const args = { base: 'https://castcasket.com', contract: resolve(here, '../../contract/api-contract.json'), strict: false, json: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--base') args.base = argv[++i];
    else if (a === '--contract') args.contract = argv[++i];
    else if (a === '--strict') args.strict = true;
    else if (a === '--json') args.json = true;
    else {
      console.error(`Unknown argument: ${a}`);
      return 2;
    }
  }
  let report;
  try {
    report = await probe(args.base, await loadJson(args.contract));
  } catch (e) {
    console.error(`api-contract probe: ${e.message}`);
    return 2;
  }
  const md = markdown(report, args.strict, 'Live API vs mobile app');
  if (process.env.GITHUB_STEP_SUMMARY) await appendFile(process.env.GITHUB_STEP_SUMMARY, md.text);
  console.log(args.json ? JSON.stringify({ ...report, failed: md.failed }, null, 2) : md.text);
  if (process.env.GITHUB_ACTIONS) {
    for (const f of report.findings) {
      const l = f.level === 'error' ? 'error' : f.level === 'warning' ? 'warning' : 'notice';
      console.log(`::${l} title=Live API (${f.feature})::${f.endpoint}: ${f.message}`);
    }
  }
  return md.failed ? 1 : 0;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main(process.argv.slice(2)).then((code) => process.exit(code));
}
