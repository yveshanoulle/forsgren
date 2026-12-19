// canon: browser_gate v26
// v26 (Code Health, no behaviour change): the engine is split into small named steps with the same findings, messages, baseline format and exit statuses as v25: every function has a cyclomatic complexity of 9 or less (most 5 or less), at most 4 parameters, no complex conditional and no function over about 60 lines; the main run reads its inputs (readInputs), launches Chrome (launchChrome), checks every page (checkEveryPage) and reports (report); the release is endChrome, releaseClone and reportNewClonesLeft; the closed-format files are read through rowsOf; the page's events are judged one function each (judgeResponse, judgeFailedRequest, judgeConsole, route); a PageCheck is given the run (browser, origin, exceptions, baseline) instead of six arguments; the server's answer is split (fileOf, answer); the in-page keyboard functions are smaller (isInTabOrder, isNamedRadio). The mutation proofs E and O of Scripts/test_gate_browser.sh name the stale check by its new lines.
// v25 (the Tab walk, no new check): (1) a video or audio with `controls` and a date, time, datetime-local, month or week input take several Tab stops inside one element, so document.activeElement stays the same element for 2 or more presses; v24 read that as `keyboard trap, focus cycles through 1 element(s)`, a false positive on every such page. The walk now keeps pressing Tab while focus stays on one of them, up to 50 more presses (INNER_STOPS_MAX; the cap counts stops, as in v24, so these presses do not count against it) until focus changes: focus that still has not left is the trap it was, named as before; fewer presses are no finding and the walk goes on with the element after it. A plain link, or an element that is not one of these, that keeps focus is a trap exactly as in v24. (2) Code health only, same behaviour and same output: the v24 code is split into small functions (the keyboard baseline row is read by the same function as the axe row, the page-side functions are sent together by inPage, the judgements stay pure).
// v24 (forsgren#747, AnySurfer's zoom and keyboard self-tests; the issue's title says v22, the canon was already v23): (1) the sideways check also runs at 640x800 and 320x568, a 1280 px window at 200 percent and at 400 percent zoom; the judgement is the same (scrollWidth above clientWidth), a baseline `sideways` row may now name those two viewports, and the OK line names the four widths; the CLS stays at 1280x800. (2) A new per-page check, the Tab walk: Tab is pressed (a real key press, so :focus-visible matches) up to 2 x the interactive elements + 10 times, each stop is recorded, and the findings are `FAIL: keyboard <variant> <page>: <selector>: focus shows no visible change`, `... not reachable with Tab` and `... keyboard trap, ...`; the baseline has a new row kind, `keyboard|<variant>|<page>|<selector>|reason`, judged as an `axe` row (new red, a baselined finding that is gone red as stale). Every other row kind, the other findings and the exit statuses are unchanged. Cost: two more viewport changes per page and variant and one key press plus one read per Tab stop; no extra load.
// v23 (forsgren#710): a page whose renderer ends during its check is named at once, `FAIL: <variant> <page>: could not be checked: its renderer ended during the check (Page crashed!)`: the engine closes that page as soon as puppeteer reports the crash (the page's 'error' event), so every call pending on it fails then; before, nothing listened for it, and the pending call waited for puppeteer's protocol timeout (180 s) and failed naming only the timeout (`Runtime.callFunctionOn timed out`). A Chrome whose browser process ends still ends the run at once. The findings of a page that is checked, the baseline format and the exit statuses are unchanged.
// v22 (forsgren#682): a signal during the launch no longer waits for the launch once Chrome's process is known from its spawn (v17): release() ends Chrome's group at once, removes the profile and exits 128 plus the signal number. Before, it waited for the launch, bounded at 30 s, so a launch that did not finish kept the run alive up to 30 s after the signal. A signal before the spawn is seen still waits for the launch, bounded as before. The findings, the baseline format and the exit statuses are unchanged.
// v21 (forsgren#682): a Chrome that makes no code-sign clone folder at launch (Chrome 157.0.8103.52 on macOS) leaves nothing to remove: when no new folder appeared during the launch the gate says so on stderr in one line, `this Chrome made no code-sign clone (nothing to remove)`, instead of reporting a folder kept for the nightly cleanup; one new folder is removed as before, and more than one (or an unreadable parent) is kept with its reason as before. The findings, the baseline format and the exit statuses are unchanged.
// v20 (forsgren#649): one helper, orTimeout, races a promise against a timer wherever the engine waited for something or a time limit (the paint wait, Chrome's stderr, Chrome's exit after a launch error, a folder removal, the launch at a signal, the browser's close); every limit, every outcome and every message is as in v19, and each timer is now cleared however the race ends, so none keeps node alive after a rejection either. The findings, the baseline format and the exit statuses are unchanged.
// v19 (forsgren#642): a launch whose own error comes before Chrome's 'exit' still names the death: on Linux the closed pipe of a dying Chrome is read first and puppeteer.launch rejects with TargetCloseError, so v18 printed that error and neither the death nor Chrome's stderr; the engine now gives Chrome's process LAUNCH_EXIT_SETTLE_MS (2 s) to be seen ending and names it as v17 and v18 do, with the launch's own error after Chrome's lines. A code-sign clone folder is the same folder at removal only with the same inode and the same birth time: a file system that hands a freed inode out again (ext4) gave a folder replaced after the launch the old number, and it was removed. The findings, the baseline format and the exit statuses are unchanged.
// v18 (forsgren#642): a Chrome that dies during the launch is named with its own last lines on stderr (up to 20, kept from its spawn), or with the words that it wrote none: on Linux Chrome ends itself on a singleton socket path too long (LOG(FATAL) "Socket path too long") and is seen as SIGABRT, and the reason was only on its stderr, which nobody read. The findings, the baseline format and the exit statuses are unchanged.
// v17 (forsgren#630, step 2): a Chrome that dies during the launch ends the run at once, whoever holds its pipe: the engine keeps the process puppeteer spawns for its executable and races the launch with that process's own 'exit', so a helper or a wrapper's child holding a copy of the pipe no longer keeps the launch (and the run) waiting; the FAIL names it, `FAIL: browser gate: Chrome died during the launch (PID <pid>, exit <code> | signal <signal>)`, exit 2, and Chrome's process group is ended and the profile removed as on every way out. The findings, the baseline format and the exit statuses are unchanged.
// v16 (estate issue 629, step 2): every exit that follows a write waits for stdout and stderr to be taken (a site's red ended after 8192 bytes in the middle of a line, with its FAIL lines lost: process.exit() drops what a pipe has not taken); an uncaught error or an unhandled rejection ends the run with a FAIL line naming it, exit 2, Chrome closed. The findings, the baseline format and the exit statuses are unchanged.
// v15 folds in the sites' v14 (site issue 63): a code-sign clone folder that is kept is always named on stderr with its reason (one that was replaced after the launch was kept without a word); where a helper of the gate's own Chrome still runs at removal time the gate waits for it (bounded like a folder removal, 3 s) and then removes the folder
// v13 merges the two lines of the canon (estate issue 629): the forsgren line v6 to v8 (watch from the start, delayed-delivery load, paint wait) and the sites line v9 to v12 (below). Both sets are in full; the findings, the baseline format and the exit statuses are unchanged.
// v12 adds (site issue 61): test seams, all off unless their variable is set: FORSGREN_GATE_BROWSER_HOOK names a module the engine calls with its browser right after the launch (the self-test slows only the gate this way, as the module namespace of puppeteer-core cannot be assigned to); FORSGREN_GATE_CLONE_PARENT is a folder used in place of the code-sign clone parent, and FORSGREN_GATE_PS_LISTING a file used in place of the ps listing of other Chromes, so that the ownership cases do not depend on what else runs on the machine
// v11 adds (estate issue 617): the code-sign clone folder Chrome makes on macOS (about 1.4 GB, removed only by a normal exit) is identified at launch (one new folder, no other Chrome starting meanwhile) and removed after that Chrome is gone, on every way out; when ownership is not certain it is left and stderr says so
// v10 adds (site issue 60): a dead Chrome is never closed (a disconnected one counts as dead), the group wait ignores zombies, the profile is removed with a bounded async wait: the whole release is bounded below 15 s whatever the load
// v9 adds (site issue 59): Chrome's process group is ended after close(), the profile removed with retries, a dead Chrome ends the run at once
// Scripts/browser_gate.mjs (forsgren#205)
//
// The browser gate's engine: serves a built site on 127.0.0.1 (loopback only),
// opens each required page in the installed Chrome through puppeteer-core and
// checks it. Run through Scripts/gate_browser.sh, which owns the arguments and
// the exit-trap idiom; self-test: Scripts/test_gate_browser.sh.
//
//   node Scripts/browser_gate.mjs <site-dir> <manifest.json> <exceptions.txt> <baseline.txt> <variants.txt>
//
// Changelog of the canon (an old baseline file is read unchanged by every
// version, so no version needs a migration; v24 only adds the keyboard row):
//   v25 = v24 plus the multi-stop elements of the Tab walk (see the top of the
//        file); no baseline change.
//   v24 = v23 plus the zoom widths and the Tab walk (forsgren#747, see the top
//        of the file and "The Tab walk" below).
//   v8 = v7 plus the wait for the paint (forsgren#620): after each piece the
//        server waits its DELIVERY_GAP_MS and then until the page has painted
//        what it has (two animation frames), or is held by its own first-paint
//        hold (link rel=expect, blocking=render, to an id not yet parsed), or
//        DELIVERY_PAINT_CAP_MS passed. On a slow runner the 150 ms alone let all
//        the pieces arrive before the first paint, and the early paint the
//        load exists to catch never happened (run 41613349121).
//   v7 = v6 plus the delayed-delivery load (forsgren#611, decision C on #611):
//        besides its full-response cold loads, every page gets one more cold
//        load whose HTML the server sends in DELIVERY_PIECES pieces
//        DELIVERY_GAP_MS apart, so the browser paints the page before it has
//        all of it. A slow runner did that only now and then, and a table
//        painted half-parsed shifted as its later rows arrived (forsgren#558):
//        the gate caught it in 2 of 60 runs. With the pieces it is caught on
//        every run, on any page. The page's CLS is the largest over all its
//        loads, so the baseline and its judgement are unchanged; a finding
//        names that load's own value. About 0.45 s more per page and variant,
//        plus that load's observation interval.
//   v6 = v5 plus the watch from the start (forsgren#386, decision #410): the
//        launch no longer waits for Chrome's initial page (puppeteer's own
//        wait is 30 s and ignores a Chrome that died meanwhile), so the watch
//        on Chrome's process and connection is attached the moment the launch
//        resolves, and a Chrome that died before that is seen at once. A
//        Chrome that dies while the run starts ends it within seconds with
//        the usual error, exit 2, Chrome and profile gone.
//   v5 = v4 plus the exits (forsgren#381, found by another estate repository):
//        Chrome is closed and its profile folder removed on every way out: the
//        end, an error, and SIGINT, SIGTERM or SIGHUP (exit 130, 143, 129),
//        through one idempotent release() (the browser closed in 5 s, then
//        killed; the server; the profile). The mkdtemp and the launch sit
//        inside the try, puppeteer's own signal handlers are off, and Chrome
//        runs on a pipe, so it ends by itself if this process is killed with
//        SIGKILL. The profile folder is removed with retries, since Chrome's
//        helpers can still write into it after the browser closed: the whole
//        process group of Chrome is killed and the folder removed only when
//        the group is empty, bounded and loud, and a signal during the launch
//        waits for the launch (forsgren#383, before any copy took v5). A
//        Chrome that dies mid-run ends the run at once with exit 2: the
//        process's own exit and the browser's disconnect are watched, since
//        a helper that still holds the pipe keeps it from closing and puppeteer
//        would wait for its timeout (forsgren#384). The findings and the exit
//        statuses 0, 1 and 2 are unchanged.
//   v4 = v3 plus the CLS interval from the load (forsgren#377, decision #380):
//        the observation interval (default 1000 ms) starts right after the
//        page load, whatever the document checks and axe take, with no second
//        read after axe; and the sideways measurement without scrollbar room
//        (scrollbar-gutter off while measuring), so it no longer depends on
//        the machine's scrollbar style.
//   v3 = v2 plus the sideways measurement at two widths (forsgren#350,
//        decision #365).
//   v2 = v1 plus the variants (estate issue 305).
//
// Per page: axe-core serious and critical violations, a doctype, a charset
// declared by the document itself (the server sends none), zero console
// errors and page errors, zero failed requests (a status >= 400 read from the
// RESPONSE, plus network failures, plus any request that leaves loopback), and
// a layout shift (CLS), observed for a fixed interval at a fixed viewport, the
// largest over the full-response cold loads and one delayed-delivery load (v7:
// the HTML in pieces, so a paint before the page has arrived is seen on every
// run). The CLS is printed unrounded with the viewport, the browser version,
// the interval and the delayed-delivery load's own value. Then sideways scrolling (forsgren#350): at a laptop and a phone
// width (SIDEWAYS_VIEWPORTS), the page must not be wider than the window and no
// table wider than the box it sits in (its parent, the scroll box when it has
// one): scrollWidth above clientWidth is red, naming the width and the overflow
// in pixels. One rule for every page with a table. The CLS is measured at
// VIEWPORT alone, as in v2.
//
// Variants (v2, estate issue 305): every page is checked once per variant, each
// on its own, because a site may have more than one look. A variant is a row of
// the variants file, data per site, `name|how to apply`, a closed vocabulary:
//   scheme:light | scheme:dark   emulate that prefers-color-scheme;
//   attr:<attribute>=<value>     set that attribute on <html> before the first
//                                paint (a manual theme switch), the colour
//                                scheme emulated light.
// The variant is applied to the page, never by clicking its controls. A missing
// file, no row, a duplicate name, an unknown how and a malformed row are exit 2.
// A site with one look has one row, light|scheme:light.
//
// Exceptions (closed format, fail-closed, a reason on every row):
//   resource|reason              a resource path that may answer an error;
//   external|<url prefix>|reason a request to that prefix is blocked (no
//                                network), counted and shown, not failed.
// Every row must match something, so a stale row is red.
//
// The baseline (estate issue 305, closed format, fail-closed, a reason on
// every row, shrink-only):
//   axe|<variant>|<page>|<rule>|<selector>|reason   one serious or critical axe
//                                                   finding, in that variant;
//   cls|<variant>|<page>|<value>|reason             the page's CLS in that
//                                                   variant, as measured;
//   sideways|<variant>|<page>|<viewport>|<what>|<px>|reason
//                                                   one sideways overflow (v3,
//                                                   forsgren#350, decision
//                                                   #364): <viewport> one of
//                                                   SIDEWAYS_VIEWPORTS (1280x800,
//                                                   390x844, 640x800, 320x568),
//                                                   <what> `the page` or
//                                                   `table N`, <px> as measured.
//   keyboard|<variant>|<page>|<selector>|reason     one keyboard finding (v24):
//                                                   an element whose focus shows
//                                                   no visible change, an
//                                                   interactive element Tab never
//                                                   reaches, or the first element
//                                                   of a keyboard trap; the
//                                                   selector may contain `|`.
// A row names a variant of the variants file, or it is exit 2: a row without a
// variant is malformed, there is no default.
// Every baselined finding is printed as a WARN and counted. A finding that is
// not in the baseline is red (new); a baselined axe finding that is gone is red
// (stale); a CLS above its recorded value is red (grew), a CLS below it is red
// (lower the row), and a CLS above 0 with no row is red. A sideways overflow
// is judged as a CLS: above its row red (grew), below it red (shrink the row),
// equal a WARN, with no row red, and a row whose overflow is gone red (stale).
// A keyboard finding is judged as an axe finding: not in the baseline is red
// (new), a baselined one is a WARN, a row whose finding is gone is red (stale).
// A missing baseline file is exit 2.
//
// The Tab walk (v24, forsgren#747), after the sideways check, at VIEWPORT, with
// transitions and animations switched off through a constructed style sheet (a
// focus ring that fades in would be read half-way): Tab is pressed until focus
// leaves the document, returns to an element already visited, or the cap (2 x
// the interactive elements + 10) is reached. Interactive: a[href], button,
// input that is not hidden, select, textarea, summary (the first of its
// details), [tabindex] of 0 or above, [contenteditable]. Left out: elements
// that are not displayed or visible (checkVisibility, so display:none,
// visibility:hidden, content-visibility:hidden), disabled ones (:disabled,
// which includes a disabled fieldset), inert ones, a tabindex below 0, the
// inside of a closed details, and all but the first radio of a named group
// (the arrow keys move inside a group). Not walked: the content of iframes and
// shadow roots. (a) The focus indicator: the element's style read while it has
// focus, and again after focus was taken off it (blur) once the walk ended, so
// the unfocused style is the element's own, read in the same document state
// and with no transition running; a change in the outline (style, width,
// colour, offset, counted only where the outline is drawn), the box shadow, a
// border side (style, width, colour, counted only where drawn), the
// background colour, the text colour, the text decoration (line, style,
// colour, thickness), the opacity, the transform, or the element's box in the
// document counts as visible. (b) An interactive element that was never
// focused. (c) A trap: the walk returns to an element it visited, which is not
// the first it visited (the first is the normal wrap round), or does not end
// within the cap. No page text is read or printed, only the element's selector
// (tag, id, class names and position, as axe names them). v25: a video or
// audio with controls and a date, time, datetime-local, month or week input
// take several stops inside one element: focus staying on one is a trap only
// after INNER_STOPS_MAX (50) more presses.
//
// axe-core is an automated accessibility gate, not proof of complete WCAG
// compliance.
//
// Security (estate issue 305, #302): the pages come from the commit under test,
// pull requests included, and their scripts run in Chrome. Chrome gets a
// fresh temporary profile, a scrubbed environment, the sandbox, and loopback
// only (see CHROME_ARGS); the server serves the site directory and nothing else.
//
// Exit 0 green, 1 findings, 2 the gate could not run (Chrome, arguments,
// manifest or exceptions unusable). Nothing is guessed.

import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { execFile, spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = process.env.FORSGREN_NODE_ROOT || path.resolve(here, '..');
const require = createRequire(path.join(root, 'package.json'));
const puppeteer = require('puppeteer-core');
const axe = require('axe-core');

const VIEWPORT = { width: 1280, height: 800, deviceScaleFactor: 1 };
// The widths sideways scrolling is measured at (forsgren#350): a laptop and a
// phone. The first is VIEWPORT, the one the other checks use.
// v24 (forsgren#747): and the 1280 px window at 200 percent and at 400 percent
// zoom, 640 and 320 px wide (AnySurfer's zoom test).
const SIDEWAYS_VIEWPORTS = [
  VIEWPORT,
  { width: 390, height: 844, deviceScaleFactor: 1 },
  { width: 640, height: 800, deviceScaleFactor: 1 },
  { width: 320, height: 568, deviceScaleFactor: 1 },
];
const sizeOf = (viewport) => `${viewport.width}x${viewport.height}`;
// "a, b, c and d": the widths as the OK line says them.
const sizesText = () => {
  const sizes = SIDEWAYS_VIEWPORTS.map(sizeOf);
  return `${sizes.slice(0, -1).join(', ')} and ${sizes[sizes.length - 1]}`;
};
// An overflow in whole pixels scrolls sideways when it is above 0.
const scrollsSideways = (px) => px > 0;
// The layout-shift measurement: this many cold loads, each read after this
// interval. The defaults are the real gate. A self-test case that never asserts
// on layout shift shortens them through the environment (forsgren#247); an unset
// variable keeps the default, an unusable one stops the gate (exit 2).
function envPositive(name, fallback) {
  const raw = process.env[name];
  if (raw === undefined || raw === '') return fallback;
  if (!/^[1-9][0-9]*$/.test(raw)) die(`${name} must be a positive integer, got '${raw}'`);
  return Number(raw);
}
const CLS_INTERVAL_MS = envPositive('FORSGREN_CLS_INTERVAL_MS', 1000);
// The nav is injected by a script racing the first paint, so one load can show a
// shift another does not: a page's CLS is the largest of this many cold loads.
const CLS_LOADS = envPositive('FORSGREN_CLS_LOADS', 5);
const NAV_TIMEOUT_MS = 30000;
// The delayed-delivery load (v7, forsgren#611): one cold load per page whose
// HTML comes in this many pieces, this far apart. The engine asks for it with
// DELIVERY_HEADER on the page's own navigation request; any other request, and
// any response that is not HTML, is sent whole.
const DELIVERY_PIECES = 4;
const DELIVERY_GAP_MS = 150;
// The longest the server waits for a paint after one piece (v8): a safety end,
// never the usual one; a held page answers at once.
const DELIVERY_PAINT_CAP_MS = 5000;
const DELIVERY_HEADER = 'x-browser-gate-delivery';
const DELIVERY_PIECED = 'pieces';
const deliveryWords = `${DELIVERY_PIECES} pieces ${DELIVERY_GAP_MS} ms apart`;
// The baseline's keys and the CLS comparison, one place each: what a finding
// is matched on, and how two CLS values are compared (exactly).
const axeKey = (variant, page, rule, selector) => `axe|${variant}|${page}|${rule}|${selector}`;
const clsKey = (variant, page) => `${variant}|${page}`;
const sidewaysKey = (variant, page, viewport, what) => `sideways|${variant}|${page}|${viewport}|${what}`;
const keyboardKey = (variant, page, selector) => `keyboard|${variant}|${page}|${selector}`;
const compared = (value) => value;
const GATING_IMPACTS = ['serious', 'critical'];
const CHROME_CANDIDATES = [
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/usr/bin/google-chrome',
  '/usr/bin/google-chrome-stable',
  '/usr/bin/chromium',
  '/usr/bin/chromium-browser',
];
const TYPES = {
  '.html': 'text/html',
  '.css': 'text/css',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.txt': 'text/plain',
};
// Chrome runs the pages' own scripts, so it is launched as bare as it goes:
// a fresh empty profile (made here, removed after), a scrubbed environment
// (no token, no SSH agent, no HOME of the user), the sandbox ON (no
// --no-sandbox), no extensions or background services, and a resolver that
// answers only 127.0.0.1, so a name never reaches a DNS server. The request
// interception below is the second wall: a request that leaves loopback is red.
const CHROME_ARGS = [
  '--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE 127.0.0.1',
  '--proxy-server=direct://',
  '--proxy-bypass-list=*',
  '--disable-extensions',
  '--disable-sync',
  '--disable-background-networking',
  '--disable-component-update',
  '--no-first-run',
  '--no-default-browser-check',
  '--password-store=basic',
  '--use-mock-keychain',
];

// Ends the process with <code> once what was written to stdout and stderr has
// been taken (v16). On a pipe node writes asynchronously, and process.exit()
// drops what the pipe has not taken yet: the site run of estate issue 629 ended
// after 8192 bytes, in the middle of a line, with no FAIL line. Every exit that
// follows a write goes through here. Writes complete in order, so the callback
// of an empty write is the end of the ones before it.
function exitAfterFlush(code) {
  process.exitCode = code;
  process.stdout.write('', () => process.stderr.write('', () => process.exit(code)));
}

// die: a refused input, at the start of the run, where nothing is queued yet
// and the code after it must not run: the message is written synchronously.
function die(message) {
  try {
    fs.writeSync(2, `browser-gate: ${message}\n`);
  } catch {
    console.error(`browser-gate: ${message}`);
  }
  process.exit(2);
}

function chromePath() {
  const named = process.env.FORSGREN_CHROME;
  if (named) {
    if (!fs.existsSync(named)) die(`FORSGREN_CHROME does not exist: ${named}`);
    return named;
  }
  const found = CHROME_CANDIDATES.find((candidate) => fs.existsSync(candidate));
  if (!found) die('no Chrome found (set FORSGREN_CHROME, or install Google Chrome)');
  return found;
}

function readPages(manifestFile) {
  let manifest;
  try {
    manifest = JSON.parse(fs.readFileSync(manifestFile, 'utf8'));
  } catch (error) {
    die(`cannot read the pages manifest ${manifestFile}: ${error.message}`);
  }
  const pages = manifest.requiredPages;
  if (!Array.isArray(pages) || pages.length === 0) {
    die(`${manifestFile} lists no requiredPages: nothing to open is not clean`);
  }
  return pages;
}

// The rows of a closed-format file: every line that is not blank and not a
// comment, as { at, fields }, `at` naming the file and line for a refusal and
// the fields split on `|` and trimmed. A missing file is refused.
function rowsOf(file, what) {
  if (!fs.existsSync(file)) die(`${what} file not found: ${file}`);
  const rows = [];
  fs.readFileSync(file, 'utf8').split('\n').forEach((line, index) => {
    if (line.trim() === '' || line.startsWith('#')) return;
    rows.push({ at: `${file} line ${index + 1}`, fields: line.split('|').map((field) => field.trim()) });
  });
  return rows;
}

// Exceptions: `resource|reason` and `external|<url prefix>|reason`, one per
// line; comments and blanks skipped.
function readExceptions(file) {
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
function readVariants(file) {
  const variants = new Map();
  for (const { at, fields } of rowsOf(file, 'variants')) {
    if (fields.length !== 2) die(`${at}: a row is name|how to apply`);
    const [name, how] = fields;
    if (!/^[a-z][a-z0-9-]*$/.test(name)) die(`${at}: the variant name is lower-case letters, digits and dashes`);
    if (variants.has(name)) die(`${at}: variant ${name} is listed twice`);
    const look = lookOf(how);
    if (!look) die(`${at}: ${name}: unknown how to apply '${how}' (scheme:light, scheme:dark or attr:<attribute>=<value>)`);
    variants.set(name, { name, how, ...look });
  }
  if (variants.size === 0) die(`${file} lists no variant: nothing to check is not clean`);
  return variants;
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
function readBaseline(file, variants) {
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

// Hands one baseline line to the reader of its kind.
function readBaselineRow(context, rows) {
  const { at, fields, knownVariant } = context;
  const readers = {
    axe: () => readSelectorRow(context, AXE_ROW, rows.axeRows),
    cls: () => readClsRow(context, rows.clsRows),
    sideways: () => readSidewaysRow(at, fields, knownVariant, rows.sidewaysRows),
    keyboard: () => readSelectorRow(context, KEYBOARD_ROW, rows.keyboardRows),
  };
  if (!Object.hasOwn(readers, fields[0])) die(`${at}: unknown row kind (axe, cls, sideways or keyboard)`);
  readers[fields[0]]();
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
function readSelectorRow(context, shape, rows) {
  const row = splitSelectorRow(context, shape);
  context.knownVariant(context.at, row.variant);
  checkSelectorRow(context.at, row);
  const key = shape.key(row.variant, row.page, ...row.given, row.selector);
  if (rows.has(key)) die(`${context.at}: ${key} is listed twice`);
  rows.set(key, { key, reason: row.reason, seen: false });
}

const isPositiveNumber = (text) => /^[0-9]+(\.[0-9]+)?([eE]-?[0-9]+)?$/.test(text) && Number(text) > 0;

// A cls row whose page, value or reason is not usable is exit 2.
function checkClsRow(at, { variant, page, text, reason }) {
  if (!page.startsWith('/')) die(`${at}: the page must start with /`);
  if (!isPositiveNumber(text)) die(`${at}: ${page} CLS value must be a positive number`);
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
function readSidewaysRow(at, fields, knownVariant, rows) {
  if (fields.length !== 7) die(`${at}: a row is sideways|<variant>|<page>|<viewport>|<what>|<px>|reason`);
  const [, variant, page, viewport, what, text, reason] = fields;
  knownVariant(at, variant);
  checkSidewaysRow(at, { variant, page, viewport, what, text, reason });
  const key = sidewaysKey(variant, page, viewport, what);
  if (rows.has(key)) die(`${at}: ${key} is listed twice`);
  rows.set(key, { key, text, px: Number(text), reason, seen: false });
}

function serve(siteDir) {
  const base = path.resolve(siteDir);
  const server = http.createServer((request, response) => answer(base, request, response));
  return new Promise((resolve) => {
    server.listen(0, '127.0.0.1', () => resolve(server));
  });
}

// The file of a request inside the site folder, or null for a path that is
// outside it, missing or a folder.
function fileOf(base, request) {
  let pathname = decodeURIComponent(new URL(request.url, 'http://x').pathname);
  if (pathname.endsWith('/')) pathname += 'index.html';
  const file = path.join(base, pathname);
  const inside = file === base || file.startsWith(base + path.sep);
  return inside && isFile(file) ? file : null;
}

// A path the server answers: one that exists and is a file, never a folder.
function isFile(file) {
  return fs.existsSync(file) && fs.statSync(file).isFile();
}

// Whether the request asks for the delayed delivery of an HTML page (v7).
function asksForPieces(request, type) {
  return type === 'text/html' && request.headers[DELIVERY_HEADER] === DELIVERY_PIECED;
}

function answer(base, request, response) {
  const file = fileOf(base, request);
  if (!file) {
    response.writeHead(404, { 'Content-Type': 'text/plain' });
    response.end('not found');
    return;
  }
  // No charset in the header: the document has to declare its own.
  const type = TYPES[path.extname(file)] || 'application/octet-stream';
  response.writeHead(200, { 'Content-Type': type });
  if (asksForPieces(request, type)) {
    deliverInPieces(fs.readFileSync(file), response);
    return;
  }
  fs.createReadStream(file).pipe(response);
}

// The delayed delivery (v7): the body in DELIVERY_PIECES pieces of the same
// size, DELIVERY_GAP_MS apart, the last one ending the response. A piece may
// end inside a character or a tag; the browser's parser takes what it has.
// What the delayed-delivery load of the page in hand does between two pieces
// (v8): set by that page's check, nothing otherwise. Pages are checked one at a time.
const delivery = { settle: async () => {} };

async function deliverInPieces(body, response) {
  const size = Math.ceil(body.length / DELIVERY_PIECES);
  for (let piece = 0; piece < DELIVERY_PIECES; piece += 1) {
    if (piece > 0) {
      await new Promise((resolve) => setTimeout(resolve, DELIVERY_GAP_MS));
      await delivery.settle();
    }
    if (response.destroyed) return;
    const part = body.subarray(piece * size, (piece + 1) * size);
    if (part.length > 0) response.write(part);
  }
  response.end();
}

// What scrolls sideways on the page as it is laid out now: the page itself,
// then each table's box, in document order, each with its overflow in pixels.
// The room a vertical scrollbar takes from every box on the page is the
// system's choice, not the page's: a classic scrollbar is 15 px and, with the
// page's `scrollbar-gutter: stable` (forsgren#153), reserved even where Chrome
// hides it; an overlay scrollbar takes none. The same page measured 15 px
// wider or narrower after the system's scrollbar style changed, and after the
// #377 reorder (forsgren#377, .1). So the measurement takes the gutter and the
// vertical overflow away first and gives them back: the number is the layout
// without any scrollbar room, the same on every machine and in every order.
function measureSideways() {
  const found = [];
  const root = document.scrollingElement;
  const html = document.documentElement;
  html.style.setProperty('scrollbar-gutter', 'auto', 'important');
  html.style.setProperty('overflow-y', 'hidden', 'important');
  found.push({ what: 'the page', box: 'the window', px: root.scrollWidth - root.clientWidth });
  document.querySelectorAll('table').forEach((table, index) => {
    const box = table.parentElement;
    found.push({ what: `table ${index + 1}`, box: 'its box', px: box.scrollWidth - box.clientWidth });
  });
  html.style.removeProperty('overflow-y');
  html.style.removeProperty('scrollbar-gutter');
  return found;
}

// The Tab walk (v24, forsgren#747). The functions of the first part run in the
// page, so each is self-contained; inPage sends them all together with one
// entry point to call, and what the walk keeps between calls is in
// window.__keyboardGate.

// A video or audio with controls, and a date, time, datetime-local, month or
// week input, take several Tab stops of the browser's own inside one element
// (v25): the walk keeps pressing Tab while focus stays on one, up to
// INNER_STOPS_MAX more presses; focus that still has not left is the trap it was.
const INNER_STOPS_MAX = 50;

// The style facts of a focus indicator (in the page): a border side as text,
// 'none' when it is not drawn.
function keyboardBorderSide(style, name) {
  const [line, width, color] = ['style', 'width', 'color'].map((part) => style.getPropertyValue(`border-${name}-${part}`));
  return line !== 'none' && width !== '0px' ? [line, width, color].join(' ') : 'none';
}

// The outline as text, 'none' when it is not drawn (in the page).
function keyboardOutline(style) {
  const drawn = style.outlineStyle !== 'none' && style.outlineWidth !== '0px';
  return drawn ? [style.outlineStyle, style.outlineWidth, style.outlineColor, style.outlineOffset].join(' ') : 'none';
}

// The element's box in the document, in whole pixels (in the page).
function keyboardBox(element) {
  const box = element.getBoundingClientRect();
  return [box.left + window.scrollX, box.top + window.scrollY, box.width, box.height].map((value) => Math.round(value)).join(' ');
}

// The style facts a visible focus indicator can be made of, as plain data (in the page).
function keyboardStyle(element) {
  const style = getComputedStyle(element);
  return {
    outline: keyboardOutline(style),
    boxShadow: style.boxShadow,
    borders: ['top', 'right', 'bottom', 'left'].map((name) => keyboardBorderSide(style, name)).join(' / '),
    backgroundColor: style.backgroundColor,
    color: style.color,
    textDecoration: [style.textDecorationLine, style.textDecorationStyle, style.textDecorationColor, style.textDecorationThickness].join(' '),
    opacity: style.opacity,
    transform: style.transform,
    box: keyboardBox(element),
  };
}

// `.class.class` of a node (in the page).
function selectorClasses(node) {
  return [...node.classList].map((name) => `.${CSS.escape(name)}`).join('');
}

// `:nth-of-type(n)` when the node has same-tag siblings (in the page).
function selectorPosition(node) {
  if (!node.parentElement) return '';
  const same = [...node.parentElement.children].filter((sibling) => sibling.localName === node.localName);
  return same.length > 1 ? `:nth-of-type(${same.indexOf(node) + 1})` : '';
}

// The element named as axe names it: tag, id, class names and position (in the page).
function selectorOf(element) {
  const parts = [];
  for (let node = element; node && node.nodeType === 1; node = node.parentElement) {
    if (node.id) {
      parts.unshift(`${node.localName}#${CSS.escape(node.id)}`);
      break;
    }
    parts.unshift(node.localName + selectorClasses(node) + selectorPosition(node));
  }
  return parts.join(' > ');
}

// Displayed and visible (in the page).
function isTabShown(element) {
  return element.checkVisibility({ checkVisibilityCSS: true, visibilityProperty: true });
}

// Not disabled and not inert (in the page).
function isTabEnabled(element) {
  return !element.matches(':disabled') && !element.closest('[inert]');
}

// A tabindex below 0 takes the element out of the Tab order (in the page).
function hasNegativeTabindex(element) {
  const tabindex = element.getAttribute('tabindex');
  return tabindex !== null && Number.parseInt(tabindex, 10) < 0;
}

// Inside a closed details, except the details' own summary (in the page).
function isInClosedDetails(element) {
  const closed = element.closest('details:not([open])');
  return Boolean(closed) && !(element.localName === 'summary' && element.parentElement === closed);
}

// Only the first summary of a details is a stop (in the page).
function isStopSummary(element) {
  return element.localName !== 'summary' || element.parentElement?.querySelector(':scope > summary') === element;
}

// Tab can reach the element (in the page).
function isTabReachable(element) {
  return isTabShown(element) && isTabEnabled(element) && isInTabOrder(element);
}

// Not taken out of the Tab order, not hidden in a closed details, and a stop (in the page).
function isInTabOrder(element) {
  return !hasNegativeTabindex(element) && !isInClosedDetails(element) && isStopSummary(element);
}

// An input of type radio that has a name (in the page).
function isNamedRadio(element) {
  return element.localName === 'input' && element.type === 'radio' && Boolean(element.name);
}

// The radio's group, one Tab stop (the arrow keys move inside it), or null (in the page).
function radioGroup(element) {
  if (!isNamedRadio(element)) return null;
  return `${element.form ? [...document.forms].indexOf(element.form) : -1}:${element.name}`;
}

// An element whose native controls take several Tab stops inside it (in the page).
function holdsInnerStops(element) {
  if (element instanceof HTMLMediaElement) return element.controls;
  return element.localName === 'input' && ['date', 'datetime-local', 'month', 'time', 'week'].includes(element.type);
}

// The interactive elements the walk must reach: a radio group is one stop, its
// first radio stands for it (in the page).
function keyboardCandidates() {
  const groups = new Set();
  const firstOfGroup = (element) => {
    const group = radioGroup(element);
    if (group === null) return true;
    if (groups.has(group)) return false;
    groups.add(group);
    return true;
  };
  const interactive = document.querySelectorAll(
    'a[href], button, input:not([type="hidden"]), select, textarea, summary, [tabindex], [contenteditable]:not([contenteditable="false"])',
  );
  return [...interactive].filter((element) => isTabReachable(element) && firstOfGroup(element));
}

// Before the walk: transitions and animations off (a constructed style sheet,
// which a content security policy does not block), and the interactive
// elements the walk must reach (in the page).
function keyboardSetup() {
  const sheet = new CSSStyleSheet();
  sheet.replaceSync('*, *::before, *::after { transition: none !important; animation: none !important; scroll-behavior: auto !important; }');
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
  const candidates = keyboardCandidates();
  window.__keyboardGate = { candidates, seen: [], focused: [] };
  return { candidates: candidates.length };
}

// After one Tab press: where focus is. left is true when it is on no element
// (the body, the document, or out of the page); else the stop's index in the
// elements seen so far, and, at its first visit, its focused style is kept;
// inner is true when the element holds Tab stops of the browser's own (in the page).
function keyboardStop() {
  const state = window.__keyboardGate;
  const element = document.activeElement;
  if ([null, document.body, document.documentElement].includes(element)) return { left: true };
  let index = state.seen.indexOf(element);
  if (index < 0) {
    index = state.seen.push(element) - 1;
    state.focused.push(keyboardStyle(element));
  }
  return { left: false, index, inner: holdsInnerStops(element) };
}

// After the walk: focus taken off, each element seen read again, and which
// interactive elements were never seen (a radio group counts as seen when any
// of its radios was) (in the page).
function keyboardEnd() {
  const state = window.__keyboardGate;
  if (document.activeElement && document.activeElement !== document.body) document.activeElement.blur();
  const seenGroups = new Set(state.seen.map(radioGroup).filter((group) => group !== null));
  const never = (element) => !state.seen.includes(element) && !seenGroups.has(radioGroup(element));
  return {
    selectors: state.seen.map(selectorOf),
    focused: state.focused,
    unfocused: state.seen.map(keyboardStyle),
    unreached: state.candidates.filter(never).map(selectorOf),
  };
}

const KEYBOARD_PAGE_FUNCTIONS = [
  keyboardBorderSide, keyboardOutline, keyboardBox, keyboardStyle, selectorClasses, selectorPosition, selectorOf,
  isTabShown, isTabEnabled, hasNegativeTabindex, isInClosedDetails, isStopSummary, isTabReachable, isInTabOrder, isNamedRadio, radioGroup,
  holdsInnerStops, keyboardCandidates, keyboardSetup, keyboardStop, keyboardEnd,
];

// The script that runs one of the walk's page functions with all of them in reach.
const inPage = (entry) => `(() => {\n${KEYBOARD_PAGE_FUNCTIONS.map(String).join('\n')}\nreturn ${entry.name}();\n})()`;

// The pure judgements of the walk (v24), run here.

// The facts of a focus indicator that differ between the unfocused and the
// focused style: an empty list is no visible change.
const focusChanges = (unfocused, focused) => Object.keys(unfocused).filter((fact) => unfocused[fact] !== focused[fact]);

// How a walk ended, or null while it goes on. stops are the indices of the
// elements in the order they were first visited; stop is the element focus is
// on now, or null when it is on none.
//   left     focus is on no element: the end of the document;
//   wrapped  focus came back to the first element: the normal wrap round;
//   trap     focus came back to an element that is not the first: from is
//            where its cycle starts in stops.
function walkEnd(stops, stop) {
  if (stop === null) return { how: 'left' };
  if (!stops.includes(stop)) return null;
  return stops[0] === stop ? { how: 'wrapped' } : { how: 'trap', from: stops.indexOf(stop) };
}

// Whether focus stayed on the element of the stop before, as it does while Tab
// goes through the browser's own controls inside it (v25).
const staysInside = (stops, stop) => stop.inner === true && stops[stops.length - 1] === stop.index;

// The keyboard rows whose finding is gone, as findings (v24).
function staleKeyboardFindings(baseline) {
  return [...baseline.keyboardRows.values()]
    .filter((row) => !row.seen)
    .map((row) => `FAIL: stale baseline row: ${row.key} is no longer found; remove it`);
}

// Run in the page of the delayed load (v8): 'previous' while the document is
// still the one of the load before, 'held' when its first-paint hold waits for
// an element that is not parsed yet, 'painted' after two animation frames.
function paintState(previousOrigin) {
  if (performance.timeOrigin === previousOrigin) return 'previous';
  const hold = document.querySelector('link[rel="expect"][blocking~="render"]');
  if (hold) {
    const id = decodeURIComponent((hold.getAttribute('href') || '').replace(/^#/, ''));
    if (!document.getElementById(id)) return 'held';
  }
  return new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve('painted'))));
}

const OBSERVE_SHIFTS = `
  window.__shifts = [];
  new PerformanceObserver((list) => {
    for (const entry of list.getEntries()) {
      if (!entry.hadRecentInput) window.__shifts.push(entry.value);
    }
  }).observe({ type: 'layout-shift', buffered: true });
`;

// One page's findings. `used` collects the exception rows that matched.
// The work, or a time limit, whichever comes first (v20): the work's value or
// its rejection, or, once ms passed, timedOut (undefined when not given). The
// timer is cleared however the race ends, so it never keeps node alive. Every
// race of the engine against a timer goes through it; none rejects on the timer.
async function orTimeout(work, ms, timedOut) {
  let timer;
  const late = new Promise((resolve) => { timer = setTimeout(resolve, ms, timedOut); });
  try {
    return await Promise.race([work, late]);
  } finally {
    clearTimeout(timer);
  }
}

class PageCheck {
  constructor(page, run, variant, pagePath) {
    this.page = page;
    this.origin = run.origin;
    this.variant = variant.name;
    this.pagePath = pagePath;
    this.label = `${variant.name} ${pagePath}`;
    this.exceptions = run.exceptions.resources;
    this.externals = run.exceptions.externals;
    this.baseline = run.baseline;
    this.findings = [];
    this.warnings = [];
    this.baselinedAxe = 0;
    this.baselinedCls = 0;
    this.baselinedSideways = 0;
    this.baselinedKeyboard = 0;
    this.keyboardStops = 0;
    this.externalBlocked = 0;
    this.blocked = new Set();
    this.exceptedUrls = new Set();
    this.nonGating = 0;
    this.cls = 0;
    // True while the delayed-delivery load runs (v7): its navigation request
    // asks the server for the pieces.
    this.pieced = false;
    // Set once the page's renderer ended (v23): the reason for the finding and
    // the close that ends the calls pending on the page.
    this.crash = null;
    this.closing = null;
  }

  // Excepted responses, once each: the page is loaded again to measure the CLS.
  get excepted() {
    return this.exceptedUrls.size;
  }

  resourceOf(url) {
    return url.startsWith(this.origin) ? url.slice(this.origin.length) : url;
  }

  // The row for a resource, marked used, or undefined.
  exception(url) {
    const row = this.exceptions.get(this.resourceOf(url).split('?')[0]);
    if (row) row.used = true;
    return row;
  }

  find(text) {
    this.addFinding(`FAIL: ${this.label}: ${text}`);
  }

  // A finding line, once.
  addFinding(line) {
    if (!this.findings.includes(line)) this.findings.push(line);
  }

  // A warning once per page: the page is loaded again to measure the CLS.
  // True when it is new.
  warn(text) {
    const line = `WARN: ${text}`;
    if (this.warnings.includes(line)) return false;
    this.warnings.push(line);
    return true;
  }

  // The external row whose prefix starts the URL, marked used, or undefined.
  externalRow(url) {
    for (const [prefix, row] of this.externals) {
      if (url.startsWith(prefix)) {
        row.used = true;
        return row;
      }
    }
    return undefined;
  }

  listen() {
    const { page } = this;
    page.on('response', (response) => this.judgeResponse(response));
    page.on('requestfailed', (request) => this.judgeFailedRequest(request));
    page.on('console', (message) => this.judgeConsole(message));
    page.on('pageerror', (error) => this.find(`page error: ${error.message}`));
    page.on('request', (request) => this.route(request));
    page.on('error', (error) => this.rendererEnded(error));
  }

  // The page's renderer ended (v23); puppeteer says so only through
  // the page's 'error' event, and a call pending on the page would wait for its
  // protocol timeout (180 s). The page is closed at once, so those calls fail
  // now, and the reason is kept for the finding.
  rendererEnded(error) {
    if (this.crash) return;
    this.crash = `its renderer ended during the check (${error.message})`;
    this.closing = this.page.close().catch(() => {});
  }

  // A response with an error status: excepted (counted once per URL) or a finding.
  judgeResponse(response) {
    if (response.status() < 400) return;
    if (this.exception(response.url())) {
      this.exceptedUrls.add(response.url());
      return;
    }
    this.find(`request ${this.resourceOf(response.url())} -> ${response.status()}`);
  }

  // A request that failed, unless the gate blocked it itself or it is excepted.
  judgeFailedRequest(request) {
    if (this.blocked.has(request.url())) return;
    if (this.exception(request.url())) return;
    const reason = request.failure()?.errorText ?? 'unknown';
    this.find(`request ${this.resourceOf(request.url())} failed: ${reason}`);
  }

  // A console error, unless it comes from an excepted or a blocked resource.
  judgeConsole(message) {
    if (message.type() !== 'error') return;
    const where = message.location().url ?? '';
    if (this.exception(where) || this.blocked.has(where)) return;
    this.find(`console error: ${message.text()}`);
  }

  // A request on loopback goes on; any other is blocked: a WARN when an
  // external row lists it, else a finding.
  route(request) {
    const url = request.url();
    if (this.staysLocal(url)) {
      request.continue(this.delivery(request));
      return;
    }
    this.blocked.add(url);
    const external = this.externalRow(url);
    if (external) {
      if (this.warn(`external blocked: ${this.label}: ${url} (${external.reason})`)) this.externalBlocked += 1;
    } else {
      this.find(`request ${url} leaves loopback`);
    }
    request.abort('blockedbyclient');
  }

  // The site itself, or a URL that needs no network.
  staysLocal(url) {
    return [this.origin, 'data:', 'about:'].some((prefix) => url.startsWith(prefix));
  }

  // The overrides of a request to the site: on the delayed-delivery load, the
  // page's own navigation asks for the pieces; anything else goes unchanged.
  delivery(request) {
    if (!this.pieced || !this.isPageNavigation(request)) return undefined;
    return { headers: { ...request.headers(), [DELIVERY_HEADER]: DELIVERY_PIECED } };
  }

  // The navigation of the page itself, not of a frame inside it.
  isPageNavigation(request) {
    return request.isNavigationRequest() && request.frame() === this.page.mainFrame();
  }

  async checkDocument() {
    const { doctype, charset } = await this.page.evaluate(() => ({
      doctype: document.doctype ? document.doctype.name : '',
      charset: Boolean(document.querySelector('meta[charset]')),
    }));
    if (doctype.toLowerCase() !== 'html') this.find('doctype missing or not html');
    if (!charset) this.find('charset not declared by a meta charset');
  }

  async checkAxe() {
    await this.page.evaluate(axe.source);
    const result = await this.page.evaluate(() => axe.run(document, { resultTypes: ['violations'] }));
    for (const violation of result.violations) {
      if (!GATING_IMPACTS.includes(violation.impact)) {
        this.nonGating += 1;
        continue;
      }
      for (const node of violation.nodes) this.judgeAxeNode(violation, node.target.join(' '));
    }
  }

  // One axe finding against the baseline: listed is a WARN, not listed is new.
  judgeAxeNode(violation, selector) {
    const row = this.baseline.axeRows.get(axeKey(this.variant, this.pagePath, violation.id, selector));
    if (row) {
      if (row.seen) return;
      row.seen = true;
      this.baselinedAxe += 1;
      this.warn(`baselined axe ${violation.id} (${violation.impact}): ${this.label}: ${selector}`);
      return;
    }
    this.find(`axe ${violation.id} (${violation.impact}): ${selector} (new, not in the baseline)`);
  }

  // The shift of the load in progress, read after the fixed interval.
  async shiftOfThisLoad() {
    await new Promise((resolve) => setTimeout(resolve, CLS_INTERVAL_MS));
    const shifts = await this.page.evaluate(() => window.__shifts);
    return shifts.reduce((sum, value) => sum + value, 0);
  }

  // One more cold load with the HTML delivered in pieces (v7): its shift. The
  // server waits between pieces until this page has painted (v8).
  async shiftOfDelayedLoad() {
    this.pieced = true;
    const before = await this.page.evaluate(() => performance.timeOrigin);
    delivery.settle = () => this.waitForPaint(before);
    try {
      await this.page.reload({ waitUntil: 'load', timeout: NAV_TIMEOUT_MS });
    } finally {
      delivery.settle = async () => {};
      this.pieced = false;
    }
    return this.shiftOfThisLoad();
  }

  // Until the document of the delayed load has painted what it has: two
  // animation frames, or at once when its first-paint hold is still waiting for
  // an element (no paint is due), or after DELIVERY_PAINT_CAP_MS. The document
  // of the load before it is told apart by its time origin.
  async waitForPaint(previousOrigin) {
    const deadline = Date.now() + DELIVERY_PAINT_CAP_MS;
    while (Date.now() < deadline) {
      try {
        const state = await orTimeout(this.page.evaluate(paintState, previousOrigin), deadline - Date.now(), 'cap');
        if (state !== 'previous') return;
      } catch {
        // The document was being replaced; ask again.
      }
      await new Promise((resolve) => setTimeout(resolve, 20));
    }
  }

  async checkLayoutShift() {
    let cls = await this.shiftOfThisLoad();
    for (let load = 1; load < CLS_LOADS; load += 1) {
      await this.page.reload({ waitUntil: 'load', timeout: NAV_TIMEOUT_MS });
      cls = Math.max(cls, await this.shiftOfThisLoad());
    }
    const delayed = await this.shiftOfDelayedLoad();
    cls = Math.max(cls, delayed);
    this.cls = cls;
    const conditions = `viewport ${VIEWPORT.width}x${VIEWPORT.height}, interval ${CLS_INTERVAL_MS} ms, largest of ${CLS_LOADS} cold loads and 1 delayed-delivery load (${deliveryWords}: ${delayed})`;
    const row = this.baseline.clsRows.get(clsKey(this.variant, this.pagePath));
    if (!row) {
      if (cls !== 0) this.find(`CLS ${cls} (${conditions}); no baseline row`);
      return;
    }
    row.seen = true;
    if (compared(cls) > compared(row.value)) {
      this.find(`CLS ${cls} grew above the recorded ${row.text} (${conditions})`);
    } else if (compared(cls) < compared(row.value)) {
      this.find(`CLS ${cls} is below the recorded ${row.text}: lower the row, or remove it at 0 (${conditions})`);
    } else {
      this.baselinedCls += 1;
      this.warn(`baselined CLS ${this.label}: ${cls} (${conditions})`);
    }
  }

  // Sideways scrolling at each width (forsgren#350), after the layout shift
  // was read, so the resize moves nothing that is measured.
  async checkSideways() {
    for (const viewport of SIDEWAYS_VIEWPORTS) {
      await this.page.setViewport(viewport);
      for (const { what, box, px } of await this.page.evaluate(measureSideways)) {
        if (scrollsSideways(px)) this.judgeSideways(sizeOf(viewport), what, `${what} is ${px} px wider than ${box}`, px);
      }
    }
  }

  // The Tab walk (v24, forsgren#747), at the laptop width, after the sideways
  // check (which leaves the window at the narrowest width).
  async checkKeyboard() {
    await this.page.setViewport(VIEWPORT);
    const { candidates } = await this.page.evaluate(inPage(keyboardSetup));
    const cap = 2 * candidates + 10;
    const walk = await this.tabWalk(cap);
    const seen = await this.page.evaluate(inPage(keyboardEnd));
    this.keyboardStops = walk.stops.length;
    this.judgeFocusIndicators(seen, walk.stops);
    for (const selector of seen.unreached) this.judgeKeyboard(selector, 'not reachable with Tab');
    this.judgeWalkEnd(seen, { ...walk, cap });
  }

  // Tab after Tab until the walk ends or has cap stops: the stops, as indices in
  // the order first visited, and how it ended.
  async tabWalk(cap) {
    const stops = [];
    while (stops.length < cap) {
      const { stop, ended } = await this.nextStop(stops);
      if (ended) return { stops, end: ended };
      stops.push(stop.index);
    }
    return { stops, end: { how: 'cap' } };
  }

  // Tab, until focus is on another element than the last stop (v25: an element
  // with controls of the browser's own gets INNER_STOPS_MAX more presses to be
  // left, or it is a trap). ended is how the walk ended there, or null.
  async nextStop(stops) {
    for (let inside = 0; ; inside += 1) {
      await this.page.keyboard.press('Tab');
      const stop = await this.page.evaluate(inPage(keyboardStop));
      if (!staysInside(stops, stop)) return { stop, ended: walkEnd(stops, stop.left ? null : stop.index) };
      if (inside === INNER_STOPS_MAX) return { stop, ended: { how: 'trap', from: stops.length - 1 } };
    }
  }

  // The focus indicator of each stop: no visible change is a finding.
  judgeFocusIndicators(seen, stops) {
    for (const index of stops) {
      if (focusChanges(seen.unfocused[index], seen.focused[index]).length === 0) {
        this.judgeKeyboard(seen.selectors[index], 'focus shows no visible change');
      }
    }
  }

  // A walk that ended in a trap or at the cap is a finding naming the element.
  judgeWalkEnd(seen, { stops, end, cap }) {
    if (end.how === 'trap') {
      const cycle = stops.slice(end.from);
      this.judgeKeyboard(seen.selectors[cycle[0]], `keyboard trap, focus cycles through ${cycle.length} element(s) and does not leave them`);
    } else if (end.how === 'cap') {
      this.judgeKeyboard(seen.selectors[stops[stops.length - 1]] ?? 'html', `keyboard trap, focus neither left the elements nor came back within ${cap} Tab presses`);
    }
  }

  // One keyboard finding against the baseline, as an axe finding is judged:
  // listed is a WARN, not listed is new.
  judgeKeyboard(selector, what) {
    const row = this.baseline.keyboardRows.get(keyboardKey(this.variant, this.pagePath, selector));
    if (row) {
      if (row.seen) return;
      row.seen = true;
      this.baselinedKeyboard += 1;
      this.warn(`baselined keyboard: ${this.label}: ${selector}: ${what}`);
      return;
    }
    const line = `FAIL: keyboard ${this.label}: ${selector}: ${what}`;
    if (!this.findings.includes(line)) this.findings.push(line);
  }

  // One sideways overflow against the baseline (v3), as a CLS is judged.
  judgeSideways(viewport, what, overflow, px) {
    const row = this.baseline.sidewaysRows.get(sidewaysKey(this.variant, this.pagePath, viewport, what));
    if (!row) {
      this.find(`scrolls sideways at ${viewport}: ${overflow}`);
      return;
    }
    row.seen = true;
    if (px > row.px) {
      this.find(`scrolls sideways at ${viewport}: ${overflow}, above the recorded ${row.text} px (grew)`);
    } else if (px < row.px) {
      this.find(`scrolls sideways at ${viewport}: ${overflow}, below the recorded ${row.text} px: shrink the row`);
    } else {
      this.baselinedSideways += 1;
      this.warn(`baselined sideways scroll: ${this.label}: at ${viewport} ${overflow}`);
    }
  }
}

// The script that sets the variant's attribute on <html> before the page's own
// scripts and first paint. <html> may not exist yet at document start, so it
// waits for it.
function attributeScript(attr) {
  return `(() => {
    const set = () => document.documentElement.setAttribute(${JSON.stringify(attr.name)}, ${JSON.stringify(attr.value)});
    if (document.documentElement) { set(); return; }
    new MutationObserver((records, observer) => {
      if (document.documentElement) { set(); observer.disconnect(); }
    }).observe(document, { childList: true });
  })();`;
}

// Rejects when Chrome is gone: its process ended, or puppeteer lost the
// connection. The pipe alone is not enough: a helper of the group that still
// holds it keeps it open after the browser process died, and a pending page
// operation then waits for its timeout instead of failing (site issue 59).
// True once a process has ended, by an exit code or by a signal.
function hasEnded(child) {
  return child.exitCode !== null || child.signalCode !== null;
}

function chromeGone(browser) {
  const gone = new Promise((resolve, reject) => {
    const child = browser.process();
    if (child && hasEnded(child)) {
      reject(new Error(`Chrome ended during the run (exit ${child.exitCode}, signal ${child.signalCode})`));
      return;
    }
    if (!browser.connected) {
      reject(new Error('Chrome disconnected during the run'));
      return;
    }
    child?.once('exit', (code, signal) => reject(new Error(`Chrome ended during the run (exit ${code}, signal ${signal})`)));
    browser.once('disconnected', () => reject(new Error('Chrome disconnected during the run')));
  });
  gone.catch(() => {}); // seen only while a check races it; the normal end is no error
  return gone;
}

// Chrome's own process, seen the moment puppeteer starts it (v17, forsgren#630).
// puppeteer.launch hands the process out only once the launch resolved, and the
// launch waits for Chrome's pipe to close, which a process holding a copy of the
// pipe (a helper of Chrome's group, a wrapper's child) delays as long as it
// lives. So the engine keeps the spawn of the executable it launches, for the
// launch only, and watches that process's own 'exit'. Puppeteer's module calls
// spawn on the shared child_process exports object, which is what is wrapped.
function watchSpawn(executablePath) {
  const childProcess = require('node:child_process');
  const original = childProcess.spawn;
  let seen;
  let lastLines = async () => [];
  const spawned = new Promise((resolve) => { seen = resolve; });
  childProcess.spawn = function spawnWatched(file, ...rest) {
    const child = original.call(this, file, ...rest);
    if (file === executablePath) {
      childProcess.spawn = original;
      lastLines = stderrTail(child);
      seen(child);
    }
    return child;
  };
  return { spawned, lastLines: () => lastLines(), restore: () => { childProcess.spawn = original; } };
}

// Chrome's last lines on stderr (v18): a Chrome that dies during the launch says
// why only there (on Linux a LOG(FATAL), seen as SIGABRT). Puppeteer pipes Chrome's
// stderr and reads it itself; this reads the same stream from the spawn on and
// keeps its end. Asked after the process's 'exit', it waits for the stream to
// close, at most STDERR_SETTLE_MS, since a helper may hold a copy of it.
const STDERR_TAIL_LINES = 20;
const STDERR_TAIL_BYTES = 16384;
const STDERR_SETTLE_MS = 1000;
function stderrTail(child) {
  let text = '';
  const closed = new Promise((resolve) => {
    if (!child.stderr) { resolve(); return; }
    child.stderr.on('data', (chunk) => { text = (text + chunk).slice(-STDERR_TAIL_BYTES); });
    child.stderr.once('close', resolve);
  });
  return async () => {
    await orTimeout(closed, STDERR_SETTLE_MS);
    return text.split('\n').map((line) => line.trimEnd()).filter(Boolean).slice(-STDERR_TAIL_LINES);
  };
}

// Rejects when Chrome's process ends before the launch resolved, naming it: its
// PID and its exit code or signal (v17). The process's own event, never a timer:
// the rejection is not held back for stderr; the FAIL line asks for its last
// lines once the release is over (v18, chromeSaid).
class ChromeDiedInLaunch extends Error {
  constructor(message, lastLines) {
    super(message);
    this.lastLines = lastLines;
  }
}
function diedDuringLaunch(spawn) {
  const death = spawn.spawned.then((child) => new Promise((resolve, reject) => {
    const died = (code, signal) => reject(new ChromeDiedInLaunch(`Chrome died during the launch (PID ${child.pid}, ${code === null ? `signal ${signal}` : `exit ${code}`})`, spawn.lastLines));
    if (hasEnded(child)) {
      died(child.exitCode, child.signalCode);
      return;
    }
    child.once('exit', died);
  }));
  death.catch(() => {}); // seen only while the launch races it; a later death is chromeGone's
  return death;
}

// The launch, or Chrome's death during it, whichever comes first (v17). The
// launch's own error may come first although Chrome died (v19): on Linux the
// closed pipe is read before the process's 'exit', and puppeteer.launch rejects
// with TargetCloseError. Chrome's process then has up to LAUNCH_EXIT_SETTLE_MS
// to be seen ending (its own 'exit' ends the wait): its death is named, with the
// launch's error kept beside it; a Chrome still alive leaves the error as it is.
const LAUNCH_EXIT_SETTLE_MS = 2000;
function launchOrDeath(launching, death) {
  let deathFirst = false;
  death.catch(() => { deathFirst = true; });
  const failed = launching.catch(async (error) => {
    if (deathFirst || !live.chrome) throw error;
    await rethrowAsDeath(error, death);
  });
  failed.catch(() => {}); // a death that won the race may make this reject later
  return Promise.race([failed, death]);
}

// The launch's own error, unless Chrome's process is seen ending within
// LAUNCH_EXIT_SETTLE_MS: then its death, with the launch's error kept beside it (v19).
async function rethrowAsDeath(error, death) {
  try {
    await orTimeout(death, LAUNCH_EXIT_SETTLE_MS);
  } catch (died) {
    died.launchError = error;
    throw died;
  }
  throw error;
}

// A check that loses the race to a dead Chrome may still reject later.
function unlessGone(work, gone) {
  work.catch(() => {});
  return Promise.race([work, gone]);
}

async function checkPage(run, variant, pagePath) {
  const page = await run.browser.newPage();
  await page.setViewport(VIEWPORT);
  // Fixed conditions: the machine's own colour scheme must not decide the result.
  await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: variant.scheme }]);
  if (variant.attr) await page.evaluateOnNewDocument(attributeScript(variant.attr));
  await page.setCacheEnabled(false);
  await page.setRequestInterception(true);
  await page.evaluateOnNewDocument(OBSERVE_SHIFTS);
  const check = new PageCheck(page, run, variant, pagePath);
  check.listen();
  try {
    await page.goto(run.origin + pagePath, { waitUntil: 'load', timeout: NAV_TIMEOUT_MS });
    // The CLS interval starts at the load (forsgren#377), before the document
    // and axe checks, whose duration is the machine's: read after them, a slow
    // machine saw shifts a fast one had not yet had.
    await check.checkLayoutShift();
    await check.checkDocument();
    await check.checkAxe();
    await check.checkSideways();
    await check.checkKeyboard();
  } catch (error) {
    check.find(`could not be checked: ${check.crash ?? error.message}`);
  }
  await (check.closing ?? page.close());
  return check;
}

// What main() has open, so that every way out closes it: the end, an error
// (release() in main's finally) and a signal (below). Whoever made the profile
// directory removes it.
// chrome is Chrome's process from its spawn on, launchDeath diedDuringLaunch's
// promise (v17).
const live = { browser: null, launching: null, chrome: null, launchDeath: null, server: null, profile: null, cloning: null, cloneBaseline: null };
const CLOSE_TIMEOUT_MS = 3000;
let releasing = null;

// Chrome's helper processes (GPU, network, renderers) belong to the process
// group of the browser, which puppeteer starts as its own group leader. The
// browser closing does not mean they are gone: one still running writes into
// the profile folder again after it was removed (site issue 59). So the
// whole group is killed, and the folder is removed only once the group is empty.
const GROUP_GONE_TIMEOUT_MS = 6000;

// A killed process is a zombie until its parent (or init, for a helper) has
// reaped it, and kill(-pgid, 0) still succeeds for it. On a loaded machine that
// takes seconds (site issue 60), so a group of zombies counts as gone.
function groupAlive(pgid) {
  try {
    process.kill(-pgid, 0);
  } catch (error) {
    return error.code === 'EPERM';
  }
  const listing = spawnSync('ps', ['-A', '-o', 'pgid=,stat='], { encoding: 'utf8' });
  if (listing.status !== 0) return true;
  return listing.stdout.split('\n').some((line) => {
    const [group, state] = line.trim().split(/\s+/);
    return Number(group) === pgid && !(state ?? '').startsWith('Z');
  });
}

async function endChromeGroup(pgid) {
  try { process.kill(-pgid, 'SIGKILL'); } catch { /* the group is already gone */ }
  const deadline = Date.now() + GROUP_GONE_TIMEOUT_MS;
  while (groupAlive(pgid)) {
    if (Date.now() > deadline) throw new Error(`Chrome processes of group ${pgid} still run ${GROUP_GONE_TIMEOUT_MS / 1000} s after SIGKILL`);
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
}

// A folder is removed without blocking the event loop (rmSync retries sleep up
// to 11 s inside the call); bounded by REMOVE_TIMEOUT_MS, and the reason is
// named when it runs out. A failed removal rejects: it is never a warning.
const REMOVE_TIMEOUT_MS = 3000;
async function removeFolder(folder, what) {
  const removed = fs.promises.rm(folder, { recursive: true, force: true, maxRetries: 10, retryDelay: 50 }).then(() => 'removed');
  removed.catch(() => {});
  const result = await orTimeout(removed, REMOVE_TIMEOUT_MS, 'late');
  if (result === 'late') throw new Error(`${what} ${folder} not removed within ${REMOVE_TIMEOUT_MS / 1000} s`);
}

// On macOS Chrome makes a clone of its app in a folder of about 1.4 GB
// (<per-user dir>/X/com.google.Chrome.code_sign_clone/code_sign_clone.<random>)
// and removes it only on a normal exit; a killed Chrome leaves it (estate issue
// 617). Nothing ties the folder to a process: the files in it are hard links
// of the app's own, so the open files of a process (lsof) name every clone, and
// the location does not follow TMPDIR. Other gates and the user's own Chrome
// run on the same machine and make folders there too, so a before/after listing
// alone could take another Chrome's folder. The folder is therefore this
// Chrome's only when all of these hold, and else it is left (stderr says so,
// the nightly cleanup takes it):
//   - exactly one folder is new since just before the launch, born after it;
//   - no other Chrome main process started from CLONE_WINDOW_MS before the
//     launch until now (any Chrome that starts makes a folder of its own);
//   - at removal the folder is still the same one (same inode and same birth
//     time: ext4 hands a freed inode out again, v19) and no process of this
//     Chrome's profile runs any more.
const CLONE_WINDOW_MS = 5000;
const CHROME_MAIN = /\.app\/Contents\/MacOS\/(Google Chrome|Chromium|Chrome)/;
const CLONE_NAME = /^code_sign_clone\.[A-Za-z0-9]+$/;
function cloneParent() {
  // Test seams (site issue 61), unset in every real run: a folder of the test's
  // own in place of the user's one, and a file in place of the ps listing, so
  // that another Chrome on the machine cannot change what a case proves.
  if (process.env.FORSGREN_GATE_CLONE_PARENT) return process.env.FORSGREN_GATE_CLONE_PARENT;
  if (process.platform !== 'darwin') return null;
  const run = spawnSync('getconf', ['DARWIN_USER_TEMP_DIR'], { encoding: 'utf8' });
  if (run.status !== 0 || !run.stdout.trim()) return null;
  return path.join(path.dirname(run.stdout.trim().replace(/\/+$/, '')), 'X', 'com.google.Chrome.code_sign_clone');
}
function cloneNames(parent) {
  try { return fs.readdirSync(parent).filter((name) => CLONE_NAME.test(name)); } catch { return []; }
}
// The clone folders that are not in the baseline listing: made since it.
function newCloneNames(baseline) {
  return cloneNames(baseline.parent).filter((name) => !baseline.names.has(name));
}
// Called just before the launch; null off macOS (no such folder, nothing to do).
function cloneBaseline() {
  const parent = cloneParent();
  return parent ? { parent, names: new Set(cloneNames(parent)), launchedAt: Date.now() } : null;
}
// ps etime is [[dd-]hh:]mm:ss.
function elapsedMs(etime) {
  const [days, clock] = etime.includes('-') ? etime.split('-') : ['0', etime];
  const parts = clock.split(':').map(Number);
  while (parts.length < 3) parts.unshift(0);
  return (((Number(days) * 24 + parts[0]) * 60 + parts[1]) * 60 + parts[2]) * 1000;
}
// The main processes of any Chrome (its .app executable without --type=) other
// than pid that started since sinceMs; null when ps cannot say.
function otherChromeStarts(sinceMs, pid) {
  const listing = process.env.FORSGREN_GATE_PS_LISTING
    ? { status: 0, stdout: fs.readFileSync(process.env.FORSGREN_GATE_PS_LISTING, 'utf8') }
    : spawnSync('ps', ['-A', '-o', 'pid=,etime=,command='], { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });
  if (listing.status !== 0) return null;
  const now = Date.now();
  return listing.stdout.split('\n').filter((line) => {
    const match = /^\s*(\d+)\s+(\S+)\s+(.*)$/.exec(line);
    if (!match || Number(match[1]) === pid) return false;
    if (!CHROME_MAIN.test(match[3]) || match[3].includes(' --type=')) return false;
    return now - elapsedMs(match[2]) >= sinceMs;
  });
}
// { folder, inode, born } for this Chrome's folder, { none: true } when the launch made no folder (v21), or { reason } for why it is left.
function identifyClone(baseline, pid) {
  const fresh = newCloneNames(baseline);
  if (fresh.length === 0) return { none: true };
  if (fresh.length !== 1) return { reason: `${fresh.length} new clone folders appeared during the launch (a Chrome of another process makes one too)` };
  const folder = path.join(baseline.parent, fresh[0]);
  const stat = fs.statSync(folder, { throwIfNoEntry: false });
  if (!stat || stat.birthtimeMs < baseline.launchedAt - 1000) return { reason: `${folder} was made before the launch` };
  const others = otherChromeStarts(baseline.launchedAt - CLONE_WINDOW_MS, pid);
  if (others === null) return { reason: 'ps could not list the Chrome processes' };
  if (others.length > 0) return { reason: 'another Chrome started during the launch, so the new clone folder may be its own' };
  return { folder, inode: stat.ino, born: stat.birthtimeMs };
}
// True while a process still runs with this profile folder (a launch that failed
// has no browser object to ask).
function chromeOfProfileRuns(profile) {
  if (!profile) return false;
  const listing = spawnSync('ps', ['-A', '-o', 'command='], { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });
  return listing.status !== 0 || listing.stdout.includes(`--user-data-dir=${profile}`);
}
// A helper of the gate's own Chrome may still be ending when the group is gone
// (a loaded machine): wait for it, bounded as the removal of a folder is.
async function profileChromeEnded(profile) {
  const deadline = Date.now() + REMOVE_TIMEOUT_MS;
  while (chromeOfProfileRuns(profile)) {
    if (Date.now() > deadline) return false;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  return true;
}
// Identified once, right after the launch (or at release when a signal came
// first), before this Chrome is ended.
function cloneOf(browser) {
  if (!live.cloneBaseline) return { reason: null };
  live.cloning ||= identifyClone(live.cloneBaseline, (browser?.process() ?? live.chrome)?.pid);
  return live.cloning;
}

// A signal before Chrome's spawn is seen finds no browser and no process yet:
// wait for the launch (bounded), so that this browser is closed too. A Chrome
// that died during the launch ends the wait at once (v17): its launch may wait
// for a pipe another process still holds. Once the spawn is seen, release()
// does not wait (v22): it ends Chrome's group at once.
async function launched() {
  if (!live.launching || live.chrome?.pid) return null;
  const launch = live.launching.catch(() => null);
  const ended = live.launchDeath ? Promise.race([launch, live.launchDeath.catch(() => null)]) : launch;
  return orTimeout(ended, 30000, null);
}

// Closes Chrome and removes what the run made, once, whoever calls first: Chrome
// and its process group ended, the server closed, the profile folder removed,
// then this Chrome's code-sign clone folder. A failed removal rejects.
function release() {
  releasing ||= (async () => {
    const { server, profile } = live;
    const browser = live.browser || await launched();
    const clone = cloneOf(browser);
    await endChrome(browser);
    if (server) server.close();
    // No Chrome process of the group is left, so nothing writes into the profile
    // any more; the retries cover only a slow file system.
    const failures = [];
    const attempt = async (folder, what) => { try { await removeFolder(folder, what); } catch (error) { failures.push(error.message); } };
    if (profile) await attempt(profile, 'profile folder');
    const kept = await releaseClone(clone, profile, attempt);
    if (!kept) reportNewClonesLeft();
    if (failures.length > 0) throw new Error(failures.join('; '));
  })();
  return releasing;
}

// Ends this run's Chrome: closes a browser that still runs, then kills its
// whole process group.
async function endChrome(browser) {
  if (!browser) {
    // No browser: Chrome died or hung during the launch. Its group is ended
    // all the same (v17), so a helper that holds its pipe or writes into the
    // profile goes with it.
    if (live.chrome?.pid) await endChromeGroup(live.chrome.pid);
    return;
  }
  const child = browser.process();
  if (!hasNothingToClose(browser, child)) {
    await orTimeout(browser.close().catch(() => {}), CLOSE_TIMEOUT_MS);
  }
  if (child?.pid) await endChromeGroup(child.pid);
}

// A browser that has ended, or whose connection is gone (puppeteer reports
// that before the process 'exit'), has nothing to close: close() on it
// only waits for its timeout, longer on a loaded machine.
function hasNothingToClose(browser, child) {
  return !browser.connected || Boolean(child && hasEnded(child));
}

// Every folder that is kept is named with its reason (site issue 63).
function leftForCleanup(reason) {
  console.error(`browser gate: the code-sign clone folder of this Chrome is left for the nightly cleanup (estate issue 617): ${reason}`);
}

// Only the folder identified for this Chrome, and only now that it is gone.
// True when a folder was kept (and said so).
async function releaseClone(clone, profile, attempt) {
  if (clone.folder) return releaseCloneFolder(clone, profile, attempt);
  if (clone.none) {
    console.error('browser gate: this Chrome made no code-sign clone (nothing to remove)');
    return false;
  }
  if (!clone.reason) return false;
  leftForCleanup(clone.reason);
  return true;
}

// The identified folder is removed when it is still the same folder and no
// process of this Chrome's profile runs any more; else it is kept. True when kept.
async function releaseCloneFolder(clone, profile, attempt) {
  const now = fs.statSync(clone.folder, { throwIfNoEntry: false });
  if (!now) return false; // Chrome removed it itself: nothing is kept
  if (!isSameFolder(now, clone)) {
    leftForCleanup(`${clone.folder} was replaced by another folder after the launch`);
    return true;
  }
  if (await profileChromeEnded(profile)) {
    await attempt(clone.folder, 'Chrome code-sign clone folder');
    return false;
  }
  leftForCleanup(`a process with ${profile} still runs ${REMOVE_TIMEOUT_MS / 1000} s after Chrome was ended; ${clone.folder} kept`);
  return true;
}

// Same inode and same birth time: ext4 hands a freed inode out again (v19).
function isSameFolder(stat, clone) {
  return stat.ino === clone.inode && stat.birthtimeMs === clone.born;
}

// A new folder that is still there and is not the one removed is kept too:
// the folder identified at the launch may have been another Chrome's, with
// this one's made later.
function reportNewClonesLeft() {
  if (!live.cloneBaseline) return;
  const remaining = newCloneNames(live.cloneBaseline);
  if (remaining.length > 0) leftForCleanup(`${remaining.length} new clone folder(s) remain in ${live.cloneBaseline.parent} (${remaining.join(', ')}), not the one identified at the launch`);
}

// A signal ends the run like an error would: close, remove, exit 128 + number.
for (const [name, code] of [['SIGINT', 130], ['SIGTERM', 143], ['SIGHUP', 129]]) {
  process.on(name, () => {
    release().then(() => exitAfterFlush(code), (error) => {
      console.error(`browser gate: cleanup after ${name} failed: ${error.message}`);
      exitAfterFlush(2);
    });
  });
}

// An error nobody caught (a timer, an event handler) ends the run like an error
// in main would, with a FAIL line that names it, exit 2, Chrome closed and the
// profile removed (v16). Without these node printed a bare stack and exited 1
// with Chrome and its profile left behind.
let dying = false;
for (const kind of ['uncaughtException', 'unhandledRejection']) {
  process.on(kind, (reason) => {
    if (dying) return;
    dying = true;
    const error = reason instanceof Error ? reason : new Error(String(reason));
    console.error(`FAIL: browser gate: uncaught error: ${error.message}`);
    console.error(error.stack || '');
    release().then(() => exitAfterFlush(2), (cleanup) => {
      console.error(`browser gate: cleanup after the uncaught error failed: ${cleanup.message}`);
      exitAfterFlush(2);
    });
  });
}

async function main() {
  const inputs = readInputs(process.argv.slice(2));
  const server = await serve(inputs.siteDir);
  live.server = server;
  const origin = `http://127.0.0.1:${server.address().port}`;
  let result;
  try {
    const browser = await launchChrome(inputs.executablePath);
    result = await checkEveryPage({ browser, origin, exceptions: inputs.exceptions, baseline: inputs.baseline }, inputs);
  } finally {
    await release();
  }
  report(result, inputs);
}

// The arguments and every file they name, read and checked before Chrome starts
// (a refused input is exit 2): the pages, exceptions, variants, baseline and Chrome.
function readInputs(args) {
  const [siteDir, manifestFile, exceptionsFile, baselineFile, variantsFile] = args;
  if (args.length < 5 || args.slice(0, 5).includes('')) die('usage: browser_gate.mjs <site-dir> <manifest.json> <exceptions.txt> <baseline.txt> <variants.txt>');
  if (!fs.statSync(siteDir, { throwIfNoEntry: false })?.isDirectory()) die(`site dir not found: ${siteDir}`);
  const pages = readPages(manifestFile);
  const exceptions = readExceptions(exceptionsFile);
  const variants = readVariants(variantsFile);
  const baseline = readBaseline(baselineFile, variants);
  return { siteDir, pages, exceptions, variants, baseline, executablePath: chromePath() };
}

// Chrome launched on a fresh profile, watched from its spawn on; resolves to
// the browser, or rejects when Chrome died during the launch (v17).
async function launchChrome(executablePath) {
  live.profile = fs.mkdtempSync(path.join(os.tmpdir(), 'browser-gate-'));
  live.cloneBaseline = cloneBaseline();
  const spawn = watchSpawn(executablePath);
  spawn.spawned.then((child) => { live.chrome = child; });
  live.launchDeath = diedDuringLaunch(spawn);
  live.launching = puppeteer.launch({
    executablePath,
    headless: true,
    userDataDir: live.profile,
    args: CHROME_ARGS,
    env: { PATH: '/usr/bin:/bin', HOME: live.profile, TMPDIR: live.profile, LANG: 'C' },
    // The signals are handled below, once, with the profile; the pipe makes
    // Chrome end by itself when this process dies without a chance to close it.
    handleSIGINT: false,
    handleSIGTERM: false,
    handleSIGHUP: false,
    pipe: true,
    // The initial page is not waited for: puppeteer waits 30 s for it even
    // when Chrome has died meanwhile. The pages are opened with newPage, and
    // the watch below is attached as soon as the launch resolves (v6).
    waitForInitialPage: false,
  });
  live.launching.catch(() => {}); // a launch left behind by a dead Chrome may reject later
  // A Chrome that dies during the launch ends it at once (v17), whoever holds
  // its pipe: the launch alone would wait for that pipe to close.
  try {
    live.browser = await launchOrDeath(live.launching, live.launchDeath);
  } finally {
    spawn.restore();
  }
  // Test seam (site issue 61): the self-test slows only the gate through a
  // module it names here. Unset, as in every real run, nothing happens.
  if (process.env.FORSGREN_GATE_BROWSER_HOOK) require(process.env.FORSGREN_GATE_BROWSER_HOOK)(live.browser);
  await cloneOf(live.browser);
  return live.browser;
}

// Every page in every variant, one at a time; a Chrome that is gone ends the
// run at once. Resolves to the checks and the browser's version.
async function checkEveryPage(run, { pages, variants }) {
  const gone = chromeGone(run.browser);
  const version = await unlessGone(run.browser.version(), gone);
  const checks = [];
  for (const variant of variants.values()) {
    for (const pagePath of pages) checks.push(await unlessGone(checkPage(run, variant, pagePath), gone));
  }
  return { checks, version };
}

// The findings of every page and every row that matched nothing, exit 1; or
// the warnings and the OK line.
function report({ checks, version }, { pages, variants, exceptions, baseline }) {
  const findings = checks.flatMap((check) => check.findings);
  findings.push(...staleExceptions(exceptions), ...staleBaselineRows(baseline));
  const warnings = checks.flatMap((check) => check.warnings);
  if (warnings.length > 0) console.log(warnings.join('\n'));
  if (findings.length > 0) {
    console.log(findings.join('\n'));
    exitAfterFlush(1);
    return;
  }
  const sum = (key) => checks.reduce((total, check) => total + check[key], 0);
  const clsWorst = Math.max(...checks.map((check) => check.cls));
  console.log(
    `OK: browser gate: ${pages.length} pages x ${variants.size} variants (${[...variants.keys()].join(', ')}), ${checks.length} checks, axe serious+critical 0 new (${sum('baselinedAxe')} axe findings baselined, ${sum('nonGating')} moderate or minor not gated), ` +
    `doctype and charset present, console errors 0, failed requests 0 (${sum('excepted')} excepted), ` +
    `${sum('externalBlocked')} external requests blocked (listed), ` +
    `CLS worst ${clsWorst} (${sum('baselinedCls')} pages with a baselined CLS; each page also loaded once in ${deliveryWords}), ` +
    `no new sideways scroll at ${sizesText()} (${sum('baselinedSideways')} baselined), ` +
    `Tab walk: ${sum('keyboardStops')} stops, no new keyboard finding (${sum('baselinedKeyboard')} baselined) ` +
    `(viewport ${VIEWPORT.width}x${VIEWPORT.height}, ${version}, interval ${CLS_INTERVAL_MS} ms)`,
  );
}

// Exception rows that matched nothing: every row must match something.
function staleExceptions(exceptions) {
  const unused = (rows) => [...rows].filter(([, row]) => !row.used);
  return [
    ...unused(exceptions.resources).map(([resource, row]) => `FAIL: exception ${resource} matched nothing (${row.reason}); remove it`),
    ...unused(exceptions.externals).map(([prefix, row]) => `FAIL: stale external exception: ${prefix} was requested by no page (${row.reason}); remove it`),
  ];
}

// Baseline rows whose finding is gone: the baseline only shrinks. Each kind of
// row names itself and says what is no longer there.
function staleBaselineRows(baseline) {
  const unseen = (rows, gone) => [...rows.values()].filter((row) => !row.seen).map((row) => `FAIL: stale baseline row: ${gone(row)}; remove it`);
  return [
    ...unseen(baseline.axeRows, (row) => `${row.key} is no longer found`),
    ...unseen(baseline.clsRows, (row) => `cls|${row.variant}|${row.page}|${row.text} was not measured`),
    ...unseen(baseline.sidewaysRows, (row) => `${row.key}|${row.text} no longer scrolls sideways`),
    ...staleKeyboardFindings(baseline),
  ];
}

// What a Chrome that died during the launch wrote last on stderr (v18), and the
// launch's own error when it came first (v19).
function chromeSaid(lines, launchError) {
  const said = lines.length === 0 ? ' (Chrome wrote nothing on stderr)' : `\nChrome's last lines on stderr:\n${lines.map((line) => `  ${line}`).join('\n')}`;
  return launchError ? `${said}\nThe launch's own error, which came first: ${launchError.name}: ${launchError.message}` : said;
}

main().catch(async (error) => {
  if (error instanceof ChromeDiedInLaunch) {
    console.error(`FAIL: browser gate: ${error.message}${chromeSaid(await error.lastLines(), error.launchError)}`);
  } else {
    console.error(`browser-gate: ${error.stack || error.message}`);
  }
  exitAfterFlush(2);
});
