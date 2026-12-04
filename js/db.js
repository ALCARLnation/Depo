/** IndexedDB persistence for Household Emergency Binder */
const DB_NAME = 'emergency-binder';
const DB_VERSION = 1;

const STORES = [
  'meta',
  'cover',
  'inventory',
  'contacts',
  'shutoffs',
  'keyInfo',
  'checklists',
  'forms',
  'allergies',
  'members',
  'pets',
  'equipment',
  'foodLog',
  'generatorLog',
  'waterLog',
  'rationLog',
  'notes'
];

let dbPromise = null;

function openDb() {
  if (dbPromise) return dbPromise;
  dbPromise = new Promise((resolve, reject) => {
    const req = indexedDB.open(DB_NAME, DB_VERSION);
    req.onupgradeneeded = () => {
      const db = req.result;
      for (const name of STORES) {
        if (!db.objectStoreNames.contains(name)) {
          db.createObjectStore(name, { keyPath: 'id' });
        }
      }
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
  return dbPromise;
}

function tx(store, mode = 'readonly') {
  return openDb().then((db) => db.transaction(store, mode).objectStore(store));
}

export async function get(store, id) {
  const s = await tx(store);
  return new Promise((resolve, reject) => {
    const req = s.get(id);
    req.onsuccess = () => resolve(req.result || null);
    req.onerror = () => reject(req.error);
  });
}

export async function getAll(store) {
  const s = await tx(store);
  return new Promise((resolve, reject) => {
    const req = s.getAll();
    req.onsuccess = () => resolve(req.result || []);
    req.onerror = () => reject(req.error);
  });
}

export async function put(store, value) {
  const s = await tx(store, 'readwrite');
  return new Promise((resolve, reject) => {
    const req = s.put(value);
    req.onsuccess = () => resolve(value);
    req.onerror = () => reject(req.error);
  });
}

export async function putMany(store, values) {
  const db = await openDb();
  return new Promise((resolve, reject) => {
    const t = db.transaction(store, 'readwrite');
    const s = t.objectStore(store);
    for (const v of values) s.put(v);
    t.oncomplete = () => resolve();
    t.onerror = () => reject(t.error);
  });
}

export async function del(store, id) {
  const s = await tx(store, 'readwrite');
  return new Promise((resolve, reject) => {
    const req = s.delete(id);
    req.onsuccess = () => resolve();
    req.onerror = () => reject(req.error);
  });
}

export async function clearStore(store) {
  const s = await tx(store, 'readwrite');
  return new Promise((resolve, reject) => {
    const req = s.clear();
    req.onsuccess = () => resolve();
    req.onerror = () => reject(req.error);
  });
}

export function uid(prefix = 'id') {
  return `${prefix}_${Date.now().toString(36)}_${Math.random().toString(36).slice(2, 8)}`;
}

export async function getMeta() {
  return (await get('meta', 'app')) || {
    id: 'app',
    disclaimerAccepted: false,
    lastReviewed: '',
    reviewedBy: '',
    appVersion: 1
  };
}

export async function saveMeta(patch) {
  const current = await getMeta();
  const next = { ...current, ...patch, id: 'app' };
  await put('meta', next);
  return next;
}

export async function getCover() {
  return (await get('cover', 'main')) || {
    id: 'main',
    householdName: '',
    address: '',
    adults: '',
    children: '',
    pets: '',
    elevation: '',
    powerUtility: '',
    generatorModel: '',
    interlock: false,
    transferSwitch: false,
    waterCity: false,
    waterWell: false,
    waterCistern: false,
    waterTreatment: '',
    fuelPropane: false,
    propaneGal: '',
    fuelNatGas: false,
    fuelWood: false,
    fuelOther: false,
    fuelOtherNote: ''
  };
}

export async function saveCover(patch) {
  const current = await getCover();
  const next = { ...current, ...patch, id: 'main' };
  await put('cover', next);
  return next;
}

export async function getForm(id) {
  return (await get('forms', id)) || { id, values: {} };
}

export async function saveForm(id, values) {
  const next = { id, values };
  await put('forms', next);
  return next;
}

export async function getChecklist(id) {
  return (await get('checklists', id)) || { id, items: {} };
}

export async function setChecklistItem(id, itemId, checked) {
  const current = await getChecklist(id);
  current.items[itemId] = !!checked;
  await put('checklists', current);
  return current;
}

export async function getNotes(sectionId) {
  return (await get('notes', sectionId)) || { id: sectionId, text: '' };
}

export async function saveNotes(sectionId, text) {
  const next = { id: sectionId, text };
  await put('notes', next);
  return next;
}

export async function exportAll() {
  const dump = {
    exportedAt: new Date().toISOString(),
    app: 'Household Emergency Binder',
    version: 1,
    stores: {}
  };
  for (const name of STORES) {
    dump.stores[name] = await getAll(name);
  }
  return dump;
}

export async function importAll(dump, { replace = true } = {}) {
  if (!dump || !dump.stores) throw new Error('Invalid backup file');
  for (const name of STORES) {
    const rows = dump.stores[name] || [];
    if (replace) await clearStore(name);
    if (rows.length) await putMany(name, rows);
  }
}

export { STORES, openDb };
