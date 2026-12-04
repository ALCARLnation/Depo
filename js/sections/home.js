import { getCover, saveCover, getMeta, saveMeta, exportAll, importAll } from '../db.js';
import { esc, toast, downloadJson, readFileAsText, monthsSince, todayISO } from '../ui.js';
import { DISCLAIMER } from '../content/copy.js';

export async function renderHome(root, { navigate }) {
  const cover = await getCover();
  const meta = await getMeta();
  const due = monthsSince(meta.lastReviewed) >= 6;

  root.innerHTML = `
    <h1 class="section-title">Household Emergency Binder</h1>
    <p class="section-lead">Plans, checklists, and fill-in forms for power, water, food, and health emergencies. All data stays on this device.</p>

    ${due ? `<div class="review-banner"><strong>Review reminder:</strong> Update contacts, meds, allergies, and rotate food/batteries/fuel. Last reviewed: ${esc(meta.lastReviewed || 'never')}.</div>` : ''}

    <div class="emergency-box" id="emergency-start">
      <h2>In an emergency, start here</h2>
      <p>Life safety first. Call <strong>911</strong> for fire, injury, or a CO alarm.</p>
      <ol>
        <li><a href="#contacts" data-nav="contacts">Section 2</a> — contacts and shutoff locations</li>
        <li><a href="#guidelines" data-nav="guidelines">Section 3</a> — first hour checklist and escalation levels</li>
        <li><a href="#generator" data-nav="generator">Section 7</a> — generator if power out longer than 4 hours</li>
        <li><a href="#logs" data-nav="logs">Section 11</a> — quick reference cards</li>
      </ol>
    </div>

    <div class="panel" style="margin-top:0.9rem">
      <h3>Cover sheet</h3>
      <div class="field-grid two" id="cover-form">
        <label class="field"><span>Household name</span><input name="householdName" type="text" value="${esc(cover.householdName)}" /></label>
        <label class="field"><span>Address (for 911)</span><input name="address" type="text" value="${esc(cover.address)}" /></label>
        <label class="field"><span>Adults</span><input name="adults" type="text" value="${esc(cover.adults)}" /></label>
        <label class="field"><span>Children</span><input name="children" type="text" value="${esc(cover.children)}" /></label>
        <label class="field"><span>Pets</span><input name="pets" type="text" value="${esc(cover.pets)}" /></label>
        <label class="field"><span>Elevation (ft)</span><input name="elevation" type="text" value="${esc(cover.elevation)}" /></label>
        <label class="field"><span>Power utility</span><input name="powerUtility" type="text" value="${esc(cover.powerUtility)}" /></label>
        <label class="field"><span>Generator model</span><input name="generatorModel" type="text" value="${esc(cover.generatorModel)}" /></label>
        <label class="field"><span>Water treatment</span><input name="waterTreatment" type="text" value="${esc(cover.waterTreatment)}" /></label>
        <label class="field"><span>Propane tank (gal)</span><input name="propaneGal" type="text" value="${esc(cover.propaneGal)}" /></label>
        <label class="field"><span>Other fuel note</span><input name="fuelOtherNote" type="text" value="${esc(cover.fuelOtherNote)}" /></label>
      </div>
      <div class="check-list" style="margin-top:0.75rem" id="cover-flags">
        ${flag('interlock', 'Interlock installed', cover.interlock)}
        ${flag('transferSwitch', 'Transfer switch installed', cover.transferSwitch)}
        ${flag('waterCity', 'City / municipal water', cover.waterCity)}
        ${flag('waterWell', 'Private well', cover.waterWell)}
        ${flag('waterCistern', 'Cistern / storage tank', cover.waterCistern)}
        ${flag('fuelPropane', 'Propane', cover.fuelPropane)}
        ${flag('fuelNatGas', 'Natural gas', cover.fuelNatGas)}
        ${flag('fuelWood', 'Wood', cover.fuelWood)}
        ${flag('fuelOther', 'Grill / other', cover.fuelOther)}
      </div>
    </div>

    <div class="panel">
      <h3>Review every 6 months</h3>
      <div class="field-grid two">
        <label class="field"><span>Last reviewed</span><input id="lastReviewed" type="date" value="${esc(meta.lastReviewed)}" /></label>
        <label class="field"><span>Reviewed by</span><input id="reviewedBy" type="text" value="${esc(meta.reviewedBy)}" /></label>
      </div>
      <div class="btn-row" style="margin-top:0.65rem">
        <button class="btn" type="button" id="mark-reviewed">Mark reviewed today</button>
      </div>
    </div>

    <div class="panel no-print">
      <h3>Backup</h3>
      <p class="section-lead" style="margin-bottom:0.65rem">One-tap export of all checkboxes, forms, and logs as JSON. Import to restore on this or another device.</p>
      <div class="btn-row">
        <button class="btn btn-primary" type="button" id="export-btn">Export JSON backup</button>
        <button class="btn" type="button" id="import-btn">Import JSON…</button>
        <input type="file" id="import-file" accept="application/json,.json" class="hidden" />
        <button class="btn" type="button" id="print-btn">Print-friendly view</button>
      </div>
    </div>

    <div class="disclaimer"><strong>Safety:</strong> ${esc(DISCLAIMER.slice(0, 280))}… <button class="btn btn-ghost" type="button" id="show-disclaimer" style="min-height:40px">Read full disclaimer</button></div>
  `;

  root.querySelectorAll('[data-nav]').forEach((a) => {
    a.addEventListener('click', (e) => {
      e.preventDefault();
      navigate(a.dataset.nav);
    });
  });

  const saveCoverField = async () => {
    const patch = {};
    root.querySelectorAll('#cover-form input').forEach((el) => { patch[el.name] = el.value; });
    root.querySelectorAll('#cover-flags input').forEach((el) => { patch[el.name] = el.checked; });
    await saveCover(patch);
  };
  root.querySelectorAll('#cover-form input, #cover-flags input').forEach((el) => {
    el.addEventListener('change', saveCoverField);
    el.addEventListener('input', saveCoverField);
  });

  $('#lastReviewed', root)?.addEventListener('change', async (e) => {
    await saveMeta({ lastReviewed: e.target.value });
    toast('Review date saved');
  });
  $('#reviewedBy', root)?.addEventListener('change', async (e) => {
    await saveMeta({ reviewedBy: e.target.value });
  });
  $('#mark-reviewed', root)?.addEventListener('click', async () => {
    const today = todayISO();
    $('#lastReviewed', root).value = today;
    await saveMeta({ lastReviewed: today });
    toast('Marked reviewed today');
  });

  $('#export-btn', root)?.addEventListener('click', async () => {
    const dump = await exportAll();
    downloadJson(`emergency-binder-backup-${todayISO()}.json`, dump);
    toast('Backup exported');
  });

  $('#import-btn', root)?.addEventListener('click', () => $('#import-file', root).click());
  $('#import-file', root)?.addEventListener('change', async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const text = await readFileAsText(file);
      const dump = JSON.parse(text);
      if (!confirm('Replace all local binder data with this backup?')) return;
      await importAll(dump, { replace: true });
      toast('Backup imported');
      navigate('home');
    } catch (err) {
      console.error(err);
      toast('Import failed — invalid JSON');
    }
  });

  $('#print-btn', root)?.addEventListener('click', () => window.print());
  $('#show-disclaimer', root)?.addEventListener('click', () => {
    document.dispatchEvent(new CustomEvent('heb:show-disclaimer'));
  });
}

function flag(name, label, checked) {
  return `<label class="check-item"><input type="checkbox" name="${name}" ${checked ? 'checked' : ''} /><span class="check-label">${esc(label)}</span></label>`;
}

function $(sel, root) { return root.querySelector(sel); }
