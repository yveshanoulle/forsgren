// canon: browser_gate_basics v28 (a module of the browser gate's engine, copied byte for byte with Scripts/browser_gate.mjs)
//
// The few things every module of the browser gate's engine shares: the
// viewports, the exit helpers, the refusal of an input and the race against a
// timer. No side effect on import; nothing here knows a page, a baseline or
// Chrome.

import fs from 'node:fs';

export const VIEWPORT = { width: 1280, height: 800, deviceScaleFactor: 1 };
// The widths sideways scrolling is measured at (forsgren#350): a laptop and a
// phone. The first is VIEWPORT, the one the other checks use.
// v24 (forsgren#747): and the 1280 px window at 200 percent and at 400 percent
// zoom, 640 and 320 px wide (AnySurfer's zoom test).
export const SIDEWAYS_VIEWPORTS = [
  VIEWPORT,
  { width: 390, height: 844, deviceScaleFactor: 1 },
  { width: 640, height: 800, deviceScaleFactor: 1 },
  { width: 320, height: 568, deviceScaleFactor: 1 },
];
export const sizeOf = (viewport) => `${viewport.width}x${viewport.height}`;
// Does nothing: a rejection that is seen elsewhere, a settle that waits for nothing.
export const noop = () => {};

// Ends the process with <code> once what was written to stdout and stderr has
// been taken (v16). On a pipe node writes asynchronously, and process.exit()
// drops what the pipe has not taken yet: the site run of estate issue 629 ended
// after 8192 bytes, in the middle of a line, with no FAIL line. Every exit that
// follows a write goes through here. Writes complete in order, so the callback
// of an empty write is the end of the ones before it.
export function exitAfterFlush(code) {
  process.exitCode = code;
  process.stdout.write('', () => process.stderr.write('', () => process.exit(code)));
}

// die: a refused input, at the start of the run, where nothing is queued yet
// and the code after it must not run: the message is written synchronously.
export function die(message) {
  try {
    fs.writeSync(2, `browser-gate: ${message}\n`);
  } catch {
    console.error(`browser-gate: ${message}`);
  }
  process.exit(2);
}

// The work, or a time limit, whichever comes first (v20): the work's value or
// its rejection, or, once ms passed, timedOut (undefined when not given). The
// timer is cleared however the race ends, so it never keeps node alive. Every
// race of the engine against a timer goes through it; none rejects on the timer.
export async function orTimeout(work, ms, timedOut) {
  let timer;
  const late = new Promise((resolve) => { timer = setTimeout(resolve, ms, timedOut); });
  try {
    return await Promise.race([work, late]);
  } finally {
    clearTimeout(timer);
  }
}
