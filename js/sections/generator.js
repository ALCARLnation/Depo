import { getChecklist, setChecklistItem, getForm, saveForm, getNotes, saveNotes } from '../db.js';
import { GEN_START, GEN_INTERLOCK_TO_GEN, GEN_INTERLOCK_TO_GRID } from '../content/checklists.js';
import { ELECTRICAL_DISCLAIMER } from '../content/copy.js';
import { esc, renderChecklist, applyFormValues, formValuesFrom, notesField, toast } from '../ui.js';

export async function renderGenerator(root, { navigate }) {
  const [start, toGen, toGrid, form, notes] = await Promise.all([
    getChecklist('gen-start'),
    getChecklist('gen-to-gen'),
    getChecklist('gen-to-grid'),
    getForm('generator'),
    getNotes('generator')
  ]);

  root.innerHTML = `
    <h1 class="section-title">7. Generator Setup & Operation</h1>
    <div class="disclaimer"><strong>Electrical / CO:</strong> ${esc(ELECTRICAL_DISCLAIMER)}</div>

    <div class="panel">
      <h3>Generator specs (from nameplate / manual)</h3>
      <div class="field-grid two" id="gen-form">
        <label class="field"><span>Make / model</span><input name="model" type="text" /></label>
        <label class="field"><span>Running watts</span><input name="runningW" type="text" /></label>
        <label class="field"><span>Starting watts</span><input name="startW" type="text" /></label>
        <label class="field"><span>Fuel type</span><input name="fuel" type="text" placeholder="LPG / gasoline / dual" /></label>
        <label class="field"><span>Oil grade</span><input name="oil" type="text" /></label>
        <label class="field"><span>Block A total (W)</span><input name="blockA" type="text" /></label>
        <label class="field"><span>Largest Block B (W)</span><input name="blockB" type="text" /></label>
        <label class="field"><span>Load-staggering notes</span><textarea name="loadNotes" rows="3"></textarea></label>
      </div>
    </div>

    <div class="panel">
      <h3>Starting checklist</h3>
      <div class="check-list" id="cl-start"></div>
    </div>
    <div class="panel">
      <h3>Interlock: Grid → Generator</h3>
      <div class="check-list" id="cl-togen"></div>
    </div>
    <div class="panel">
      <h3>Interlock: Generator → Grid</h3>
      <div class="check-list" id="cl-togrid"></div>
    </div>

    <div class="btn-row" style="margin-bottom:0.9rem">
      <button class="btn btn-primary" type="button" data-nav="logs">Open Generator Run Log</button>
      <button class="btn" type="button" data-nav="logs-cards">Quick cards</button>
    </div>

    ${notesField('generator', notes.text)}
  `;

  applyFormValues(root.querySelector('#gen-form'), form.values || {});
  root.querySelectorAll('#gen-form input, #gen-form textarea').forEach((el) => {
    el.addEventListener('change', async () => {
      await saveForm('generator', formValuesFrom(root.querySelector('#gen-form')));
      toast('Saved');
    });
  });

  renderChecklist(root.querySelector('#cl-start'), 'gen-start', GEN_START, start, setChecklistItem);
  renderChecklist(root.querySelector('#cl-togen'), 'gen-to-gen', GEN_INTERLOCK_TO_GEN, toGen, setChecklistItem);
  renderChecklist(root.querySelector('#cl-togrid'), 'gen-to-grid', GEN_INTERLOCK_TO_GRID, toGrid, setChecklistItem);

  root.querySelector('[data-nav="logs"]')?.addEventListener('click', () => navigate('logs', { tab: 'generator' }));
  root.querySelector('[data-nav="logs-cards"]')?.addEventListener('click', () => navigate('logs', { tab: 'cards' }));
  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('generator', e.target.value);
    toast('Notes saved');
  });
}
