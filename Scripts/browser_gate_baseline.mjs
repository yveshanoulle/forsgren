// canon: browser_gate_baseline v28 (a module of the browser gate's engine, copied byte for byte with Scripts/browser_gate.mjs)
//
// The closed-format files of the browser gate's engine and what is judged
// against them: the exceptions, the variants and the baseline are read here,
// row by row, with every refusal an exit 2 (die), and the rows that matched
// nothing are named at the end (the stale rows). The formats are described in
// the header of Scripts/browser_gate.mjs. No side effect on import.

import fs from 'node:fs';
import { die, SIDEWAYS_VIEWPORTS, sizeOf } from './browser_gate_basics.mjs';

// The baseline's keys, one place each: what a finding is matched on.
export const axeKey = (variant, page, rule, selector) => `axe|${variant}|${page}|${rule}|${selector}`;
export const clsKey = (variant, page) => `${variant}|${page}`;
export const sidewaysKey = (variant, page, viewport, what) => `sideways|${variant}|${page}|${viewport}|${what}`;
export const keyboardKey = (variant, page, selector) => `keyboard|${variant}|${page}|${selector}`;

// The rows of a closed-format file: every line that is not blank and not a
// comment, as { at, fields }, `at` naming the file and line for a refusal and
// the fields split on `|` and trimmed. A missing file is refused.
function rowsOf(file, what) {
  if (!fs.existsSync(file)) die(`${what} file not found: ${file}`);
  const rows = [];
  for (const [index, line] of fs.readFileSync(file, 'utf8').split('\n').entries()) {
    if (line.trim() !== '' && !line.startsWith('#')) rows.push({ at: `${file} line ${index + 1}`, fields: line.split('|').map((field) => field.trim()) });
  }
  return rows;
}

// Exceptions: `resource|reason` and `external|<url prefix>|reason`, one per
// line; comments and blanks skipped.
export function readExceptions(file) {
  const exceptions = { resources: new Map(), externals: new Map() };
  for (const { at, fields } of rowsOf(file, 'exceptions')) {
    if (fields[0] === 'external') {
      readExternalRow(at, fields, exceptions.externals);
    } else {
      readResourceRow(at, fields, exceptions.resources);
    }
  }
  return exceptions;
}

// One `external|<url prefix>|reason` row.
function readExternalRow(at, fields, externals) {
  if (fields.length !== 3) die(`${at}: an external row is external|<url prefix>|reason`);
  const [, prefix, reason] = fields;
  if (!/^https?:\/\/./.test(prefix)) die(`${at}: the external prefix must start with http:// or https://`);
  if (reason === '') die(`${at}: ${prefix} has no reason; an exception names its reason`);
  if (externals.has(prefix)) die(`${at}: ${prefix} is listed twice`);
  externals.set(prefix, { reason, used: false });
}

// One `resource|reason` row.
function readResourceRow(at, fields, resources) {
  if (fields.length !== 2) die(`${at}: a row is resource|reason or external|<url prefix>|reason`);
  const [resource, reason] = fields;
  if (!resource.startsWith('/')) die(`${at}: the resource must be a path starting with /`);
  if (reason === '') die(`${at}: ${resource} has no reason; an exception names its reason`);
  resources.set(resource, { reason, used: false });
}

// The variants: `name|how to apply`, one per line; comments and blanks skipped.
// How: scheme:light, scheme:dark or attr:<attribute>=<value>.
export function readVariants(file) {
  const variants = new Map();
  for (const { at, fields } of rowsOf(file, 'variants')) {
    const variant = variantOf(at, fields, variants);
    variants.set(variant.name, variant);
  }
  if (variants.size === 0) die(`${file} lists no variant: nothing to check is not clean`);
  return variants;
}

// One variants row: { name, how, scheme, attr }, or exit 2.
function variantOf(at, fields, variants) {
  if (fields.length !== 2) die(`${at}: a row is name|how to apply`);
  const [name, how] = fields;
  if (!/^[a-z][a-z0-9-]*$/.test(name)) die(`${at}: the variant name is lower-case letters, digits and dashes`);
  if (variants.has(name)) die(`${at}: variant ${name} is listed twice`);
  const look = lookOf(how);
  if (!look) die(`${at}: ${name}: unknown how to apply '${how}' (scheme:light, scheme:dark or attr:<attribute>=<value>)`);
  return { name, how, ...look };
}

// What a variant's how to apply sets: the colour scheme emulated and the
// attribute set on <html> (null for none); undefined for an unknown how.
const SCHEME_LOOKS = {
  'scheme:light': { scheme: 'light', attr: null },
  'scheme:dark': { scheme: 'dark', attr: null },
};
function lookOf(how) {
  if (Object.hasOwn(SCHEME_LOOKS, how)) return SCHEME_LOOKS[how];
  const attribute = /^attr:([A-Za-z][A-Za-z0-9_-]*)=([A-Za-z0-9_-]+)$/.exec(how);
  return attribute ? { scheme: 'light', attr: { name: attribute[1], value: attribute[2] } } : undefined;
}

// The baseline: `axe|<variant>|<page>|<rule>|<selector>|reason`,
// `cls|<variant>|<page>|<value>|reason`, the sideways rows and the keyboard
// rows. A selector may contain `|`; the reason may not. Every row names a
// variant of the variants file.
export function readBaseline(file, variants) {
  const rows = { axeRows: new Map(), clsRows: new Map(), sidewaysRows: new Map(), keyboardRows: new Map() };
  const knownVariant = (at, variant) => {
    if (!variants.has(variant)) die(`${at}: '${variant}' is not a variant of the variants file (a row starts with its variant)`);
  };
  for (const { at, fields } of rowsOf(file, 'baseline')) {
    readBaselineRow({ at, fields, knownVariant }, rows);
  }
  return rows;
}

// The rows that name a selector: what differs between an axe row and a
// keyboard row (v24) is the fields between the page and the selector (`extra`)
// and the key.
const AXE_ROW = { kind: 'axe', extra: ['rule'], key: axeKey };
const KEYBOARD_ROW = { kind: 'keyboard', extra: [], key: keyboardKey };

// The reader of each row kind, the rows it fills and, for the rows that name a
// selector, their shape.
const ROW_READERS = {
  axe: { read: readSelectorRow, rows: 'axeRows', shape: AXE_ROW },
  cls: { read: readClsRow, rows: 'clsRows' },
  sideways: { read: readSidewaysRow, rows: 'sidewaysRows' },
  keyboard: { read: readSelectorRow, rows: 'keyboardRows', shape: KEYBOARD_ROW },
};

// Hands one baseline line to the reader of its kind.
function readBaselineRow(context, rows) {
  if (!Object.hasOwn(ROW_READERS, context.fields[0])) die(`${context.at}: unknown row kind (axe, cls, sideways or keyboard)`);
  const reader = ROW_READERS[context.fields[0]];
  reader.read(context, rows[reader.rows], reader.shape);
}

// The pieces of a row that names a selector, or exit 2 when it has too few fields.
function splitSelectorRow({ at, fields }, { kind, extra }) {
  const names = extra.map((name) => `<${name}>`);
  const template = `${kind}|<variant>|<page>|${[...names, '<selector>'].join('|')}|reason`;
  if (fields.length < 5 + extra.length) die(`${at}: a row is ${template}`);
  const [, variant, page, ...rest] = fields;
  const selector = rest.slice(extra.length, -1).join('|');
  return { variant, page, given: rest.slice(0, extra.length), selector, reason: fields[fields.length - 1], template };
}

// A selector row whose page, fields or reason are not usable is exit 2.
function checkSelectorRow(at, row) {
  const { variant, page, given, selector, reason, template } = row;
  if (!page.startsWith('/') || [...given, selector].includes('')) die(`${at}: a row is ${template}, the page starting with /`);
  if (reason === '') die(`${at}: ${[variant, page, ...given, selector].join(' ')} has no reason; a baseline row names its reason`);
}

// One axe or keyboard row, read into rows.
function readSelectorRow(context, rows, shape) {
  const row = splitSelectorRow(context, shape);
  context.knownVariant(context.at, row.variant);
  checkSelectorRow(context.at, row);
  const key = shape.key(row.variant, row.page, ...row.given, row.selector);
  if (rows.has(key)) die(`${context.at}: ${key} is listed twice`);
  rows.set(key, { key, reason: row.reason, seen: false });
}

// A cls row whose page, value or reason is not usable is exit 2.
function checkClsRow(at, { variant, page, text, reason }) {
  if (!page.startsWith('/')) die(`${at}: the page must start with /`);
  if (!(/^[0-9]+(\.[0-9]+)?([eE]-?[0-9]+)?$/.test(text) && Number(text) > 0)) die(`${at}: ${page} CLS value must be a positive number`);
  if (reason === '') die(`${at}: ${variant} ${page} CLS has no reason; a baseline row names its reason`);
}

// One `cls|<variant>|<page>|<value>|reason` row.
function readClsRow({ at, fields, knownVariant }, rows) {
  if (fields.length !== 5) die(`${at}: a row is cls|<variant>|<page>|<value>|reason`);
  const [, variant, page, text, reason] = fields;
  knownVariant(at, variant);
  checkClsRow(at, { variant, page, text, reason });
  const key = clsKey(variant, page);
  if (rows.has(key)) die(`${at}: ${variant} ${page} CLS is listed twice`);
  rows.set(key, { variant, page, text, value: Number(text), reason, seen: false });
}

// A sideways row whose page, viewport, what, overflow or reason is not usable is exit 2.
function checkSidewaysRow(at, { variant, page, viewport, what, text, reason }) {
  if (!page.startsWith('/')) die(`${at}: the page must start with /`);
  if (!SIDEWAYS_VIEWPORTS.some((known) => sizeOf(known) === viewport)) {
    die(`${at}: '${viewport}' is not a viewport the gate measures (${SIDEWAYS_VIEWPORTS.map(sizeOf).join(', ')})`);
  }
  if (what === '') die(`${at}: a sideways row names what scrolls (the page, or table N)`);
  if (!/^[1-9][0-9]*$/.test(text)) die(`${at}: ${page} ${viewport} ${what}: the overflow must be a positive whole number of pixels`);
  if (reason === '') die(`${at}: ${variant} ${page} ${viewport} ${what} has no reason; a baseline row names its reason`);
}

// One `sideways|<variant>|<page>|<viewport>|<what>|<px>|reason` row (v3).
function readSidewaysRow({ at, fields, knownVariant }, rows) {
  if (fields.length !== 7) die(`${at}: a row is sideways|<variant>|<page>|<viewport>|<what>|<px>|reason`);
  const [, variant, page, viewport, what, text, reason] = fields;
  knownVariant(at, variant);
  checkSidewaysRow(at, { variant, page, viewport, what, text, reason });
  const key = sidewaysKey(variant, page, viewport, what);
  if (rows.has(key)) die(`${at}: ${key} is listed twice`);
  rows.set(key, { key, text, px: Number(text), reason, seen: false });
}

// Exception rows that matched nothing: every row must match something.
export function staleExceptions(exceptions) {
  const unused = (rows) => [...rows].filter(([, row]) => !row.used);
  return [
    ...unused(exceptions.resources).map(([resource, row]) => `FAIL: exception ${resource} matched nothing (${row.reason}); remove it`),
    ...unused(exceptions.externals).map(([prefix, row]) => `FAIL: stale external exception: ${prefix} was requested by no page (${row.reason}); remove it`),
  ];
}

// Baseline rows whose finding is gone: the baseline only shrinks. Each kind of
// row names itself and says what is no longer there.
export function staleBaselineRows(baseline) {
  const unseen = (rows, gone) => [...rows.values()].filter((row) => !row.seen).map((row) => `FAIL: stale baseline row: ${gone(row)}; remove it`);
  return [
    ...unseen(baseline.axeRows, (row) => `${row.key} is no longer found`),
    ...unseen(baseline.clsRows, (row) => `cls|${row.variant}|${row.page}|${row.text} was not measured`),
    ...unseen(baseline.sidewaysRows, (row) => `${row.key}|${row.text} no longer scrolls sideways`),
    ...unseen(baseline.keyboardRows, (row) => `${row.key} is no longer found`),
  ];
}
