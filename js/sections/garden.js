import { getForm, saveForm, getNotes, saveNotes } from '../db.js';
import { applyFormValues, formValuesFrom, notesField, toast } from '../ui.js';

export async function renderGarden(root) {
  const [form, notes] = await Promise.all([getForm('garden'), getNotes('garden')]);

  root.innerHTML = `
    <h1 class="section-title">10. Gardening for Your Climate</h1>
    <p class="section-lead">Fill local details first. Your county cooperative extension office is the best free source.</p>

    <div class="panel">
      <h3>Local climate fill-ins</h3>
      <div class="field-grid two" id="garden-form">
        <label class="field"><span>USDA hardiness zone</span><input name="zone" type="text" /></label>
        <label class="field"><span>Average last spring frost</span><input name="lastFrost" type="text" /></label>
        <label class="field"><span>Average first fall frost</span><input name="firstFrost" type="text" /></label>
        <label class="field"><span>Frost-free season (days)</span><input name="frostFree" type="text" /></label>
        <label class="field"><span>Annual rainfall / irrigation rules</span><input name="rain" type="text" /></label>
        <label class="field"><span>Extension office / soil test date</span><input name="extension" type="text" /></label>
        <label class="field"><span>Local challenges</span><textarea name="challenges" rows="2" placeholder="Hail, wind, clay, deer…"></textarea></label>
        <label class="field"><span>Garden notes / planting calendar</span><textarea name="calendar" rows="4"></textarea></label>
      </div>
    </div>

    <div class="panel">
      <h3>High-calorie starters</h3>
      <p>Potatoes, winter squash, dry beans, corn, kale, cabbage, carrots, beets, onions, garlic — check your allergy list before choosing crops. Household drinking water comes first; garden only with surplus after refills.</p>
    </div>

    ${notesField('garden', notes.text)}
  `;

  applyFormValues(root.querySelector('#garden-form'), form.values || {});
  root.querySelectorAll('#garden-form input, #garden-form textarea').forEach((el) => {
    el.addEventListener('change', async () => {
      await saveForm('garden', formValuesFrom(root.querySelector('#garden-form')));
      toast('Saved');
    });
  });
  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('garden', e.target.value);
    toast('Notes saved');
  });
}
