/** Shared UI helpers — escape all user content */

export function esc(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export function $(sel, root = document) {
  return root.querySelector(sel);
}

export function $$(sel, root = document) {
  return [...root.querySelectorAll(sel)];
}

export function toast(message, ms = 2200) {
  let el = $('#toast');
  if (!el) {
    el = document.createElement('div');
    el.id = 'toast';
    el.className = 'toast hidden';
    document.body.appendChild(el);
  }
  el.textContent = message;
  el.classList.remove('hidden');
  clearTimeout(el._t);
  el._t = setTimeout(() => el.classList.add('hidden'), ms);
}

export function bindAutosave(root, handler) {
  root.addEventListener('input', (e) => {
    const t = e.target;
    if (!t.name && !t.dataset.key) return;
    handler(t);
  });
  root.addEventListener('change', (e) => {
    const t = e.target;
    if (!t.name && !t.dataset.key) return;
    handler(t);
  });
}

export function formValuesFrom(root) {
  const values = {};
  $$('input, select, textarea', root).forEach((el) => {
    const key = el.name || el.dataset.key;
    if (!key) return;
    if (el.type === 'checkbox') values[key] = el.checked;
    else values[key] = el.value;
  });
  return values;
}

export function applyFormValues(root, values = {}) {
  $$('input, select, textarea', root).forEach((el) => {
    const key = el.name || el.dataset.key;
    if (!key || !(key in values)) return;
    if (el.type === 'checkbox') el.checked = !!values[key];
    else el.value = values[key] ?? '';
  });
}

export function renderChecklist(container, checklistId, items, state, onToggle) {
  container.innerHTML = items.map((item) => {
    const checked = !!state.items?.[item.id];
    return `
      <label class="check-item ${checked ? 'done' : ''}">
        <input type="checkbox" data-check="${esc(checklistId)}" data-item="${esc(item.id)}" ${checked ? 'checked' : ''} />
        <span class="check-label">${esc(item.label)}</span>
      </label>
    `;
  }).join('');
  container.querySelectorAll('input[type="checkbox"]').forEach((input) => {
    input.addEventListener('change', async () => {
      await onToggle(input.dataset.check, input.dataset.item, input.checked);
      input.closest('.check-item').classList.toggle('done', input.checked);
    });
  });
}

export function notesField(sectionId, text) {
  return `
    <div class="panel">
      <h3>Section notes</h3>
      <label class="field">
        <span>Persistent notes for this section</span>
        <textarea name="notes" data-section-notes="${esc(sectionId)}" rows="4">${esc(text)}</textarea>
      </label>
    </div>
  `;
}

export function todayISO() {
  const d = new Date();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${m}-${day}`;
}

export function monthsSince(isoDate) {
  if (!isoDate) return Infinity;
  const then = new Date(isoDate + 'T00:00:00');
  if (Number.isNaN(then.getTime())) return Infinity;
  const now = new Date();
  return (now.getFullYear() - then.getFullYear()) * 12 + (now.getMonth() - then.getMonth());
}

export function downloadJson(filename, data) {
  const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

export function readFileAsText(file) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(reader.error);
    reader.readAsText(file);
  });
}
