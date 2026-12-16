'use strict';

/**
 * Shows a menu at x, y (desktop coordinates) and closes it when an item is
 * chosen, Escape is pressed, or the pointer goes down elsewhere.
 *
 *   showMenu(desktop, {
 *     x, y, keyboard,   // keyboard: opened from the keyboard, so show access keys
 *     items: [
 *       { label: '&Close', icon: '<svg>…</svg>', accelerator: 'Alt+F4', bold: true,
 *         disabled: false, onSelect: () => … },
 *       'separator',
 *     ],
 *   })
 *
 * "&" in a label marks the access key, as in Windows. `icon` is SVG markup
 * written by the app, never text from users. Returns { close }.
 */
function showMenu(desktop, { x, y, items, keyboard = false, onClose }) {
  const menu = document.createElement('div');
  menu.className = keyboard ? 'menu keyboard' : 'menu';
  menu.setAttribute('role', 'menu');
  menu.tabIndex = -1;

  const entries = [];
  for (const item of items) {
    if (item === 'separator') {
      const separator = document.createElement('div');
      separator.className = 'menu-separator';
      separator.setAttribute('role', 'separator');
      menu.append(separator);
      continue;
    }
    const row = document.createElement('div');
    row.className = 'menu-item';
    row.classList.toggle('disabled', Boolean(item.disabled));
    row.classList.toggle('bold', Boolean(item.bold));
    row.setAttribute('role', 'menuitem');
    if (item.disabled) row.setAttribute('aria-disabled', 'true');

    const label = document.createElement('span');
    label.className = 'menu-label';
    const [before, after = ''] = item.label.split('&');
    label.append(before);
    if (after) {
      const key = document.createElement('u');
      key.textContent = after[0];
      label.append(key, after.slice(1));
    }
    row.innerHTML = item.icon ?? '';
    row.append(label);
    if (item.accelerator) {
      const accelerator = document.createElement('span');
      accelerator.className = 'menu-accelerator';
      accelerator.textContent = item.accelerator;
      row.append(accelerator);
    }
    menu.append(row);
    entries.push({ item, row, key: after ? after[0].toLowerCase() : null });
  }

  let highlighted = -1;
  const highlight = (index) => {
    highlighted = index;
    entries.forEach((entry, i) => entry.row.classList.toggle('highlighted', i === index));
  };
  const choose = (entry) => {
    if (!entry || entry.item.disabled) return;
    close();
    entry.item.onSelect?.();
  };
  // Moves to the next enabled item, wrapping around, as Windows does.
  const step = (direction) => {
    for (let i = 1; i <= entries.length; i += 1) {
      const index = (highlighted + direction * i + entries.length * 2) % entries.length;
      if (!entries[index].item.disabled) return highlight(index);
    }
  };

  entries.forEach((entry, index) => {
    entry.row.addEventListener('pointerenter', () => highlight(index));
    entry.row.addEventListener('pointerleave', () => highlight(-1));
    entry.row.addEventListener('click', () => choose(entry));
  });

  menu.addEventListener('keydown', (e) => {
    const handled = () => { e.preventDefault(); e.stopPropagation(); };
    if (e.key === 'ArrowDown') { handled(); step(1); }
    else if (e.key === 'ArrowUp') { handled(); step(-1); }
    else if (e.key === 'Home') { handled(); highlighted = -1; step(1); }
    else if (e.key === 'End') { handled(); highlighted = entries.length; step(-1); }
    else if (e.key === 'Enter' || e.key === ' ') { handled(); choose(entries[highlighted]); }
    else if (e.key === 'Escape' || e.key === 'Tab') { handled(); close(); }
    else if (e.key.length === 1 && !e.ctrlKey && !e.metaKey) {
      const entry = entries.find((candidate) => candidate.key === e.key.toLowerCase() && !candidate.item.disabled);
      if (entry) { handled(); choose(entry); }
    }
  });
  menu.addEventListener('contextmenu', (e) => e.preventDefault());

  const outside = (e) => {
    if (!menu.contains(e.target)) close();
  };
  let open = true;
  function close() {
    if (!open) return;
    open = false;
    document.removeEventListener('pointerdown', outside, true);
    window.removeEventListener('blur', close);
    menu.remove();
    onClose?.();
  }

  desktop.append(menu);
  // Keep the menu on the desktop, moving it left or up if it would spill over.
  const maxX = desktop.clientWidth - menu.offsetWidth;
  const maxY = desktop.clientHeight - menu.offsetHeight;
  menu.style.transform = `translate(${Math.max(0, Math.min(x, maxX))}px, ${Math.max(0, Math.min(y, maxY))}px)`;
  menu.focus();
  if (keyboard) step(1);
  // Wait for the event that opened the menu to finish before listening.
  setTimeout(() => {
    if (!open) return;
    document.addEventListener('pointerdown', outside, true);
    window.addEventListener('blur', close);
  });
  return { close };
}
