import { getChecklist, setChecklistItem, getForm, saveForm, getNotes, saveNotes } from '../db.js';
import { WELL_ON_GEN, WELL_SIPHON } from '../content/checklists.js';
import { esc, renderChecklist, applyFormValues, formValuesFrom, notesField, toast } from '../ui.js';

const MANUAL_OPTIONS = [
  { id: 'mo-bailer', label: 'Reviewed bailer option limits (may need pump pulled; exhausting; ask contractor)' },
  { id: 'mo-hand', label: 'Got quote / plan for hand-pump retrofit (depends on static water level, not total depth)' },
  { id: 'mo-dc', label: 'Noted DC/solar pump as future upgrade only (low flow / limited lift)' },
  { id: 'mo-chlorinate', label: 'Understand: opening well cap risks contamination — shock-chlorinate after well work' }
];

export async function renderWell(root, { navigate }) {
  const [form, onGen, siphon, manual, notes] = await Promise.all([
    getForm('well'),
    getChecklist('well-on-gen'),
    getChecklist('well-siphon'),
    getChecklist('well-manual'),
    getNotes('well')
  ]);

  root.innerHTML = `
    <h1 class="section-title">8. Private Well & Cistern Water</h1>
    <p class="section-lead">Skip if on city water. Fill system details <strong>now</strong>, before an emergency.</p>
    <div class="disclaimer"><strong>Safety:</strong> Never enter a cistern (confined space). Opening the well cap risks contamination. Generator electrical work requires a licensed electrician.</div>

    <div class="panel">
      <h3>System path</h3>
      <div class="field-grid" id="path-form">
        <label class="field"><span>Flow path (well pump → … → house)</span>
          <input name="flowPath" type="text" placeholder="well pump → pressure tank → softener → UV → house" />
        </label>
      </div>
    </div>

    <div class="panel">
      <h3>Step 1 — Identify your well pump (do this NOW)</h3>
      <div class="field-grid two" id="well-form">
        <label class="field"><span>Pump brand / model</span><input name="pumpBrand" type="text" /></label>
        <label class="field"><span>HP / voltage / wire (2- or 3-wire)</span><input name="hpVoltage" type="text" /></label>
        <label class="field"><span>Soft start? (Y/N)</span><input name="softStart" type="text" /></label>
        <label class="field"><span>Running amps / est. watts</span><input name="ampsWatts" type="text" /></label>
        <label class="field"><span>Well depth (ft)</span><input name="wellDepth" type="text" /></label>
        <label class="field"><span>Static water level (ft)</span><input name="staticLevel" type="text" /></label>
        <label class="field"><span>Pump setting depth (ft)</span><input name="pumpDepth" type="text" /></label>
        <label class="field"><span>Casing diameter</span><input name="casing" type="text" /></label>
        <label class="field"><span>Yield (gpm) / refill rate</span><input name="yield" type="text" /></label>
        <label class="field"><span>Cistern / storage capacity</span><input name="cisternCap" type="text" /></label>
        <label class="field"><span>Full depth / level marks</span><input name="fullDepth" type="text" /></label>
        <label class="field"><span>Well pump breaker # / size</span><input name="breaker" type="text" /></label>
        <label class="field"><span>Well service company</span><input name="serviceCo" type="text" /></label>
        <label class="field"><span>Permit / well log notes</span><textarea name="wellLog" rows="2"></textarea></label>
      </div>
    </div>

    <div class="panel">
      <h3>Step 2 — Run the well pump on the generator</h3>
      <div class="check-list" id="cl-ongen"></div>
      <div class="field-grid two" style="margin-top:0.75rem" id="run-notes">
        <label class="field"><span>Last start level</span><input name="lastStartLevel" type="text" /></label>
        <label class="field"><span>Last end level</span><input name="lastEndLevel" type="text" /></label>
        <label class="field"><span>Last run notes</span><textarea name="lastRunNotes" rows="2"></textarea></label>
      </div>
    </div>

    <div class="panel">
      <h3>Step 3 — Manual options (no power)</h3>
      <p class="section-lead">Hand-pump limits depend on <strong>static water level</strong>, not total well depth. Ask your well contractor before an emergency.</p>
      <div class="check-list" id="cl-manual"></div>
    </div>

    <div class="panel">
      <h3>Step 4 — Siphon from cistern / storage</h3>
      <p>A siphon only flows if the outlet is lower than the water surface. Buried cisterns often need a hand rotary/drum pump instead.</p>
      <div class="field-grid" id="siphon-form">
        <label class="field"><span>Siphon test result (test NOW)</span>
          <input name="siphonWorks" type="text" placeholder="Works / fails — use drum pump" />
        </label>
      </div>
      <div class="check-list" id="cl-siphon" style="margin-top:0.65rem"></div>
    </div>

    <div class="btn-row" style="margin-bottom:0.9rem">
      <button class="btn btn-primary" type="button" data-go="water-log">Water Treatment Log</button>
      <button class="btn" type="button" data-go="generator">Generator procedures</button>
    </div>

    ${notesField('well', notes.text)}
  `;

  const allForms = ['#path-form', '#well-form', '#run-notes', '#siphon-form'];
  allForms.forEach((sel) => applyFormValues(root.querySelector(sel), form.values || {}));

  const persist = async () => {
    const values = {};
    allForms.forEach((sel) => Object.assign(values, formValuesFrom(root.querySelector(sel))));
    await saveForm('well', values);
  };
  root.querySelectorAll('input, textarea').forEach((el) => {
    if (el.dataset.sectionNotes) return;
    el.addEventListener('change', async () => { await persist(); toast('Saved'); });
  });

  renderChecklist(root.querySelector('#cl-ongen'), 'well-on-gen', WELL_ON_GEN, onGen, setChecklistItem);
  renderChecklist(root.querySelector('#cl-siphon'), 'well-siphon', WELL_SIPHON, siphon, setChecklistItem);
  renderChecklist(root.querySelector('#cl-manual'), 'well-manual', MANUAL_OPTIONS, manual, setChecklistItem);

  root.querySelector('[data-go="water-log"]')?.addEventListener('click', () => navigate('logs', { tab: 'water' }));
  root.querySelector('[data-go="generator"]')?.addEventListener('click', () => navigate('generator'));
  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('well', e.target.value);
    toast('Notes saved');
  });
}
