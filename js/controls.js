'use strict';

/**
 * A push button for use inside windows.
 *   createButton({ label: 'Save', accent: true, onClick: () => save() })
 * Set `disabled` on the returned element to turn it off later.
 */
function createButton({ label, onClick, accent = false, disabled = false } = {}) {
  const button = document.createElement('button');
  button.type = 'button';
  button.className = accent ? 'button accent' : 'button';
  button.textContent = label;
  button.disabled = disabled;
  if (onClick) button.addEventListener('click', onClick);
  return button;
}
