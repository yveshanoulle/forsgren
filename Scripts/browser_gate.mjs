// canon: browser_gate v28
// v28 (Code Health, no behaviour change): the engine is now five files that are copied together, byte for byte: Scripts/browser_gate.mjs (the main run, the server, the page checks and the report), Scripts/browser_gate_page.mjs (the code that runs in the page: the Tab walk's functions, the sideways measurement, the paint state, the scripts sent to the page; each function is still sent as its own text and is self-contained), Scripts/browser_gate_baseline.mjs (the closed-format exceptions, variants and baseline files and the stale rows), Scripts/browser_gate_chrome.mjs (Chrome's launch, its death, the release and the code-sign clone folder) and Scripts/browser_gate_basics.mjs (the viewports, die, exitAfterFlush, orTimeout). No module has side effects on import. Code moved, nothing was merged: each module has fewer than 90 functions and fewer than 1000 lines. The merges of v27 that raised complexity are undone: endChrome and launchOrDeath are small named steps again (closeBrowser, needsClose, launchErrorOrDeath, releaseAll, removalAttempt), as are readVariants (variantOf), identifyClone (madeBeforeLaunch, otherChromeReason), the server's answer (asksForPieces), the delayed-delivery override (isOwnNavigation) and the page side (isNamedRadio), and every if, ternary and loop condition has at most one && or || (a named predicate where it had more). Every function has a cyclomatic complexity of 6 or less, counting its inner functions. The mutation proofs of Scripts/test_gate_browser.sh name the file that now holds the line they change.
// v27 (Code Health, no behaviour change): the number of functions in the engine is brought down (about 164 to 137 by a plain count of function lines) without bringing back any smell the v24 to v26 split removed: tiny one-use helpers are written where they are used (the CLS number test, the file test, the pieces test, the finding line, the loopback test, the page navigation test, the folder identity test, the nothing-to-close test, the widths text, the keyboard box, outline, class list, tab shown and named radio tests of the page side, the summary stop test, the stale keyboard rows, the launch death rethrow), a page's events are registered from one table, the baseline row kinds are read through one table (ROW_READERS), the signal and uncaught-error exits share exitAfterRelease, and the empty function is one noop. Every function keeps a cyclomatic complexity of 8 or less, at most 4 parameters and no complex conditional. The mutation proofs C, Kd and Cr of Scripts/test_gate_browser.sh name the new lines.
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
//   v28 = v27 as five files (Code Health, no behaviour change; see the top of
//        the file).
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
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { VIEWPORT, SIDEWAYS_VIEWPORTS, sizeOf, noop, die, exitAfterFlush, orTimeout } from './browser_gate_basics.mjs';
import { readExceptions, readVariants, readBaseline, staleExceptions, staleBaselineRows, axeKey, clsKey, sidewaysKey, keyboardKey } from './browser_gate_baseline.mjs';
import { chromePath, chromeGone, chromeSaid, ChromeDiedInLaunch, launchChrome, release, exitAfterRelease, live } from './browser_gate_chrome.mjs';
import { inPage, keyboardSetup, keyboardStop, keyboardEnd, measureSideways, paintState, OBSERVE_SHIFTS, attributeScript } from './browser_gate_page.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = process.env.FORSGREN_NODE_ROOT || path.resolve(here, '..');
const require = createRequire(path.join(root, 'package.json'));
const puppeteer = require('puppeteer-core');
const axe = require('axe-core');

// An overflow in whole pixels scrolls sideways when it is above 0.
const scrollsSideways = (px) => px > 0;
// The layout-shift measurement: this many cold loads, each read after this
// interval. The defaults are the real gate. A self-test case that never asserts
// on layout shift shortens them through the environment (forsgren#247); an unset
// variable keeps the default, an unusable one stops the gate (exit 2).
function envPositive(name, fallback) {
  const raw = process.env[name];
  if (raw === undefined) return fallback;
  if (raw === '') return fallback;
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
// How two CLS values are compared (exactly).
const compared = (value) => value;
const GATING_IMPACTS = ['serious', 'critical'];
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
  return isInside(base, file) && isFile(file) ? file : null;
}

const isInside = (base, file) => file === base || file.startsWith(base + path.sep);
// A path the server answers: one that exists and is a file, never a folder.
const isFile = (file) => fs.existsSync(file) && fs.statSync(file).isFile();

// Whether the request asks for the delayed delivery of an HTML page (v7).
function asksForPieces(type, request) {
  if (type !== 'text/html') return false;
  return request.headers[DELIVERY_HEADER] === DELIVERY_PIECED;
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
  if (asksForPieces(type, request)) {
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
const delivery = { settle: noop };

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

// The Tab walk (v24, forsgren#747): its page-side functions are in
// Scripts/browser_gate_page.mjs; the judgements below run here.

// A video or audio with controls, and a date, time, datetime-local, month or
// week input, take several Tab stops of the browser's own inside one element
// (v25): the walk keeps pressing Tab while focus stays on one, up to
// INNER_STOPS_MAX more presses; focus that still has not left is the trap it was.
const INNER_STOPS_MAX = 50;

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

// One page's findings. `used` collects the exception rows that matched.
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
    // A finding line, once.
    const line = `FAIL: ${this.label}: ${text}`;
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
    const judges = { response: 'judgeResponse', requestfailed: 'judgeFailedRequest', console: 'judgeConsole', request: 'route', error: 'rendererEnded' };
    for (const [event, judge] of Object.entries(judges)) page.on(event, (subject) => this[judge](subject));
    page.on('pageerror', (error) => this.find(`page error: ${error.message}`));
  }

  // The page's renderer ended (v23); puppeteer says so only through
  // the page's 'error' event, and a call pending on the page would wait for its
  // protocol timeout (180 s). The page is closed at once, so those calls fail
  // now, and the reason is kept for the finding.
  rendererEnded(error) {
    if (this.crash) return;
    this.crash = `its renderer ended during the check (${error.message})`;
    this.closing = this.page.close().catch(noop);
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
    // The site itself, or a URL that needs no network, goes on.
    if ([this.origin, 'data:', 'about:'].some((prefix) => url.startsWith(prefix))) {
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

  // The overrides of a request to the site: on the delayed-delivery load, the
  // page's own navigation asks for the pieces; anything else goes unchanged.
  delivery(request) {
    if (!this.pieced) return undefined;
    if (!this.isOwnNavigation(request)) return undefined;
    return { headers: { ...request.headers(), [DELIVERY_HEADER]: DELIVERY_PIECED } };
  }

  // Only the navigation of the page itself, not of a frame inside it.
  isOwnNavigation(request) {
    if (!request.isNavigationRequest()) return false;
    return request.frame() === this.page.mainFrame();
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
      delivery.settle = noop;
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
      // Focus stayed on the element of the stop before, as it does while Tab goes
      // through the browser's own controls inside it (v25).
      if (!(stop.inner === true && stops[stops.length - 1] === stop.index)) return { stop, ended: walkEnd(stops, stop.left ? null : stop.index) };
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

// A check that loses the race to a dead Chrome may still reject later.
function unlessGone(work, gone) {
  work.catch(noop);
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

// A signal ends the run like an error would: close, remove, exit 128 + number.
for (const [name, code] of [['SIGINT', 130], ['SIGTERM', 143], ['SIGHUP', 129]]) {
  process.on(name, () => exitAfterRelease(code, name));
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
    exitAfterRelease(2, 'the uncaught error');
  });
}

async function main() {
  const inputs = readInputs(process.argv.slice(2));
  const server = await serve(inputs.siteDir);
  live.server = server;
  const origin = `http://127.0.0.1:${server.address().port}`;
  let result;
  try {
    const browser = await launchChrome({ puppeteer, require }, inputs.executablePath);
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
  // "a, b, c and d": the widths as the OK line says them.
  const sizes = SIDEWAYS_VIEWPORTS.map(sizeOf);
  const sizesText = `${sizes.slice(0, -1).join(', ')} and ${sizes[sizes.length - 1]}`;
  const sum = (key) => checks.reduce((total, check) => total + check[key], 0);
  const clsWorst = Math.max(...checks.map((check) => check.cls));
  console.log(
    `OK: browser gate: ${pages.length} pages x ${variants.size} variants (${[...variants.keys()].join(', ')}), ${checks.length} checks, axe serious+critical 0 new (${sum('baselinedAxe')} axe findings baselined, ${sum('nonGating')} moderate or minor not gated), ` +
    `doctype and charset present, console errors 0, failed requests 0 (${sum('excepted')} excepted), ` +
    `${sum('externalBlocked')} external requests blocked (listed), ` +
    `CLS worst ${clsWorst} (${sum('baselinedCls')} pages with a baselined CLS; each page also loaded once in ${deliveryWords}), ` +
    `no new sideways scroll at ${sizesText} (${sum('baselinedSideways')} baselined), ` +
    `Tab walk: ${sum('keyboardStops')} stops, no new keyboard finding (${sum('baselinedKeyboard')} baselined) ` +
    `(viewport ${VIEWPORT.width}x${VIEWPORT.height}, ${version}, interval ${CLS_INTERVAL_MS} ms)`,
  );
}

main().catch(async (error) => {
  if (error instanceof ChromeDiedInLaunch) {
    console.error(`FAIL: browser gate: ${error.message}${chromeSaid(await error.lastLines(), error.launchError)}`);
  } else {
    console.error(`browser-gate: ${error.stack || error.message}`);
  }
  exitAfterFlush(2);
});
