import { getAll, put, del, uid, getChecklist, setChecklistItem, getNotes, saveNotes } from '../db.js';
import { SANITATION } from '../content/checklists.js';
import { MEDICAL_DISCLAIMER } from '../content/copy.js';
import { esc, renderChecklist, notesField, toast } from '../ui.js';

export async function renderHealth(root) {
  let allergies = await getAll('allergies');
  const [san, notes] = await Promise.all([getChecklist('sanitation'), getNotes('health')]);

  const paint = () => {
    root.innerHTML = `
      <h1 class="section-title">4. Health & Hygiene</h1>
      <div class="disclaimer"><strong>Medical disclaimer:</strong> ${esc(MEDICAL_DISCLAIMER)}</div>

      <div class="panel">
        <h3>Sanitation & handwashing</h3>
        <div class="check-list" id="cl-san"></div>
      </div>

      <div class="panel">
        <h3>First-aid quick reference</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Situation</th><th>Do this</th></tr></thead>
            <tbody>
              <tr><td>Severe bleeding</td><td>Firm direct pressure. Add gauze, don't remove. Tourniquet if pressure fails. Call 911.</td></tr>
              <tr><td>Burns</td><td>Cool running water 10–20 min. Cover loosely. No butter or ice.</td></tr>
              <tr><td>Cuts</td><td>Clean with treated water. Close with strips. Watch for infection.</td></tr>
              <tr><td>Dehydration / diarrhea</td><td>ORS, small frequent sips. Toddler no wet diaper 6–8 hrs: get help.</td></tr>
              <tr><td>CO poisoning</td><td class="danger-text">Fresh air immediately → call 911. Generators outdoors only.</td></tr>
            </tbody>
          </table>
        </div>
      </div>

      <div class="panel" style="border-color:#c62828">
        <h3>Anaphylaxis reminder</h3>
        <p class="danger-text">Not medical advice. Call 911. Use prescribed epinephrine per doctor's action plan.</p>
        <p>Hives plus breathing trouble, throat tightness, repeated vomiting, pale/floppy toddler, or sense of doom → give epinephrine immediately, then call 911. Lay flat with legs raised (or sit if struggling to breathe). 2nd dose after 5–15 min if not improving, per action plan.</p>
      </div>

      <div class="panel">
        <h3>Allergy table</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Person</th><th>Avoid</th><th>Severity</th><th>Action plan location</th><th></th></tr></thead>
            <tbody>
              ${allergies.map((a) => `
                <tr>
                  <td><input data-id="${esc(a.id)}" data-f="person" value="${esc(a.person || '')}" /></td>
                  <td><input data-id="${esc(a.id)}" data-f="avoid" value="${esc(a.avoid || '')}" /></td>
                  <td><input data-id="${esc(a.id)}" data-f="severity" value="${esc(a.severity || '')}" /></td>
                  <td><input data-id="${esc(a.id)}" data-f="actionPlan" value="${esc(a.actionPlan || '')}" /></td>
                  <td><button class="btn" type="button" data-del="${esc(a.id)}">Del</button></td>
                </tr>`).join('') || '<tr><td colspan="5" class="empty">No allergy rows yet.</td></tr>'}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem">
          <button class="btn btn-primary" type="button" id="add-allergy">Add allergy row</button>
        </div>
      </div>

      ${notesField('health', notes.text)}
    `;

    renderChecklist(root.querySelector('#cl-san'), 'sanitation', SANITATION, san, setChecklistItem);

    root.querySelectorAll('input[data-id]').forEach((input) => {
      input.addEventListener('change', async () => {
        const row = allergies.find((a) => a.id === input.dataset.id);
        if (!row) return;
        row[input.dataset.f] = input.value;
        await put('allergies', row);
        toast('Saved');
      });
    });
    root.querySelector('#add-allergy')?.addEventListener('click', async () => {
      const row = { id: uid('allergy'), person: '', avoid: '', severity: '', actionPlan: '' };
      await put('allergies', row);
      allergies.push(row);
      paint();
    });
    root.querySelectorAll('[data-del]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        await del('allergies', btn.dataset.del);
        allergies = allergies.filter((a) => a.id !== btn.dataset.del);
        paint();
      });
    });
    root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
      await saveNotes('health', e.target.value);
      toast('Notes saved');
    });
  };

  paint();
}
