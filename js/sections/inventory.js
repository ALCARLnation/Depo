import { getAll, put, putMany, del, uid } from '../db.js';
import { INVENTORY_CATEGORIES, INVENTORY_SEED } from '../content/inventory.js';
import { esc, toast, todayISO } from '../ui.js';

export async function ensureInventorySeeded() {
  const existing = await getAll('inventory');
  if (existing.length) return existing;
  const rows = INVENTORY_SEED.map((item) => ({
    ...item,
    status: null,
    notes: '',
    haveDate: '',
    custom: false
  }));
  await putMany('inventory', rows);
  return rows;
}

export async function renderInventory(root) {
  let items = await ensureInventorySeeded();
  let filter = 'all';
  let category = '1A';

  const paint = () => {
    const cats = INVENTORY_CATEGORIES;
    const visible = items.filter((it) => {
      if (it.category !== category && !(category === 'custom' && it.custom)) return false;
      if (filter === 'have' && it.status !== 'have') return false;
      if (filter === 'need' && it.status !== 'need') return false;
      if (filter === 'unset' && it.status) return false;
      return true;
    });
    const have = items.filter((i) => i.status === 'have').length;
    const need = items.filter((i) => i.status === 'need').length;

    root.innerHTML = `
      <h1 class="section-title">1. Wish List / Master Inventory</h1>
      <p class="section-lead">Tick Have or Need. When marked Have, a date stamp is saved. Add custom items anytime.</p>
      <div class="stat-row">
        <div class="stat"><div class="n">${have}</div><div class="l">Have</div></div>
        <div class="stat"><div class="n">${need}</div><div class="l">Need</div></div>
      </div>
      <div class="pill-tabs" id="cat-tabs">
        ${cats.map((c) => `<button type="button" data-cat="${esc(c.id)}" class="${c.id === category ? 'active' : ''}">${esc(c.id)}</button>`).join('')}
      </div>
      <div class="pill-tabs" id="filter-tabs">
        ${[['all','All'],['have','Have'],['need','Need'],['unset','Unset']].map(([id,label]) =>
          `<button type="button" data-filter="${id}" class="${filter===id?'active':''}">${label}</button>`).join('')}
      </div>
      <p class="section-lead">${esc(cats.find((c) => c.id === category)?.title || '')}</p>
      <div id="inv-list">${visible.map(renderItem).join('') || '<p class="empty">No items in this view.</p>'}</div>
      <div class="panel">
        <h3>Add custom item</h3>
        <div class="field-grid two">
          <label class="field"><span>Item name</span><input id="custom-label" type="text" /></label>
          <label class="field"><span>Qty / notes</span><input id="custom-qty" type="text" /></label>
        </div>
        <div class="btn-row" style="margin-top:0.65rem">
          <button class="btn btn-primary" type="button" id="add-custom">Add to ${esc(category)}</button>
        </div>
      </div>
    `;

    root.querySelectorAll('#cat-tabs button').forEach((b) => b.addEventListener('click', () => { category = b.dataset.cat; paint(); }));
    root.querySelectorAll('#filter-tabs button').forEach((b) => b.addEventListener('click', () => { filter = b.dataset.filter; paint(); }));
    root.querySelectorAll('[data-status]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const id = btn.dataset.id;
        const status = btn.dataset.status;
        const item = items.find((i) => i.id === id);
        if (!item) return;
        item.status = item.status === status ? null : status;
        item.haveDate = item.status === 'have' ? (item.haveDate || todayISO()) : item.haveDate;
        if (item.status !== 'have') { /* keep date history if re-toggled later */ }
        if (item.status === 'have' && !item.haveDate) item.haveDate = todayISO();
        if (item.status === 'have') item.haveDate = todayISO();
        await put('inventory', item);
        paint();
      });
    });
    root.querySelectorAll('textarea[data-notes]').forEach((ta) => {
      ta.addEventListener('change', async () => {
        const item = items.find((i) => i.id === ta.dataset.notes);
        if (!item) return;
        item.notes = ta.value;
        await put('inventory', item);
        toast('Notes saved');
      });
    });
    root.querySelectorAll('[data-del]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        if (!confirm('Delete this custom item?')) return;
        await del('inventory', btn.dataset.del);
        items = items.filter((i) => i.id !== btn.dataset.del);
        paint();
      });
    });
    root.querySelector('#add-custom')?.addEventListener('click', async () => {
      const label = root.querySelector('#custom-label').value.trim();
      if (!label) return toast('Enter an item name');
      const qty = root.querySelector('#custom-qty').value.trim();
      const row = {
        id: uid('custom'),
        category: category === 'custom' ? '1A' : category,
        label,
        qty,
        cost: '',
        hint: '',
        status: null,
        notes: '',
        haveDate: '',
        custom: true
      };
      await put('inventory', row);
      items.push(row);
      toast('Item added');
      paint();
    });
  };

  paint();
}

function renderItem(item) {
  return `
    <article class="inv-item">
      <h4>${esc(item.label)}</h4>
      <div class="inv-meta">${esc(item.qty || '—')}${item.cost ? ` · ${esc(item.cost)}` : ''}${item.hint ? ` · ${esc(item.hint)}` : ''}</div>
      <div class="tri-state">
        <button type="button" data-id="${esc(item.id)}" data-status="have" class="${item.status==='have'?'active have':''}">Have</button>
        <button type="button" data-id="${esc(item.id)}" data-status="need" class="${item.status==='need'?'active need':''}">Need</button>
      </div>
      ${item.status === 'have' && item.haveDate ? `<div class="have-date">Marked Have: ${esc(item.haveDate)}</div>` : ''}
      <textarea data-notes="${esc(item.id)}" placeholder="Notes">${esc(item.notes || '')}</textarea>
      ${item.custom ? `<div class="btn-row" style="margin-top:0.5rem"><button class="btn" type="button" data-del="${esc(item.id)}">Delete custom item</button></div>` : ''}
    </article>
  `;
}

export async function searchInventory(query) {
  const items = await ensureInventorySeeded();
  const q = query.toLowerCase();
  return items.filter((i) =>
    i.label.toLowerCase().includes(q) ||
    (i.notes || '').toLowerCase().includes(q) ||
    (i.hint || '').toLowerCase().includes(q)
  ).map((i) => ({ section: 'inventory', title: i.label, meta: `Inventory · ${i.category}` }));
}
