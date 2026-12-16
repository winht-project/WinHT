'use strict';

// Default smallest size; each window can set its own.
const MIN_WIDTH = 240;
const MIN_HEIGHT = 120;
const DRAG_THRESHOLD = 4;
// How much of the draggable title bar must stay on the desktop.
const MIN_VISIBLE = 80;
// The caption buttons fill the right end of the title bar and can't be dragged.
const CAPTION_BUTTONS_WIDTH = 3 * 46;
const DEFAULT_ICON = 'assets/app.svg';

const GLYPHS = {
  minimize: '<svg viewBox="0 0 10 10" aria-hidden="true"><path d="M0 4.5h10"/></svg>',
  maximize:
    '<svg class="maximize-glyph" viewBox="0 0 10 10" aria-hidden="true"><rect x=".5" y=".5" width="9" height="9" rx=".35"/></svg>' +
    '<svg class="restore-glyph" viewBox="0 0 10 10" aria-hidden="true"><rect x=".5" y="2.5" width="7" height="7" rx=".35"/><path d="M2.5.5h6.65a.35.35 0 0 1 .35.35V7.5"/></svg>',
  close: '<svg viewBox="0 0 10 10" aria-hidden="true"><path d="M.25.25l9.5 9.5M9.75.25l-9.5 9.5"/></svg>',
};

// The window menu's glyphs, drawn on a 9px grid as Windows draws them.
const MENU_GLYPHS = {
  restore: '<svg viewBox="0 0 9 9" aria-hidden="true"><rect x=".5" y="2.5" width="6" height="6" rx="1"/><path d="M2.5.5H7A1.5 1.5 0 0 1 8.5 2v4.5"/></svg>',
  minimize: '<svg viewBox="0 0 9 9" aria-hidden="true"><path d="M0 4.5h9"/></svg>',
  maximize: '<svg viewBox="0 0 9 9" aria-hidden="true"><rect x=".5" y=".5" width="8" height="8" rx="1"/></svg>',
  close: '<svg viewBox="0 0 9 9" aria-hidden="true"><path d="M.5.5l8 8M8.5.5l-8 8"/></svg>',
};
// How far one arrow key press moves or sizes a window from its menu.
const KEYBOARD_STEP = 10;

const clamp = (value, min, max) => Math.max(min, Math.min(value, max));

/** Follows one pointer from pointerdown until it is released or cancelled. */
function trackPointer(event, onMove) {
  const target = event.currentTarget;
  const { pointerId } = event;
  const move = (e) => {
    if (e.pointerId === pointerId) onMove(e);
  };
  const end = (e) => {
    if (e.pointerId !== pointerId) return;
    target.removeEventListener('pointermove', move);
    target.removeEventListener('lostpointercapture', end);
  };
  target.addEventListener('pointermove', move);
  // Fires after pointerup and pointercancel alike.
  target.addEventListener('lostpointercapture', end);
  target.setPointerCapture(pointerId);
}

/**
 * One window. Dispatches "close" before it closes: call preventDefault() on
 * the event to keep it open, for example to ask about unsaved changes.
 */
class DesktopWindow extends EventTarget {
  #menu = null;

  constructor(manager, { title, icon, content, x, y, width, height, minWidth, minHeight, resizable }) {
    super();
    this.manager = manager;
    this.title = title;
    this.icon = icon;
    this.minimized = false;
    this.maximized = false;
    this.minWidth = minWidth;
    this.minHeight = minHeight;
    this.resizable = resizable;
    // Position and size while not maximised.
    this.bounds = { x, y, width: Math.max(width, minWidth), height: Math.max(height, minHeight) };
    this.element = this.#createElement(content);
    this.layout();
  }

  #createElement(content) {
    const element = document.createElement('section');
    element.className = 'window';
    element.setAttribute('aria-label', this.title);
    element.innerHTML = `
      <div class="window-frame">
        <header class="titlebar">
          <img class="window-icon" alt="" draggable="false">
          <div class="window-title"></div>
          <div class="caption-buttons">
            <button type="button" class="caption-button minimize" aria-label="Minimise">${GLYPHS.minimize}</button>
            <button type="button" class="caption-button maximize" aria-label="Maximise">${GLYPHS.maximize}</button>
            <button type="button" class="caption-button close" aria-label="Close">${GLYPHS.close}</button>
          </div>
        </header>
        <div class="window-content"></div>
      </div>`;
    element.querySelector('.window-icon').src = this.icon;
    element.querySelector('.window-title').textContent = this.title;
    if (content) element.querySelector('.window-content').append(content);
    // As in Windows, a window that can't be resized can't be maximised either.
    element.querySelector('.maximize').disabled = !this.resizable;

    const directions = this.resizable ? ['n', 'e', 's', 'w', 'ne', 'nw', 'se', 'sw'] : [];
    for (const direction of directions) {
      const handle = document.createElement('div');
      handle.className = `resize-handle ${direction}`;
      handle.addEventListener('pointerdown', (e) => this.#startResize(e, direction));
      element.append(handle);
    }

    element.addEventListener('pointerdown', () => this.manager.focus(this), true);
    element.querySelector('.minimize').addEventListener('click', () => this.minimize());
    element.querySelector('.maximize').addEventListener('click', () => this.toggleMaximize());
    element.querySelector('.close').addEventListener('click', () => this.close());

    const titlebar = element.querySelector('.titlebar');
    titlebar.addEventListener('pointerdown', (e) => this.#startMove(e));
    titlebar.addEventListener('dblclick', (e) => {
      if (!e.target.closest('.caption-buttons, .window-icon') && this.resizable) this.toggleMaximize();
    });
    // The window menu: right-click the title bar, or click the icon. As in
    // Windows, double-clicking the icon closes the window.
    titlebar.addEventListener('contextmenu', (e) => {
      if (e.target.closest('.caption-buttons')) return;
      e.preventDefault();
      const area = this.manager.desktop.getBoundingClientRect();
      this.showMenu({ x: e.clientX - area.left, y: e.clientY - area.top });
    });
    element.querySelector('.window-icon').addEventListener('click', (e) => {
      if (e.detail >= 2) this.close();
      else this.showMenu();
    });
    return element;
  }

  #startMove(event) {
    if (event.button !== 0 || event.target.closest('.caption-button, .window-icon')) return;
    const startX = event.clientX;
    const startY = event.clientY;
    let origin = null;

    trackPointer(event, (e) => {
      if (!origin) {
        if (Math.hypot(e.clientX - startX, e.clientY - startY) < DRAG_THRESHOLD) return;
        if (this.maximized) this.#restoreUnderPointer(startX, startY);
        origin = { ...this.bounds };
      }
      this.bounds.x = origin.x + e.clientX - startX;
      this.bounds.y = origin.y + e.clientY - startY;
      this.layout();
    });
  }

  /** Dragging a maximised window restores it with the pointer still on the title bar. */
  #restoreUnderPointer(clientX, clientY) {
    const area = this.manager.desktop.getBoundingClientRect();
    const ratio = (clientX - area.left) / area.width;
    this.bounds.x = clientX - area.left - this.bounds.width * ratio;
    this.bounds.y = 0;
    this.#setMaximized(false);
  }

  #startResize(event, direction) {
    if (event.button !== 0) return;
    const startX = event.clientX;
    const startY = event.clientY;
    const origin = { ...this.bounds };

    trackPointer(event, (e) => {
      this.#resizeFrom(origin, direction, e.clientX - startX, e.clientY - startY);
    });
  }

  /** Moves the edges named by direction ("n", "se", ...) of origin by dx, dy. */
  #resizeFrom(origin, direction, dx, dy) {
    const { minWidth, minHeight } = this;
    const right = origin.x + origin.width;
    const bottom = origin.y + origin.height;
    const next = { ...origin };
    if (direction.includes('e')) next.width = Math.max(minWidth, origin.width + dx);
    if (direction.includes('s')) next.height = Math.max(minHeight, origin.height + dy);
    // West and north move the origin while the opposite edge stays put.
    if (direction.includes('w')) {
      next.width = Math.max(minWidth, origin.width - dx);
      next.x = right - next.width;
    }
    if (direction.includes('n')) {
      next.y = clamp(origin.y + dy, 0, bottom - minHeight);
      next.height = bottom - next.y;
    }
    this.bounds = next;
    this.layout();
  }

  /**
   * Shows the window menu. Without a position it opens under the icon, as
   * from Alt+Space or a click on the icon.
   */
  showMenu({ x, y, keyboard = false } = {}) {
    this.manager.focus(this);
    if (x === undefined) {
      const inset = this.maximized ? 0 : 1;
      x = (this.maximized ? 0 : this.bounds.x) + inset;
      y = (this.maximized ? 0 : this.bounds.y) + inset + this.element.querySelector('.titlebar').offsetHeight;
    }
    const sizable = this.resizable && !this.maximized;
    this.#menu?.close();
    this.#menu = showMenu(this.manager.desktop, {
      x, y, keyboard,
      items: [
        { label: '&Restore', icon: MENU_GLYPHS.restore, disabled: !this.maximized, onSelect: () => this.toggleMaximize() },
        { label: '&Move', disabled: this.maximized, onSelect: () => this.#adjustWithKeyboard('move') },
        { label: '&Size', disabled: !sizable, onSelect: () => this.#adjustWithKeyboard('size') },
        { label: 'Mi&nimize', icon: MENU_GLYPHS.minimize, onSelect: () => this.minimize() },
        { label: 'Ma&ximize', icon: MENU_GLYPHS.maximize, disabled: !sizable, onSelect: () => this.toggleMaximize() },
        'separator',
        { label: '&Close', icon: MENU_GLYPHS.close, accelerator: 'Alt+F4', bold: true, onSelect: () => this.close() },
      ],
    });
  }

  /**
   * Move or Size from the window menu: arrow keys move the window, or the edge
   * the first arrow picks. Enter or a click keeps the change; Escape undoes it.
   */
  #adjustWithKeyboard(mode) {
    const original = { ...this.bounds };
    let origin = { ...original };
    let edge = null;
    let dx = 0;
    let dy = 0;
    const finish = (keep) => {
      document.removeEventListener('keydown', onKey, true);
      document.removeEventListener('pointerdown', onPointer, true);
      if (!keep) {
        this.bounds = original;
        this.layout();
      }
    };
    const onPointer = () => finish(true);
    const onKey = (e) => {
      const arrows = { ArrowLeft: [-1, 0, 'w'], ArrowRight: [1, 0, 'e'], ArrowUp: [0, -1, 'n'], ArrowDown: [0, 1, 's'] };
      e.preventDefault();
      e.stopPropagation();
      if (e.key === 'Enter') return finish(true);
      if (e.key === 'Escape') return finish(false);
      const arrow = arrows[e.key];
      if (!arrow) return;
      if (mode === 'move') {
        this.bounds.x += arrow[0] * KEYBOARD_STEP;
        this.bounds.y += arrow[1] * KEYBOARD_STEP;
        this.layout();
        return;
      }
      // The first arrow picks the edge; later arrows move it.
      if (!edge) {
        edge = arrow[2];
        origin = { ...this.bounds };
        return;
      }
      dx += arrow[0] * KEYBOARD_STEP;
      dy += arrow[1] * KEYBOARD_STEP;
      this.#resizeFrom(origin, edge, dx, dy);
    };
    document.addEventListener('keydown', onKey, true);
    document.addEventListener('pointerdown', onPointer, true);
  }

  layout() {
    const { style } = this.element;
    if (this.maximized) {
      style.transform = 'none';
      style.width = '100%';
      style.height = '100%';
      return;
    }
    const { clientWidth, clientHeight } = this.manager.desktop;
    const { bounds } = this;
    const minX = MIN_VISIBLE + CAPTION_BUTTONS_WIDTH - bounds.width;
    bounds.x = Math.round(clamp(bounds.x, minX, clientWidth - MIN_VISIBLE));
    bounds.y = Math.round(clamp(bounds.y, 0, Math.max(0, clientHeight - 32)));
    style.transform = `translate(${bounds.x}px, ${bounds.y}px)`;
    style.width = `${bounds.width}px`;
    style.height = `${bounds.height}px`;
  }

  #setMaximized(maximized) {
    this.maximized = maximized;
    this.element.classList.toggle('maximized', maximized);
    this.element.querySelector('.maximize').setAttribute('aria-label', maximized ? 'Restore' : 'Maximise');
    this.layout();
  }

  toggleMaximize() {
    if (this.resizable) this.#setMaximized(!this.maximized);
  }

  setTitle(title) {
    this.title = title;
    this.element.setAttribute('aria-label', title);
    this.element.querySelector('.window-title').textContent = title;
    this.manager.notifyChange();
  }

  minimize() {
    this.minimized = true;
    this.element.classList.add('minimized');
    this.manager.focusTopmost();
  }

  /** Shows the window if it is minimised, and brings it to the front. */
  activate() {
    this.minimized = false;
    this.element.classList.remove('minimized');
    this.manager.focus(this);
  }

  /** Closes the window unless a "close" listener calls preventDefault(). */
  close() {
    if (!this.dispatchEvent(new Event('close', { cancelable: true }))) return;
    this.#menu?.close();
    this.manager.remove(this);
  }
}

/** Owns the open windows. Dispatches "change" when the set or its state changes. */
class WindowManager extends EventTarget {
  constructor(desktop) {
    super();
    this.desktop = desktop;
    this.windows = []; // In the order they were opened.
    this.stack = []; // Back to front.
    this.active = null;

    desktop.addEventListener('pointerdown', (e) => {
      if (e.target === desktop) this.focus(null);
    });
    new ResizeObserver(() => this.windows.forEach((win) => win.layout())).observe(desktop);
    // Alt+Space opens the active window's menu, as in Windows. Browsers may
    // take the shortcut first on some systems.
    document.addEventListener('keydown', (e) => {
      if (e.altKey && e.code === 'Space' && this.active && !this.active.minimized) {
        e.preventDefault();
        this.active.showMenu({ keyboard: true });
      }
    });
  }

  /**
   * Opens a window. Options: title, icon, content (a DOM node), x, y, width,
   * height, minWidth, minHeight, resizable (default true), and onClose (a
   * "close" listener; call preventDefault() on the event to keep it open).
   */
  open({
    title = 'Untitled', icon = DEFAULT_ICON, content = null, width = 640, height = 400, x, y,
    minWidth = MIN_WIDTH, minHeight = MIN_HEIGHT, resizable = true, onClose,
  } = {}) {
    // Cascade windows that have no explicit position.
    const offset = 40 + (this.windows.length % 8) * 32;
    const win = new DesktopWindow(this, {
      title, icon, content, width, height, minWidth, minHeight, resizable, x: x ?? offset, y: y ?? offset,
    });
    if (onClose) win.addEventListener('close', onClose);
    this.windows.push(win);
    this.desktop.append(win.element);
    this.focus(win);
    return win;
  }

  focus(win) {
    if (win && win === this.active) return;
    this.active = win;
    if (win) {
      this.stack = this.stack.filter((other) => other !== win);
      this.stack.push(win);
    }
    this.stack.forEach((other, index) => {
      other.element.style.zIndex = index + 1;
      other.element.classList.toggle('active', other === win);
    });
    this.notifyChange();
  }

  focusTopmost() {
    this.focus(this.stack.findLast((win) => !win.minimized) ?? null);
  }

  remove(win) {
    this.windows = this.windows.filter((other) => other !== win);
    this.stack = this.stack.filter((other) => other !== win);
    win.element.remove();
    if (this.active === win) this.focusTopmost();
    else this.notifyChange();
  }

  notifyChange() {
    this.dispatchEvent(new Event('change'));
  }
}
