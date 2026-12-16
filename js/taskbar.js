'use strict';

/**
 * The taskbar: a Start button, a button for each open window, the clock, and
 * the strip at the far right that shows the desktop. startItems() returns the
 * items for the Start button's menu, in the form showMenu() takes.
 */
class Taskbar {
  constructor(manager, element, { startItems }) {
    this.manager = manager;
    this.element = element;
    this.buttons = new Map();
    // Windows minimised by "show desktop", to bring back on a second click.
    this.hidden = null;

    const start = document.createElement('button');
    start.type = 'button';
    start.className = 'taskbar-button start';
    start.setAttribute('aria-label', 'Start');
    start.innerHTML = ICONS.start;
    start.addEventListener('click', () => {
      const area = manager.desktop.getBoundingClientRect();
      // The menu opens upwards: it is kept on the desktop, above the taskbar.
      showMenu(manager.desktop, { x: start.getBoundingClientRect().left - area.left, y: area.height, items: startItems() });
    });

    this.apps = document.createElement('div');
    this.apps.className = 'taskbar-apps';

    this.clock = document.createElement('button');
    this.clock.type = 'button';
    this.clock.className = 'taskbar-button taskbar-clock';
    this.time = document.createElement('span');
    this.date = document.createElement('span');
    this.clock.append(this.time, this.date);

    const showDesktop = document.createElement('button');
    showDesktop.type = 'button';
    showDesktop.className = 'taskbar-show-desktop';
    showDesktop.setAttribute('aria-label', 'Show desktop');
    showDesktop.title = 'Show desktop';
    showDesktop.addEventListener('click', () => this.#toggleDesktop());

    element.replaceChildren(start, this.apps, this.clock, showDesktop);
    manager.addEventListener('change', () => this.render());
    this.render();
    this.#tick();
  }

  render() {
    const { windows, active } = this.manager;
    const buttons = windows.map((win) => {
      let button = this.buttons.get(win);
      if (!button) {
        button = this.#createButton(win);
        this.buttons.set(win, button);
      }
      button.querySelector('.taskbar-label').textContent = win.title;
      button.title = win.title;
      button.classList.toggle('active', win === active);
      return button;
    });
    for (const win of this.buttons.keys()) {
      if (!windows.includes(win)) this.buttons.delete(win);
    }
    this.apps.replaceChildren(...buttons);
  }

  #createButton(win) {
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'taskbar-button running';
    const icon = document.createElement('img');
    icon.src = win.icon;
    icon.alt = '';
    icon.draggable = false;
    const label = document.createElement('span');
    label.className = 'taskbar-label';
    button.append(icon, label);
    button.addEventListener('click', () => {
      this.hidden = null;
      if (win === this.manager.active && !win.minimized) win.minimize();
      else win.activate();
    });
    // Windows shows the window menu on Shift+right-click; here a right-click does.
    button.addEventListener('contextmenu', (e) => {
      e.preventDefault();
      const area = this.manager.desktop.getBoundingClientRect();
      win.showMenu({ x: e.clientX - area.left, y: area.height });
    });
    return button;
  }

  /** Minimises every window, or brings back the ones it minimised. */
  #toggleDesktop() {
    if (this.hidden) {
      this.hidden.forEach((win) => win.activate());
      this.hidden = null;
      return;
    }
    this.hidden = this.manager.stack.filter((win) => !win.minimized);
    this.hidden.forEach((win) => win.minimize());
  }

  /** Shows the time and date in the browser's language, as Windows does. */
  #tick() {
    const now = new Date();
    this.time.textContent = now.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' });
    this.date.textContent = now.toLocaleDateString();
    this.clock.title = now.toLocaleDateString([], { dateStyle: 'full' });
    setTimeout(() => this.#tick(), 60_000 - (now.getSeconds() * 1000 + now.getMilliseconds()));
  }
}
