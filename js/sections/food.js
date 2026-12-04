import { getForm, saveForm, getNotes, saveNotes } from '../db.js';
import { esc, applyFormValues, formValuesFrom, notesField, toast } from '../ui.js';

export async function renderFood(root, { navigate }) {
  const [form, notes] = await Promise.all([getForm('food'), getNotes('food')]);

  root.innerHTML = `
    <h1 class="section-title">5. Food</h1>
    <p class="section-lead">Use order, cooking notes, and ration calorie targets. Link to the Ration Tracker log.</p>

    <div class="panel">
      <h3>Inventory use order</h3>
      <ol>
        <li><strong>Perishables on the counter</strong> — bread, produce, leftovers</li>
        <li><strong>Refrigerator</strong> — about 4 hrs safe closed without power</li>
        <li><strong>Freezer</strong> — full ≈48 hrs; half full ≈24 hrs (closed)</li>
        <li><strong>Pantry / long-term</strong> — cans, then dry staples (FIFO)</li>
      </ol>
      <p>Keep fridge ≤40°F and freezer ≤0°F. Discard perishables above 40°F more than 2 hours. When in doubt, throw it out.</p>
    </div>

    <div class="panel">
      <h3>Cooking notes & altitude</h3>
      <div class="field-grid two" id="food-form">
        <label class="field"><span>Your elevation (ft)</span><input name="elevation" type="text" /></label>
        <label class="field"><span>Cooking notes</span><textarea name="cookingNotes" rows="3"></textarea></label>
      </div>
      <p class="section-lead" style="margin-top:0.65rem">Above ~3,000 ft, water boils cooler — add 10–25% more boil/simmer time (est.). Prefer pressure cooker for beans.</p>
    </div>

    <div class="panel">
      <h3>Ration level calculator fields</h3>
      <p>Reduced levels apply to adults only; children, pregnant/nursing, and anyone ill stay at full calories.</p>
      <div class="field-grid three" id="ration-targets">
        <label class="field"><span>Full kcal/day (household)</span><input name="kcalFull" type="number" inputmode="numeric" /></label>
        <label class="field"><span>Level 1 — 80% adults</span><input name="kcal80" type="number" inputmode="numeric" /></label>
        <label class="field"><span>Level 2 — 65% adults</span><input name="kcal65" type="number" inputmode="numeric" /></label>
        <label class="field"><span>Est. kcal remaining in pantry</span><input name="kcalRemaining" type="number" inputmode="numeric" /></label>
        <label class="field"><span>Days left (auto)</span><input name="daysLeft" type="text" readonly /></label>
      </div>
      <div class="btn-row" style="margin-top:0.65rem">
        <button class="btn" type="button" id="calc-days">Calculate days left</button>
        <button class="btn btn-primary" type="button" data-nav="logs">Open Ration Tracker log</button>
      </div>
    </div>

    ${notesField('food', notes.text)}
  `;

  applyFormValues(root.querySelector('#food-form'), form.values || {});
  applyFormValues(root.querySelector('#ration-targets'), form.values || {});

  const persist = async () => {
    const values = {
      ...formValuesFrom(root.querySelector('#food-form')),
      ...formValuesFrom(root.querySelector('#ration-targets'))
    };
    await saveForm('food', values);
  };
  root.querySelectorAll('#food-form input, #food-form textarea, #ration-targets input').forEach((el) => {
    el.addEventListener('change', async () => { await persist(); toast('Saved'); });
  });

  root.querySelector('#calc-days')?.addEventListener('click', async () => {
    const remaining = Number(root.querySelector('[name="kcalRemaining"]').value);
    const planned = Number(root.querySelector('[name="kcalFull"]').value) ||
      Number(root.querySelector('[name="kcal80"]').value) ||
      Number(root.querySelector('[name="kcal65"]').value);
    const days = planned > 0 ? (remaining / planned).toFixed(1) : '';
    root.querySelector('[name="daysLeft"]').value = days;
    await persist();
    toast(days ? `${days} days at selected target` : 'Enter kcal remaining and a daily target');
  });

  root.querySelector('[data-nav]')?.addEventListener('click', () => navigate('logs', { tab: 'ration' }));
  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('food', e.target.value);
    toast('Notes saved');
  });
}
