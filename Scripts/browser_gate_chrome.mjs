// canon: browser_gate_chrome v28 (a module of the browser gate's engine, copied byte for byte with Scripts/browser_gate.mjs)
//
// Chrome in the browser gate's engine: finding it, launching it bare and
// watched from its spawn on, noticing its death, and the release on every way
// out (Chrome and its process group ended, the server closed, the profile
// folder and Chrome's code-sign clone folder removed). What the run has open
// is in `live`. No side effect on import: the signal handlers and the
// uncaught-error handlers are installed by Scripts/browser_gate.mjs.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import childProcess, { spawnSync } from 'node:child_process';
import { die, exitAfterFlush, noop, orTimeout } from './browser_gate_basics.mjs';

const CHROME_CANDIDATES = [
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/usr/bin/google-chrome',
  '/usr/bin/google-chrome-stable',
  '/usr/bin/chromium',
  '/usr/bin/chromium-browser',
];
// Chrome runs the pages' own scripts, so it is launched as bare as it goes:
// a fresh empty profile (made here, removed after), a scrubbed environment
// (no token, no SSH agent, no HOME of the user), the sandbox ON (no
// --no-sandbox), no extensions or background services, and a resolver that
// answers only 127.0.0.1, so a name never reaches a DNS server. The request
// interception of the page check is the second wall: a request that leaves
// loopback is red.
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

// What the run has open, so that every way out closes it: the end, an error
// (release() in main's finally) and a signal. Whoever made the profile
// directory removes it.
// chrome is Chrome's process from its spawn on, launchDeath diedDuringLaunch's
// promise (v17).
export const live = { browser: null, launching: null, chrome: null, launchDeath: null, server: null, profile: null, cloning: null, cloneBaseline: null };
const CLOSE_TIMEOUT_MS = 3000;
let releasing = null;

export function chromePath() {
  const named = process.env.FORSGREN_CHROME;
  if (named) {
    if (!fs.existsSync(named)) die(`FORSGREN_CHROME does not exist: ${named}`);
    return named;
  }
  const found = CHROME_CANDIDATES.find((candidate) => fs.existsSync(candidate));
  if (!found) die('no Chrome found (set FORSGREN_CHROME, or install Google Chrome)');
  return found;
}

// Rejects when Chrome is gone: its process ended, or puppeteer lost the
// connection. The pipe alone is not enough: a helper of the group that still
// holds it keeps it open after the browser process died, and a pending page
// operation then waits for its timeout instead of failing (site issue 59).
// True once a process has ended, by an exit code or by a signal.
const hasExited = (child) => child.exitCode !== null;
const hasBeenSignalled = (child) => child.signalCode !== null;
function hasEnded(child) {
  return hasExited(child) || hasBeenSignalled(child);
}

export function chromeGone(browser) {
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
  gone.catch(noop); // seen only while a check races it; the normal end is no error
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
export class ChromeDiedInLaunch extends Error {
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
  death.catch(noop); // seen only while the launch races it; a later death is chromeGone's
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
  const failed = launching.catch((error) => {
    if (deathFirst) throw error;
    return launchErrorOrDeath(error, death);
  });
  failed.catch(noop); // a death that won the race may make this reject later
  return Promise.race([failed, death]);
}

// The launch's own error, unless Chrome's process is seen ending within
// LAUNCH_EXIT_SETTLE_MS: then its death, with the launch's error kept beside it (v19).
async function launchErrorOrDeath(error, death) {
  if (!live.chrome) throw error;
  try {
    await orTimeout(death, LAUNCH_EXIT_SETTLE_MS);
  } catch (died) {
    died.launchError = error;
    throw died;
  }
  throw error;
}

// Chrome launched on a fresh profile, watched from its spawn on; resolves to
// the browser, or rejects when Chrome died during the launch (v17). tools are
// puppeteer and the engine's require (for the test seam).
export async function launchChrome({ puppeteer, require }, executablePath) {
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
    // The signals are handled by the engine, once, with the profile; the pipe makes
    // Chrome end by itself when this process dies without a chance to close it.
    handleSIGINT: false,
    handleSIGTERM: false,
    handleSIGHUP: false,
    pipe: true,
    // The initial page is not waited for: puppeteer waits 30 s for it even
    // when Chrome has died meanwhile. The pages are opened with newPage, and
    // the watch is attached as soon as the launch resolves (v6).
    waitForInitialPage: false,
  });
  live.launching.catch(noop); // a launch left behind by a dead Chrome may reject later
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

// What a Chrome that died during the launch wrote last on stderr (v18), and the
// launch's own error when it came first (v19).
export function chromeSaid(lines, launchError) {
  const said = lines.length === 0 ? ' (Chrome wrote nothing on stderr)' : `\nChrome's last lines on stderr:\n${lines.map((line) => `  ${line}`).join('\n')}`;
  return launchError ? `${said}\nThe launch's own error, which came first: ${launchError.name}: ${launchError.message}` : said;
}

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
    const [group, state = ''] = line.trim().split(/\s+/);
    return Number(group) === pgid && !state.startsWith('Z');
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
  removed.catch(noop);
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
// The ps listing of the processes: a file of the test in its place (a seam).
function psListing() {
  if (process.env.FORSGREN_GATE_PS_LISTING) return { status: 0, stdout: fs.readFileSync(process.env.FORSGREN_GATE_PS_LISTING, 'utf8') };
  return spawnSync('ps', ['-A', '-o', 'pid=,etime=,command='], { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });
}
// The main processes of any Chrome (its .app executable without --type=) other
// than pid that started since sinceMs; null when ps cannot say.
function otherChromeStarts(sinceMs, pid) {
  const listing = psListing();
  if (listing.status !== 0) return null;
  const now = Date.now();
  return listing.stdout.split('\n').filter((line) => {
    const match = /^\s*(\d+)\s+(\S+)\s+(.*)$/.exec(line);
    if (!match || Number(match[1]) === pid) return false;
    if (!CHROME_MAIN.test(match[3]) || match[3].includes(' --type=')) return false;
    return now - elapsedMs(match[2]) >= sinceMs;
  });
}
// The reason another Chrome may own the new folder, or null when none does.
function otherChromeReason(baseline, pid) {
  const others = otherChromeStarts(baseline.launchedAt - CLONE_WINDOW_MS, pid);
  if (others === null) return 'ps could not list the Chrome processes';
  return others.length > 0 ? 'another Chrome started during the launch, so the new clone folder may be its own' : null;
}
// True when the folder is missing or was made before the launch.
function madeBeforeLaunch(stat, baseline) {
  if (!stat) return true;
  return stat.birthtimeMs < baseline.launchedAt - 1000;
}
// { folder, inode, born } for this Chrome's folder, { none: true } when the launch made no folder (v21), or { reason } for why it is left.
function identifyClone(baseline, pid) {
  const fresh = newCloneNames(baseline);
  if (fresh.length === 0) return { none: true };
  if (fresh.length !== 1) return { reason: `${fresh.length} new clone folders appeared during the launch (a Chrome of another process makes one too)` };
  const folder = path.join(baseline.parent, fresh[0]);
  const stat = fs.statSync(folder, { throwIfNoEntry: false });
  if (madeBeforeLaunch(stat, baseline)) return { reason: `${folder} was made before the launch` };
  const shared = otherChromeReason(baseline, pid);
  if (shared) return { reason: shared };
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
export function release() {
  releasing ||= releaseAll();
  return releasing;
}

async function releaseAll() {
  const { server, profile } = live;
  const browser = live.browser || await launched();
  const clone = cloneOf(browser);
  await endChrome(browser);
  if (server) server.close();
  // No Chrome process of the group is left, so nothing writes into the profile
  // any more; the retries cover only a slow file system.
  const failures = [];
  const attempt = removalAttempt(failures);
  if (profile) await attempt(profile, 'profile folder');
  const kept = await releaseClone(clone, profile, attempt);
  if (!kept) reportNewClonesLeft();
  if (failures.length > 0) throw new Error(failures.join('; '));
}

// A removal that names its failure in failures instead of throwing.
function removalAttempt(failures) {
  return async (folder, what) => {
    try {
      await removeFolder(folder, what);
    } catch (error) {
      failures.push(error.message);
    }
  };
}

// A browser that has ended, or whose connection is gone (puppeteer reports
// that before the process 'exit'), has nothing to close: close() on it
// only waits for its timeout, longer on a loaded machine.
function processEnded(browser) {
  const child = browser.process();
  return Boolean(child) && hasEnded(child);
}
function needsClose(browser) {
  if (!browser.connected) return false;
  return !processEnded(browser);
}

// Closes a browser that still runs (bounded).
async function closeBrowser(browser) {
  if (needsClose(browser)) await orTimeout(browser.close().catch(noop), CLOSE_TIMEOUT_MS);
}

// Ends this run's Chrome: closes a browser that still runs, then kills its
// whole process group. With no browser Chrome died or hung during the launch:
// its group is ended all the same (v17), so a helper that holds its pipe or
// writes into the profile goes with it.
async function endChrome(browser) {
  if (browser) await closeBrowser(browser);
  const child = browser ? browser.process() : live.chrome;
  if (child?.pid) await endChromeGroup(child.pid);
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

// The folder is the one identified at the launch: same inode and same birth
// time (ext4 hands a freed inode out again, v19).
function isSameFolder(now, clone) {
  if (now.ino !== clone.inode) return false;
  return now.birthtimeMs === clone.born;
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

// A new folder that is still there and is not the one removed is kept too:
// the folder identified at the launch may have been another Chrome's, with
// this one's made later.
function reportNewClonesLeft() {
  if (!live.cloneBaseline) return;
  const remaining = newCloneNames(live.cloneBaseline);
  if (remaining.length > 0) leftForCleanup(`${remaining.length} new clone folder(s) remain in ${live.cloneBaseline.parent} (${remaining.join(', ')}), not the one identified at the launch`);
}

// Closes and removes what the run has open, then exits with the code; a failed
// cleanup is named and exits 2.
export function exitAfterRelease(code, cause) {
  release().then(() => exitAfterFlush(code), (error) => {
    console.error(`browser gate: cleanup after ${cause} failed: ${error.message}`);
    exitAfterFlush(2);
  });
}
