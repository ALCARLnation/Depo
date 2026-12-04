import { getChecklist, setChecklistItem, getNotes, saveNotes } from '../db.js';
import { FIRST_HOUR, FIRST_24, FIRST_WEEK, GO_BAG, ESCALATION, DAILY_ROUTINE } from '../content/checklists.js';
import { esc, renderChecklist, notesField, toast } from '../ui.js';

export async function renderGuidelines(root) {
  const [h, d, w, g, notes] = await Promise.all([
    getChecklist('first-hour'),
    getChecklist('first-24'),
    getChecklist('first-week'),
    getChecklist('go-bag'),
    getNotes('guidelines')
  ]);

  root.innerHTML = `
    <h1 class="section-title">3. General Guidelines</h1>
    <p class="section-lead">Stay calm, stay safe. Assign one adult as Lead and one as Logistics.</p>

    <div class="panel">
      <h3>The First Hour</h3>
      <div class="check-list" id="cl-hour"></div>
    </div>
    <div class="panel">
      <h3>The First 24 Hours</h3>
      <div class="check-list" id="cl-24"></div>
    </div>
    <div class="panel">
      <h3>The First Week</h3>
      <div class="check-list" id="cl-week"></div>
    </div>

    <div class="panel">
      <h3>Shelter in place vs. evacuate</h3>
      <div class="table-wrap">
        <table class="data">
          <thead><tr><th>Shelter in place when…</th><th>Evacuate when…</th></tr></thead>
          <tbody>
            <tr><td>Winter storm, blizzard, extreme cold, or grid outage</td><td>Evacuation order issued — always obey</td></tr>
            <tr><td>Roads unsafe and home intact / heatable</td><td>Wildfire or smoke approaching; small children at risk</td></tr>
            <tr><td>Water, food, and power plans working</td><td>Flooding, gas leak, or structural damage</td></tr>
            <tr><td>Outside air hazardous: close windows/HVAC</td><td>No safe heat in sub-freezing weather without generator</td></tr>
            <tr><td></td><td>Medical need can't be met at home</td></tr>
          </tbody>
        </table>
      </div>
    </div>

    <div class="panel">
      <h3>Go-bag checklist</h3>
      <div class="check-list" id="cl-gobag"></div>
    </div>

    <div class="panel">
      <h3>Escalation decision tree</h3>
      <p class="section-lead">Tap a level to show/hide actions. Step down a level when conditions improve for 48 hours.</p>
      <div class="cards" id="escalation">
        ${ESCALATION.map((e) => `
          <button type="button" class="tap-card l${e.level}" data-level="${e.id}">
            <div class="level">Level ${e.level}</div>
            <h3>${esc(e.title)}</h3>
            <div>${esc(e.trigger)}</div>
            <div class="body"><strong>Actions:</strong> ${esc(e.actions)}</div>
          </button>`).join('')}
      </div>
    </div>

    <div class="panel">
      <h3>Daily routine (sample)</h3>
      <div class="table-wrap">
        <table class="data">
          <thead><tr><th>Time</th><th>Task</th><th>Who</th></tr></thead>
          <tbody>
            ${DAILY_ROUTINE.map((r) => `<tr><td>${esc(r.time)}</td><td>${esc(r.task)}</td><td>${esc(r.who)}</td></tr>`).join('')}
          </tbody>
        </table>
      </div>
    </div>

    ${notesField('guidelines', notes.text)}
  `;

  const onToggle = async (id, itemId, checked) => {
    await setChecklistItem(id, itemId, checked);
  };
  renderChecklist(root.querySelector('#cl-hour'), 'first-hour', FIRST_HOUR, h, onToggle);
  renderChecklist(root.querySelector('#cl-24'), 'first-24', FIRST_24, d, onToggle);
  renderChecklist(root.querySelector('#cl-week'), 'first-week', FIRST_WEEK, w, onToggle);
  renderChecklist(root.querySelector('#cl-gobag'), 'go-bag', GO_BAG, g, onToggle);

  root.querySelectorAll('.tap-card').forEach((card) => {
    card.addEventListener('click', () => card.classList.toggle('open'));
  });

  root.querySelector('[data-section-notes]')?.addEventListener('change', async (e) => {
    await saveNotes('guidelines', e.target.value);
    toast('Notes saved');
  });
}
