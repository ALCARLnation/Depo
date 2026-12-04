import { getAll, put, putMany, getForm, saveForm } from '../db.js';
import { CONTACT_SEED, SHUTOFF_SEED, KEYINFO_SEED } from '../content/copy.js';
import { esc, toast } from '../ui.js';

async function ensure(store, seed) {
  const existing = await getAll(store);
  if (existing.length) return existing;
  await putMany(store, seed.map((r) => ({ ...r })));
  return seed.map((r) => ({ ...r }));
}

export async function renderContacts(root) {
  let contacts = await ensure('contacts', CONTACT_SEED);
  let shutoffs = await ensure('shutoffs', SHUTOFF_SEED);
  let keyInfo = await ensure('keyInfo', KEYINFO_SEED);
  const meeting = await getForm('meeting-plan');

  const paint = () => {
    root.innerHTML = `
      <h1 class="section-title">2. Emergency Contacts & Key Info</h1>
      <p class="section-lead">Fill these in before you need them. Verify numbers every 6 months.</p>

      <div class="panel">
        <h3>Contacts</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Contact</th><th>Phone</th><th>Notes</th></tr></thead>
            <tbody>
              ${contacts.map((c) => `
                <tr>
                  <td><input data-store="contacts" data-id="${esc(c.id)}" data-field="name" value="${esc(c.name)}" /></td>
                  <td><input data-store="contacts" data-id="${esc(c.id)}" data-field="phone" value="${esc(c.phone)}" inputmode="tel" /></td>
                  <td><input data-store="contacts" data-id="${esc(c.id)}" data-field="notes" value="${esc(c.notes || '')}" /></td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
      </div>

      <div class="panel">
        <h3>Shutoffs & key locations</h3>
        <div class="table-wrap">
          <table class="data">
            <thead><tr><th>Item</th><th>Location</th><th>How to operate</th></tr></thead>
            <tbody>
              ${shutoffs.map((s) => `
                <tr>
                  <td>${esc(s.item)}</td>
                  <td><input data-store="shutoffs" data-id="${esc(s.id)}" data-field="location" value="${esc(s.location || '')}" /></td>
                  <td><input data-store="shutoffs" data-id="${esc(s.id)}" data-field="how" value="${esc(s.how || '')}" /></td>
                </tr>`).join('')}
            </tbody>
          </table>
        </div>
      </div>

      <div class="panel">
        <h3>Household key information</h3>
        <div class="field-grid">
          ${keyInfo.map((k) => `
            <label class="field"><span>${esc(k.label)}</span>
              <input data-store="keyInfo" data-id="${esc(k.id)}" data-field="value" value="${esc(k.value || '')}" />
            </label>`).join('')}
        </div>
      </div>

      <div class="panel">
        <h3>Communication plan & meeting points</h3>
        <div class="field-grid">
          ${['primaryMeeting','secondaryMeeting','outOfArea','relayContact','radioCheckIns','noteLeftAt'].map((key) => {
            const labels = {
              primaryMeeting: 'Primary meeting point (near home)',
              secondaryMeeting: 'Secondary meeting point (in town)',
              outOfArea: 'Out-of-area meeting point / relative',
              relayContact: 'Out-of-state relay contact',
              radioCheckIns: 'Radio check-in times',
              noteLeftAt: 'Note left at house if you leave'
            };
            return `<label class="field"><span>${labels[key]}</span><input name="${key}" value="${esc(meeting.values?.[key] || '')}" /></label>`;
          }).join('')}
        </div>
      </div>
    `;

    root.querySelectorAll('input[data-store]').forEach((input) => {
      input.addEventListener('change', async () => {
        const store = input.dataset.store;
        const id = input.dataset.id;
        const field = input.dataset.field;
        const list = store === 'contacts' ? contacts : store === 'shutoffs' ? shutoffs : keyInfo;
        const row = list.find((r) => r.id === id);
        if (!row) return;
        row[field] = input.value;
        await put(store, row);
        toast('Saved');
      });
    });

    root.querySelectorAll('.panel:last-child input[name]').forEach((input) => {
      input.addEventListener('change', async () => {
        const values = { ...(meeting.values || {}) };
        values[input.name] = input.value;
        meeting.values = values;
        await saveForm('meeting-plan', values);
        toast('Saved');
      });
    });
  };

  paint();
}

export async function searchContacts(query) {
  const q = query.toLowerCase();
  const contacts = await ensure('contacts', CONTACT_SEED);
  const shutoffs = await ensure('shutoffs', SHUTOFF_SEED);
  return [
    ...contacts.filter((c) => `${c.name} ${c.phone} ${c.notes}`.toLowerCase().includes(q))
      .map((c) => ({ section: 'contacts', title: c.name, meta: c.phone || 'Contact' })),
    ...shutoffs.filter((s) => `${s.item} ${s.location} ${s.how}`.toLowerCase().includes(q))
      .map((s) => ({ section: 'contacts', title: s.item, meta: s.location || 'Shutoff' }))
  ];
}
