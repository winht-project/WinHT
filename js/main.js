'use strict';

const windowManager = new WindowManager(document.getElementById('desktop'));

// Theme: "light" or "dark". Follows the system until chosen, then remembers it.
const THEME_KEY = 'winht-theme';

function setTheme(theme) {
  document.documentElement.dataset.theme = theme;
}

function toggleTheme() {
  const theme = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  setTheme(theme);
  try {
    localStorage.setItem(THEME_KEY, theme);
  } catch {
    // Storage can be unavailable for pages opened from disk.
  }
}

function savedTheme() {
  try {
    return localStorage.getItem(THEME_KEY);
  } catch {
    return null;
  }
}

setTheme(savedTheme() ?? (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'));

let windowCount = 0;
function openWindow(options) {
  windowCount += 1;
  return windowManager.open({ title: `Window ${windowCount}`, ...options });
}

new Taskbar(windowManager, document.getElementById('taskbar'), {
  startItems: () => [
    { label: '&New window', onSelect: () => openWindow() },
    {
      label: document.documentElement.dataset.theme === 'dark' ? '&Light mode' : '&Dark mode',
      onSelect: toggleTheme,
    },
  ],
});

/** Creates an element with inline styles; for demo layouts only. */
function element(tag, style = '', text = '') {
  const node = document.createElement(tag);
  node.style.cssText = style;
  node.textContent = text;
  return node;
}

/**
 * Rebuilds the window drawn by tools/windows-reference.ps1 (without its
 * Classic column), so the two can be compared at 100% scale.
 */
function buttonReference() {
  // WPF lays out 14px Segoe UI text on 19px lines.
  const root = element('div', 'padding: 24px; line-height: 19px');
  const grid = element('div', 'display: grid; grid-template: 32px repeat(6, 52px) / 90px 130px 130px; align-items: center');
  grid.append(element('span'), element('span', 'align-self: start', 'Standard'), element('span', 'align-self: start', 'Accent'));

  const states = [['Normal'], ['Hover', 'hover'], ['Pressed', 'pressed'], ['Disabled'], ['Focus', 'focus'], ['Live']];
  for (const [name, preview] of states) {
    grid.append(element('span', '', name));
    for (const accent of [false, true]) {
      const live = name === 'Live';
      const button = createButton({ label: live ? 'Try me' : 'Button', accent, disabled: name === 'Disabled' });
      if (preview) button.dataset.preview = preview;
      if (!live) button.tabIndex = -1;
      button.style.justifySelf = 'start';
      grid.append(button);
    }
  }

  const row = (style) => element('div', `display: flex; gap: 16px; ${style}`);
  const sizes = row('');
  sizes.append(...['OK', 'Cancel', 'A longer button label'].map((label) => createButton({ label })));

  const text = row('');
  text.append(
    element('span', '', 'Primary'),
    element('span', 'color: var(--text-secondary)', 'Secondary'),
    element('span', 'color: var(--text-disabled)', 'Disabled'),
  );

  const surface = 'display: grid; place-items: center; width: 100px; height: 48px';
  const surfaces = row('margin-top: 12px');
  surfaces.append(
    element('div', `${surface}; background: var(--layer-fill)`, 'Layer'),
    element('div', `${surface}; border: 1px solid var(--card-stroke); border-radius: 4px; background: var(--card-fill) padding-box`, 'Card'),
  );

  const details = element('div', 'font-size: 12px; line-height: 16px; white-space: pre', 'The bar above is 100 pixels wide.\nScale 100%');
  root.append(
    grid,
    element('div', 'margin: 16px 0 8px', 'Sizes'),
    sizes,
    element('div', 'margin: 24px 0 8px', 'Text and surfaces'),
    text,
    surfaces,
    element('div', 'width: 100px; height: 4px; margin: 24px 0 8px; background: var(--text-primary)'),
    details,
  );
  return root;
}

/**
 * Shows the window features: a title that changes, a minimum size, and a close
 * that asks first, in a dialog that can't be resized.
 */
function openFeatureDemo() {
  let renames = 0;
  const content = element('div', 'display: flex; flex-direction: column; align-items: start; gap: 12px; padding: 24px');
  content.append(
    element('div', '', 'This window is at least 400 by 300 pixels, and asks before it closes.'),
    createButton({ label: 'Change title', onClick: () => win.setTitle(`Renamed ${++renames}`) }),
  );

  let confirmed = false;
  const win = windowManager.open({
    title: 'Features', content, minWidth: 400, minHeight: 300, width: 420, height: 320,
    onClose: (event) => {
      if (confirmed) return;
      event.preventDefault();
      askBeforeClosing(win, () => {
        confirmed = true;
        win.close();
      });
    },
  });
}

function askBeforeClosing(owner, onConfirm) {
  const body = element('div', 'padding: 24px', `Close "${owner.title}"?`);
  const footer = element('div', 'display: flex; gap: 8px; justify-content: end; padding: 24px; border-top: 1px solid var(--control-stroke-bottom)');
  const content = element('div', 'display: flex; flex-direction: column; justify-content: space-between; height: 100%');
  content.append(body, footer);
  const dialog = windowManager.open({ title: 'Confirm', content, width: 378, height: 187, resizable: false });
  footer.append(
    createButton({ label: 'Close', accent: true, onClick: () => { dialog.close(); onConfirm(); } }),
    createButton({ label: 'Cancel', onClick: () => dialog.close() }),
  );
}

openFeatureDemo();
windowManager.open({ title: 'Buttons', content: buttonReference(), x: 200, y: 40, width: 515, height: 697, resizable: false });
