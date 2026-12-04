import { getAll, put, getNotes, saveNotes } from '../db.js';
import { esc, notesField, toast } from '../ui.js';
import { ensureInventorySeeded } from './inventory.js';

export async function renderExtreme(root) {
  const items = (await ensureInventorySeeded()).filter((i) => i.category === '1I');
  const notes = await getNotes('extreme');

  root.innerHTML = `
    <details class="collapsible" open>
      <summary>⚠ Section 9 — EXTREME ONLY: Manual Power & Battery Bank</summary>
      <div class="disclaimer" style="margin-top:0.65rem">
        <strong>Safety warning:</strong> Batteries can release hundreds of amps into a short — fuse every positive wire at the battery. Lead-acid vents hydrogen: ventilate, no sparks. Do not charge LiFePO4 below 32°F. Never use a “suicide cord.” Any house-wiring connection needs a licensed electrician and code-compliant interlock.
      </div>
      <p class="section-lead">Human power is for small loads only. Solar is the practical choice. 240V well pumps cannot practically run on a small DIY battery bank — use the generator or Section 8 hand-pump options.</p>

      <div class="panel">
        <h3>Extreme inventory (from Wish List 1I)</h3>
        ${items.map((item) => `
          <article class="inv-item">
            <h4>${esc(item.label)}</h4>
            <div class="inv-meta">${esc(item.qty || '')} ${item.status ? `· <span class="chip ${item.status==='have'?'ok':'warn'}">${esc(item.status)}</span>` : '· unset'}</div>
            <textarea data-id="${esc(item.id)}" placeholder="Notes">${esc(item.notes || '')}</textarea>
          </article>`).join('') || '<p class="empty">Open Section 1 to seed inventory.</p>'}
        <div class="btn-row"><button class="btn" type="button" id="goto-inv">Manage Have/Need in Section 1</button></div>
      </div>

      <div class="panel">
        <h3>Quick perspective</h3>
        <ul>
          <li>12V 100Ah LiFePO4 ≈ 1,280 Wh</li>
          <li>100 W panel ≈ 300–500 Wh/day summer (site-dependent)</li>
          <li>Prefer dedicated extension cords from inverter to loads — safest</li>
        </ul>
      </div>

      ${notesField('extreme', notes.text)}
    </details>
  `;

  root.querySelectorAll('textarea[data-id]').forEach((ta) => {
    ta.addEventListener('change', async () => {
      const all = await getAll('inventory');
      const row = all.find((i) => i.id === ta.dataset.id);
      if (!row) return;
      row.notes = ta.value;
      await put('inventory', row);
      toast('Saved');
    });
  });
  root.querySelector('#goto-inv')?.addEventListener('click', () => {
    location.hash = '#inventory';
  });
  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('extreme', e.target.value);
    toast('Notes saved');
  });
}
