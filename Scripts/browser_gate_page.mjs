// canon: browser_gate_page v28 (a module of the browser gate's engine, copied byte for byte with Scripts/browser_gate.mjs)
//
// The code of the browser gate's engine that runs in the page: the Tab walk's
// functions, the sideways measurement, the paint state of the delayed load, the
// script that observes layout shifts and the script that sets a variant's
// attribute. Each page function is sent to the browser as its own text
// (Function.toString, see inPage and puppeteer's evaluate), so each is
// self-contained: it names only what the page has (document, window,
// getComputedStyle, CSS, ...) and the other functions sent with it. No side
// effect on import.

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
export function measureSideways() {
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

// The style facts of a focus indicator (in the page): a border side as text,
// 'none' when it is not drawn.
function keyboardBorderSide(style, name) {
  const [line, width, color] = ['style', 'width', 'color'].map((part) => style.getPropertyValue(`border-${name}-${part}`));
  if (line === 'none') return 'none';
  return width === '0px' ? 'none' : [line, width, color].join(' ');
}

// The style facts a visible focus indicator can be made of, as plain data (in the
// page); box is the element's box in the document, in whole pixels.
function keyboardStyle(element) {
  const style = getComputedStyle(element);
  const box = element.getBoundingClientRect();
  // The outline as text, 'none' when it is not drawn.
  const drawn = style.outlineStyle !== 'none' && style.outlineWidth !== '0px';
  return {
    outline: drawn ? [style.outlineStyle, style.outlineWidth, style.outlineColor, style.outlineOffset].join(' ') : 'none',
    boxShadow: style.boxShadow,
    borders: ['top', 'right', 'bottom', 'left'].map((name) => keyboardBorderSide(style, name)).join(' / '),
    backgroundColor: style.backgroundColor,
    color: style.color,
    textDecoration: [style.textDecorationLine, style.textDecorationStyle, style.textDecorationColor, style.textDecorationThickness].join(' '),
    opacity: style.opacity,
    transform: style.transform,
    box: [box.left + window.scrollX, box.top + window.scrollY, box.width, box.height].map((value) => Math.round(value)).join(' '),
  };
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
    const classes = [...node.classList].map((name) => `.${CSS.escape(name)}`).join('');
    parts.unshift(node.localName + classes + selectorPosition(node));
  }
  return parts.join(' > ');
}

// Displayed, visible, not disabled and not inert (in the page).
function isTabEnabled(element) {
  if (!element.checkVisibility({ checkVisibilityCSS: true, visibilityProperty: true })) return false;
  return !element.matches(':disabled') && !element.closest('[inert]');
}

// A tabindex below 0 takes the element out of the Tab order (in the page).
function hasNegativeTabindex(element) {
  const tabindex = element.getAttribute('tabindex');
  if (tabindex === null) return false;
  return Number.parseInt(tabindex, 10) < 0;
}

// Inside a closed details, except the details' own summary (in the page).
function isInClosedDetails(element) {
  const closed = element.closest('details:not([open])');
  if (!closed) return false;
  if (element.localName !== 'summary') return true;
  return element.parentElement !== closed;
}

// Tab can reach the element (in the page).
function isTabReachable(element) {
  return isTabEnabled(element) && isInTabOrder(element);
}

// Not taken out of the Tab order, not hidden in a closed details, and, for a
// summary, the first one of its details (in the page).
function isInTabOrder(element) {
  if (hasNegativeTabindex(element) || isInClosedDetails(element)) return false;
  if (element.localName !== 'summary') return true;
  return element.parentElement?.querySelector(':scope > summary') === element;
}

// An input of type radio that has a name (in the page).
function isNamedRadio(element) {
  if (element.localName !== 'input') return false;
  return element.type === 'radio' && Boolean(element.name);
}

// The group of an input of type radio that has a name: one Tab stop (the arrow
// keys move inside it); null for any other element (in the page).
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

export { keyboardSetup, keyboardStop, keyboardEnd };

export const KEYBOARD_PAGE_FUNCTIONS = [
  keyboardBorderSide, keyboardStyle, selectorPosition, selectorOf,
  isTabEnabled, hasNegativeTabindex, isInClosedDetails, isTabReachable, isInTabOrder, isNamedRadio, radioGroup,
  holdsInnerStops, keyboardCandidates, keyboardSetup, keyboardStop, keyboardEnd,
];

// The script that runs one of the walk's page functions with all of them in reach.
export const inPage = (entry) => `(() => {\n${KEYBOARD_PAGE_FUNCTIONS.map(String).join('\n')}\nreturn ${entry.name}();\n})()`;

// Run in the page of the delayed load (v8): 'previous' while the document is
// still the one of the load before, 'held' when its first-paint hold waits for
// an element that is not parsed yet, 'painted' after two animation frames.
export function paintState(previousOrigin) {
  if (performance.timeOrigin === previousOrigin) return 'previous';
  const hold = document.querySelector('link[rel="expect"][blocking~="render"]');
  if (hold) {
    const id = decodeURIComponent((hold.getAttribute('href') || '').replace(/^#/, ''));
    if (!document.getElementById(id)) return 'held';
  }
  return new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve('painted'))));
}

export const OBSERVE_SHIFTS = `
  window.__shifts = [];
  new PerformanceObserver((list) => {
    for (const entry of list.getEntries()) {
      if (!entry.hadRecentInput) window.__shifts.push(entry.value);
    }
  }).observe({ type: 'layout-shift', buffered: true });
`;

// The script that sets the variant's attribute on <html> before the page's own
// scripts and first paint. <html> may not exist yet at document start, so it
// waits for it.
export function attributeScript(attr) {
  return `(() => {
    const set = () => document.documentElement.setAttribute(${JSON.stringify(attr.name)}, ${JSON.stringify(attr.value)});
    if (document.documentElement) { set(); return; }
    new MutationObserver((records, observer) => {
      if (document.documentElement) { set(); observer.disconnect(); }
    }).observe(document, { childList: true });
  })();`;
}
