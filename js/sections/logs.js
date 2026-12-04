import {
  getAll, put, del, uid, putMany, getForm
} from '../db.js';
import { EQUIPMENT_SEED } from '../content/copy.js';
import { esc, toast, todayISO } from '../ui.js';

const TABS = [
  { id: 'food', label: 'Food log' },
  { id: 'generator', label: 'Generator' },
  { id: 'water', label: 'Water' },
  { id: 'ration', label: 'Ration' },
  { id: 'people', label: 'People & pets' },
  { id: 'equipment', label: 'Equipment' },
  { id: 'cards', label: 'Quick cards' }
];

async function ensureEquipment() {
  const existing = await getAll('equipment');
  if (existing.length) return existing;
  await putMany('equipment', EQUIPMENT_SEED.map((r) => ({ ...r })));
  return EQUIPMENT_SEED.map((r) => ({ ...r }));
}

export async function renderLogs(root, opts = {}) {
  let tab = opts.tab || 'food';
  let food = await getAll('foodLog');
  let gen = await getAll('generatorLog');
  let water = await getAll('waterLog');
  let ration = await getAll('rationLog');
  let members = await getAll('members');
  let pets = await getAll('pets');
  let equipment = await ensureEquipment();
  const rationTargets = await getForm('food');

  const paint = () => {
    root.innerHTML = `
      <h1 class="section-title">11. Logs, Forms & Quick Cards</h1>
      <p class="section-lead">Add, edit, and delete rows. Everything saves on this device.</p>
      <div class="pill-tabs" id="log-tabs">
        ${TABS.map((t) => `<button type="button" data-tab="${t.id}" class="${t.id===tab?'active':''}">${esc(t.label)}</button>`).join('')}
      </div>
      <div id="log-body">${renderTab()}</div>
    `;

    root.querySelectorAll('#log-tabs button').forEach((b) => {
      b.addEventListener('click', () => { tab = b.dataset.tab; paint(); });
    });
    wireTab();
  };

  function renderTab() {
    if (tab === 'food') return foodTable();
    if (tab === 'generator') return genTable();
    if (tab === 'water') return waterTable();
    if (tab === 'ration') return rationTable();
    if (tab === 'people') return peopleTables();
    if (tab === 'equipment') return equipTable();
    return quickCards();
  }

  function foodTable() {
    return `
      <div class="panel">
        <h3>Food Inventory & Rotation Log</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Item</th><th>Bin</th><th>Qty</th><th>Bought</th><th>Best-by</th><th>Rotate-by</th><th>Allergy</th><th>Init</th><th></th></tr></thead>
            <tbody>
              ${food.map((r) => rowInputs('foodLog', r, [
                'item','bin','qty','bought','bestBy','rotateBy','allergyTag','init'
              ])).join('') || emptyRow(9)}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem">
          <button class="btn btn-primary" type="button" data-add="food">Add row</button>
          <button class="btn" type="button" onclick="window.print()">Print</button>
        </div>
      </div>`;
  }

  function genTable() {
    return `
      <div class="panel">
        <h3>Generator Run Log</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Date</th><th>Start</th><th>Stop</th><th>Hrs</th><th>Fuel</th><th>Tank %</th><th>Loads</th><th>Oil OK</th><th>Init</th><th></th></tr></thead>
            <tbody>
              ${gen.map((r) => `
                <tr>
                  <td><input data-store="generatorLog" data-id="${esc(r.id)}" data-f="date" type="date" value="${esc(r.date || '')}" /></td>
                  <td><input data-store="generatorLog" data-id="${esc(r.id)}" data-f="start" type="time" value="${esc(r.start || '')}" /></td>
                  <td><input data-store="generatorLog" data-id="${esc(r.id)}" data-f="stop" type="time" value="${esc(r.stop || '')}" /></td>
                  <td><input type="text" data-store="generatorLog" data-id="${esc(r.id)}" data-f="hrs" value="${esc(r.hrs || '')}" /></td>
                  <td><input type="text" data-store="generatorLog" data-id="${esc(r.id)}" data-f="fuel" value="${esc(r.fuel || '')}" /></td>
                  <td><input type="text" data-store="generatorLog" data-id="${esc(r.id)}" data-f="tankPct" value="${esc(r.tankPct || '')}" /></td>
                  <td><input type="text" data-store="generatorLog" data-id="${esc(r.id)}" data-f="loads" value="${esc(r.loads || '')}" /></td>
                  <td><input data-store="generatorLog" data-id="${esc(r.id)}" data-f="oilOk" type="checkbox" ${r.oilOk ? 'checked' : ''} /></td>
                  <td><input type="text" data-store="generatorLog" data-id="${esc(r.id)}" data-f="init" value="${esc(r.init || '')}" /></td>
                  <td><button class="btn" type="button" data-del-store="generatorLog" data-del="${esc(r.id)}">Del</button></td>
                </tr>`).join('') || emptyRow(10)}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem">
          <button class="btn btn-primary" type="button" data-add="generator">Add run</button>
          <button class="btn" type="button" onclick="window.print()">Print</button>
        </div>
      </div>`;
  }

  function waterTable() {
    return `
      <div class="panel">
        <h3>Water Treatment Log</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Date</th><th>Source</th><th>Gallons</th><th>Filter</th><th>Boil 3 min</th><th>Bleach drops</th><th>Wait</th><th>Stored in</th><th>Init</th><th></th></tr></thead>
            <tbody>
              ${water.map((r) => `
                <tr>
                  <td><input data-store="waterLog" data-id="${esc(r.id)}" data-f="date" type="date" value="${esc(r.date || '')}" /></td>
                  <td><input type="text" data-store="waterLog" data-id="${esc(r.id)}" data-f="source" value="${esc(r.source || '')}" /></td>
                  <td><input type="text" data-store="waterLog" data-id="${esc(r.id)}" data-f="gallons" value="${esc(r.gallons || '')}" /></td>
                  <td><input data-store="waterLog" data-id="${esc(r.id)}" data-f="filter" type="checkbox" ${r.filter ? 'checked' : ''} /></td>
                  <td><input data-store="waterLog" data-id="${esc(r.id)}" data-f="boil" type="checkbox" ${r.boil ? 'checked' : ''} /></td>
                  <td><input type="text" data-store="waterLog" data-id="${esc(r.id)}" data-f="bleachDrops" value="${esc(r.bleachDrops || '')}" /></td>
                  <td><input type="text" data-store="waterLog" data-id="${esc(r.id)}" data-f="wait" value="${esc(r.wait || '30 min')}" /></td>
                  <td><input type="text" data-store="waterLog" data-id="${esc(r.id)}" data-f="storedIn" value="${esc(r.storedIn || '')}" /></td>
                  <td><input type="text" data-store="waterLog" data-id="${esc(r.id)}" data-f="init" value="${esc(r.init || '')}" /></td>
                  <td><button class="btn" type="button" data-del-store="waterLog" data-del="${esc(r.id)}">Del</button></td>
                </tr>`).join('') || emptyRow(10)}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem">
          <button class="btn btn-primary" type="button" data-add="water">Add treatment</button>
          <button class="btn" type="button" onclick="window.print()">Print</button>
        </div>
      </div>`;
  }

  function rationTable() {
    const v = rationTargets.values || {};
    return `
      <div class="panel">
        <h3>Ration Tracker</h3>
        <p class="section-lead">Targets from Section 5: Full ${esc(v.kcalFull || '—')} · 80% ${esc(v.kcal80 || '—')} · 65% ${esc(v.kcal65 || '—')}. Children stay at full. Days left = kcal remaining ÷ kcal planned/day.</p>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Date</th><th>Day #</th><th>Level</th><th>kcal planned</th><th>kcal remaining</th><th>Days left</th><th>Trigger</th><th>Notes</th><th></th></tr></thead>
            <tbody>
              ${ration.map((r) => `
                <tr>
                  <td><input data-store="rationLog" data-id="${esc(r.id)}" data-f="date" type="date" value="${esc(r.date || '')}" /></td>
                  <td><input type="text" data-store="rationLog" data-id="${esc(r.id)}" data-f="dayNum" value="${esc(r.dayNum || '')}" /></td>
                  <td>
                    <select data-store="rationLog" data-id="${esc(r.id)}" data-f="level">
                      ${['Full','80%','65%'].map((l) => `<option ${r.level===l?'selected':''}>${l}</option>`).join('')}
                    </select>
                  </td>
                  <td><input type="text" data-store="rationLog" data-id="${esc(r.id)}" data-f="kcalPlanned" value="${esc(r.kcalPlanned || '')}" /></td>
                  <td><input type="text" data-store="rationLog" data-id="${esc(r.id)}" data-f="kcalRemaining" value="${esc(r.kcalRemaining || '')}" /></td>
                  <td><input type="text" data-store="rationLog" data-id="${esc(r.id)}" data-f="daysLeft" value="${esc(r.daysLeft || '')}" /></td>
                  <td><input type="text" data-store="rationLog" data-id="${esc(r.id)}" data-f="trigger" value="${esc(r.trigger || '')}" /></td>
                  <td><input type="text" data-store="rationLog" data-id="${esc(r.id)}" data-f="notes" value="${esc(r.notes || '')}" /></td>
                  <td><button class="btn" type="button" data-del-store="rationLog" data-del="${esc(r.id)}">Del</button></td>
                </tr>`).join('') || emptyRow(9)}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem">
          <button class="btn btn-primary" type="button" data-add="ration">Add day</button>
          <button class="btn" type="button" onclick="window.print()">Print</button>
        </div>
      </div>`;
  }

  function peopleTables() {
    return `
      <div class="panel">
        <h3>Household members & medical info</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Name</th><th>Birth date</th><th>Blood</th><th>Allergies / diet</th><th>Medications</th><th>Conditions / devices</th><th>Doctor</th><th></th></tr></thead>
            <tbody>
              ${members.map((r) => rowInputs('members', r, [
                'name','birthDate','bloodType','allergies','medications','conditions','doctor'
              ])).join('') || emptyRow(8)}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem"><button class="btn btn-primary" type="button" data-add="member">Add person</button></div>
      </div>
      <div class="panel">
        <h3>Pets</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Name / species</th><th>Food & amount/day</th><th>Medications</th><th>Vet / microchip</th><th></th></tr></thead>
            <tbody>
              ${pets.map((r) => rowInputs('pets', r, [
                'name','food','medications','vet'
              ])).join('') || emptyRow(5)}
            </tbody>
          </table>
        </div>
        <div class="btn-row" style="margin-top:0.65rem"><button class="btn btn-primary" type="button" data-add="pet">Add pet</button></div>
      </div>`;
  }

  function equipTable() {
    return `
      <div class="panel">
        <h3>Equipment we own</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Equipment</th><th>Make / model</th><th>Serial #</th><th>Manual location</th><th>Service / filter notes</th></tr></thead>
            <tbody>
              ${equipment.map((r) => `
                <tr>
                  <td>${esc(r.equipment)}</td>
                  <td><input type="text" data-store="equipment" data-id="${esc(r.id)}" data-f="makeModel" value="${esc(r.makeModel || '')}" /></td>
                  <td><input type="text" data-store="equipment" data-id="${esc(r.id)}" data-f="serial" value="${esc(r.serial || '')}" /></td>
                  <td><input type="text" data-store="equipment" data-id="${esc(r.id)}" data-f="manual" value="${esc(r.manual || '')}" /></td>
                  <td><input type="text" data-store="equipment" data-id="${esc(r.id)}" data-f="notes" value="${esc(r.notes || '')}" /></td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
      </div>`;
  }

  function quickCards() {
    return `
      <div class="panel no-print">
        <div class="btn-row"><button class="btn btn-primary" type="button" onclick="window.print()">Print quick cards</button></div>
      </div>
      <div class="quick-card">
        <h3>Bleach dosing (unscented)</h3>
        <table>
          <thead><tr><th>Bleach</th><th>1 gal clear</th><th>1 gal cloudy</th><th>5 gal clear</th></tr></thead>
          <tbody>
            <tr><td>6%</td><td>8 drops</td><td>16 drops</td><td>40 drops</td></tr>
            <tr><td>8.25%</td><td>6 drops</td><td>12 drops</td><td>30 drops</td></tr>
          </tbody>
        </table>
        <p>Stir, wait 30 min. Faint chlorine smell = OK. Prefer: filter → rolling boil 3 min.</p>
      </div>
      <div class="quick-card">
        <h3>Generator start / stop</h3>
        <p><strong>START:</strong></p>
        <ol>
          <li>20+ ft from house, exhaust away</li>
          <li>Check oil · all breakers OFF</li>
          <li>Fuel: LPG OPEN or gas ON; set selector</li>
          <li>Choke (per manual) → start</li>
          <li>Warm 2–3 min → interlock procedure</li>
        </ol>
        <p><strong>STOP:</strong> Loads OFF → panel gen breaker OFF → outlet breaker OFF → unload 2–3 min → engine OFF → close fuel → log hours.</p>
      </div>
      <div class="quick-card">
        <h3>Interlock: Grid → Generator</h3>
        <ol>
          <li>Big loads OFF (water heater, range, well pump)</li>
          <li>MAIN OFF · slide interlock</li>
          <li>Cord: inlet, then generator outlet</li>
          <li>Start & warm up · outlet breaker ON · panel gen breaker ON</li>
          <li>Block A one at a time · ONE Block B at a time</li>
        </ol>
      </div>
      <div class="quick-card">
        <h3>Interlock: Generator → Grid</h3>
        <ol>
          <li>Confirm grid is back</li>
          <li>Block B then Block A OFF</li>
          <li>Panel gen breaker OFF · outlet OFF · cool down · stop</li>
          <li>Slide interlock back · MAIN ON · circuits one at a time</li>
          <li>Unplug · close propane · log</li>
        </ol>
        <p class="danger-text">NEVER backfeed without the interlock.</p>
      </div>`;
  }

  function rowInputs(store, r, fields) {
    return `<tr>${fields.map((f) =>
      `<td><input type="text" data-store="${store}" data-id="${esc(r.id)}" data-f="${f}" value="${esc(r[f] || '')}" /></td>`
    ).join('')}<td><button class="btn" type="button" data-del-store="${store}" data-del="${esc(r.id)}">Del</button></td></tr>`;
  }

  function emptyRow(cols) {
    return `<tr><td colspan="${cols}" class="empty">No rows yet — tap Add.</td></tr>`;
  }

  function listFor(store) {
    if (store === 'foodLog') return food;
    if (store === 'generatorLog') return gen;
    if (store === 'waterLog') return water;
    if (store === 'rationLog') return ration;
    if (store === 'members') return members;
    if (store === 'pets') return pets;
    if (store === 'equipment') return equipment;
    return [];
  }

  function setList(store, list) {
    if (store === 'foodLog') food = list;
    if (store === 'generatorLog') gen = list;
    if (store === 'waterLog') water = list;
    if (store === 'rationLog') ration = list;
    if (store === 'members') members = list;
    if (store === 'pets') pets = list;
    if (store === 'equipment') equipment = list;
  }

  function wireTab() {
    root.querySelectorAll('input[data-store], select[data-store]').forEach((el) => {
      el.addEventListener('change', async () => {
        const store = el.dataset.store;
        const list = listFor(store);
        const row = list.find((r) => r.id === el.dataset.id);
        if (!row) return;
        row[el.dataset.f] = el.type === 'checkbox' ? el.checked : el.value;
        if (store === 'rationLog') {
          const planned = Number(row.kcalPlanned);
          const remaining = Number(row.kcalRemaining);
          if (planned > 0 && remaining >= 0) {
            row.daysLeft = (remaining / planned).toFixed(1);
            const daysInput = root.querySelector(`input[data-id="${row.id}"][data-f="daysLeft"]`);
            if (daysInput) daysInput.value = row.daysLeft;
          }
        }
        if (store === 'generatorLog' && row.start && row.stop && !row.hrs) {
          row.hrs = calcHours(row.start, row.stop);
          const hrsInput = root.querySelector(`input[data-id="${row.id}"][data-f="hrs"]`);
          if (hrsInput && !hrsInput.value) hrsInput.value = row.hrs;
        }
        await put(store, row);
        toast('Saved');
      });
    });

    root.querySelectorAll('[data-del]').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const store = btn.dataset.delStore;
        await del(store, btn.dataset.del);
        setList(store, listFor(store).filter((r) => r.id !== btn.dataset.del));
        paint();
      });
    });

    root.querySelector('[data-add="food"]')?.addEventListener('click', async () => {
      const row = { id: uid('food'), item: '', bin: '', qty: '', bought: todayISO(), bestBy: '', rotateBy: '', allergyTag: '', init: '' };
      await put('foodLog', row); food.push(row); paint();
    });
    root.querySelector('[data-add="generator"]')?.addEventListener('click', async () => {
      const row = { id: uid('gen'), date: todayISO(), start: '', stop: '', hrs: '', fuel: '', tankPct: '', loads: '', oilOk: false, init: '' };
      await put('generatorLog', row); gen.push(row); paint();
    });
    root.querySelector('[data-add="water"]')?.addEventListener('click', async () => {
      const row = { id: uid('water'), date: todayISO(), source: '', gallons: '', filter: false, boil: false, bleachDrops: '', wait: '30 min', storedIn: '', init: '' };
      await put('waterLog', row); water.push(row); paint();
    });
    root.querySelector('[data-add="ration"]')?.addEventListener('click', async () => {
      const row = { id: uid('ration'), date: todayISO(), dayNum: String(ration.length + 1), level: 'Full', kcalPlanned: rationTargets.values?.kcalFull || '', kcalRemaining: '', daysLeft: '', trigger: '', notes: '' };
      await put('rationLog', row); ration.push(row); paint();
    });
    root.querySelector('[data-add="member"]')?.addEventListener('click', async () => {
      const row = { id: uid('member'), name: '', birthDate: '', bloodType: '', allergies: '', medications: '', conditions: '', doctor: '' };
      await put('members', row); members.push(row); paint();
    });
    root.querySelector('[data-add="pet"]')?.addEventListener('click', async () => {
      const row = { id: uid('pet'), name: '', food: '', medications: '', vet: '' };
      await put('pets', row); pets.push(row); paint();
    });
  }

  paint();
}

function calcHours(start, stop) {
  const [sh, sm] = start.split(':').map(Number);
  const [eh, em] = stop.split(':').map(Number);
  let mins = (eh * 60 + em) - (sh * 60 + sm);
  if (mins < 0) mins += 24 * 60;
  return (mins / 60).toFixed(2);
}

export async function searchLogs(query) {
  const q = query.toLowerCase();
  const [food, gen, water, ration, members] = await Promise.all([
    getAll('foodLog'), getAll('generatorLog'), getAll('waterLog'), getAll('rationLog'), getAll('members')
  ]);
  const hits = [];
  food.forEach((r) => { if (`${r.item} ${r.bin} ${r.allergyTag}`.toLowerCase().includes(q)) hits.push({ section: 'logs', title: r.item || 'Food row', meta: 'Food log' }); });
  gen.forEach((r) => { if (`${r.date} ${r.loads} ${r.fuel}`.toLowerCase().includes(q)) hits.push({ section: 'logs', title: `Generator ${r.date || ''}`, meta: r.loads || 'Generator log' }); });
  water.forEach((r) => { if (`${r.date} ${r.source} ${r.storedIn}`.toLowerCase().includes(q)) hits.push({ section: 'logs', title: `Water ${r.date || ''}`, meta: r.source || 'Water log' }); });
  ration.forEach((r) => { if (`${r.date} ${r.level} ${r.notes}`.toLowerCase().includes(q)) hits.push({ section: 'logs', title: `Ration day ${r.dayNum || ''}`, meta: r.level || 'Ration' }); });
  members.forEach((r) => { if (`${r.name} ${r.allergies} ${r.medications}`.toLowerCase().includes(q)) hits.push({ section: 'logs', title: r.name || 'Member', meta: 'Household members' }); });
  return hits;
}
