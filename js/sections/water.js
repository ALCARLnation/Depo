import { getNotes, saveNotes } from '../db.js';
import { esc, notesField, toast } from '../ui.js';

export async function renderWater(root, { navigate }) {
  const notes = await getNotes('water');
  root.innerHTML = `
    <h1 class="section-title">6. Water (general treatment)</h1>
    <p class="section-lead">Prefer: filter → rolling boil 3 minutes. Bleach as backup. Log every batch in Section 11.</p>

    <div class="quick-card">
      <h3>Bleach dosing (unscented)</h3>
      <table>
        <thead><tr><th>Bleach</th><th>1 gal clear</th><th>1 gal cloudy</th><th>5 gal clear</th></tr></thead>
        <tbody>
          <tr><td>6%</td><td>8 drops</td><td>16 drops</td><td>40 drops</td></tr>
          <tr><td>8.25%</td><td>6 drops</td><td>12 drops</td><td>30 drops</td></tr>
        </tbody>
      </table>
      <p style="margin:0.65rem 0 0">Stir, wait 30 min. Faint chlorine smell = OK. No smell: re-dose, wait 15 min.</p>
    </div>

    <div class="panel">
      <h3>Treatment order</h3>
      <ol>
        <li>Pre-filter cloudy water (coffee filter / clean cloth).</li>
        <li>Filter with your gravity/squeeze filter if available.</li>
        <li>Boil rolling 3 minutes (altitude: still 3 minutes per binder guidance), <em>or</em> dose with unscented bleach.</li>
        <li>Store in clean, food-grade containers. Log source, gallons, method, and initials.</li>
      </ol>
      <div class="btn-row">
        <button class="btn btn-primary" type="button" data-nav="logs">Open Water Treatment Log</button>
        <button class="btn" type="button" data-nav="well">Section 8 — Well & cistern</button>
      </div>
    </div>

    ${notesField('water', notes.text)}
  `;

  root.querySelectorAll('[data-nav]').forEach((btn) => {
    btn.addEventListener('click', () => navigate(btn.dataset.nav, btn.dataset.nav === 'logs' ? { tab: 'water' } : undefined));
  });
  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('water', e.target.value);
    toast('Notes saved');
  });
}
