export const DISCLAIMER = `This binder is a general household planning guide. It is not professional, medical, legal, or electrical advice. A licensed electrician must install any generator inlet, interlock, transfer switch, or backfeed breaker. All electrical work and all propane or natural-gas work must follow local code, the manufacturer's instructions, and any required permits and inspections.

Always follow your generator's owner's manual and the manuals for your other equipment; where they differ from this binder, the manual and local code win. First-aid, allergy, and anaphylaxis content is general information only, not medical advice or training. In an allergic reaction or any emergency, call 911, use the person's prescribed epinephrine auto-injector per their doctor's action plan, and follow your physician's instructions.

Never connect a generator to house wiring without a code-compliant interlock or transfer switch installed by a licensed electrician. Never run a generator, grill, or fuel-burning heater indoors or in a garage. You use this guide at your own risk. Review every 6 months and after every use.`;

export const MEDICAL_DISCLAIMER = `General first-aid and hygiene guidance for planning only. Not medical advice. Call 911 in any emergency. Follow each person's written allergy action plan and medication labels. Poison Control (US): 1-800-222-1222.`;

export const ELECTRICAL_DISCLAIMER = `Not electrical advice. Licensed electrician required for inlet, interlock, transfer switch, or backfeed breaker. Follow the generator owner's manual and local code. Never backfeed. Never run a generator indoors or in a garage.`;

export const SECTIONS = [
  { id: 'home', title: 'Home / Quick Start', short: 'Home' },
  { id: 'inventory', title: '1. Wish List / Master Inventory', short: 'Inventory' },
  { id: 'contacts', title: '2. Emergency Contacts & Shutoffs', short: 'Contacts' },
  { id: 'guidelines', title: '3. General Guidelines', short: 'Guidelines' },
  { id: 'health', title: '4. Health & Hygiene', short: 'Health' },
  { id: 'food', title: '5. Food', short: 'Food' },
  { id: 'water', title: '6. Water', short: 'Water' },
  { id: 'generator', title: '7. Generator', short: 'Generator' },
  { id: 'well', title: '8. Private Well & Cistern', short: 'Well' },
  { id: 'extreme', title: '9. Extreme Manual Power', short: 'Extreme' },
  { id: 'garden', title: '10. Gardening', short: 'Garden' },
  { id: 'logs', title: '11. Logs & Quick Cards', short: 'Logs' }
];

export const CONTACT_SEED = [
  { id: 'c-911', name: 'EMERGENCY (fire / police / medical)', phone: '911', notes: '' },
  { id: 'c-poison', name: 'Poison Control (US national)', phone: '1-800-222-1222', notes: '24/7' },
  { id: 'c-electric', name: 'Electric utility — outage line / app', phone: '', notes: 'Account #' },
  { id: 'c-propane', name: 'Propane / fuel supplier', phone: '', notes: 'Tank # / size' },
  { id: 'c-gas', name: 'Gas utility — leak line', phone: '', notes: 'Account #' },
  { id: 'c-water', name: 'Water utility or well service', phone: '', notes: '' },
  { id: 'c-sheriff', name: 'Sheriff / police, non-emergency', phone: '', notes: '' },
  { id: 'c-alert', name: 'Local emergency info / alert signup', phone: '', notes: 'Registered?' },
  { id: 'c-ped', name: 'Pediatrician', phone: '', notes: '' },
  { id: 'c-allergist', name: 'Allergist / specialist', phone: '', notes: '' },
  { id: 'c-doctor', name: 'Family doctor', phone: '', notes: '' },
  { id: 'c-er', name: 'Nearest ER / urgent care', phone: '', notes: '' },
  { id: 'c-pharmacy', name: 'Pharmacy', phone: '', notes: '' },
  { id: 'c-elec', name: 'Electrician (installed interlock)', phone: '', notes: '' },
  { id: 'c-plumb', name: 'Plumber', phone: '', notes: '' },
  { id: 'c-ins', name: 'Insurance agent / policy #', phone: '', notes: '' },
  { id: 'c-out', name: 'Out-of-area contact (relay)', phone: '', notes: '' },
  { id: 'c-school', name: 'School / daycare', phone: '', notes: '' },
  { id: 'c-n1', name: 'Neighbor', phone: '', notes: '' },
  { id: 'c-n2', name: 'Neighbor', phone: '', notes: '' }
];

export const SHUTOFF_SEED = [
  { id: 's-main', item: 'Main electrical breaker / panel', location: '', how: '' },
  { id: 's-meter', item: 'Outdoor meter / disconnect', location: '', how: '' },
  { id: 's-inlet', item: 'Generator inlet box', location: '', how: '' },
  { id: 's-water', item: 'Main water shutoff (house)', location: '', how: '' },
  { id: 's-cistern', item: 'Cistern / storage tank access', location: '', how: '' },
  { id: 's-wellhead', item: 'Well head / well house', location: '', how: '' },
  { id: 's-pump-brk', item: 'Well / water pump breakers', location: '', how: 'Breaker #s' },
  { id: 's-softener', item: 'Water softener bypass valve', location: '', how: '' },
  { id: 's-uv', item: 'Water treatment / UV controller', location: '', how: '' },
  { id: 's-propane', item: 'Propane shutoff at tank / gas meter', location: '', how: 'Usually clockwise to close' },
  { id: 's-gastee', item: 'Gas shutoff at house / generator tee', location: '', how: 'Handle across pipe = OFF (typical)' },
  { id: 's-wh', item: 'Water heater breaker / gas valve', location: '', how: '' },
  { id: 's-firstaid', item: 'First aid kit / emergency medications', location: '', how: '' },
  { id: 's-ext', item: 'Fire extinguishers', location: '', how: '' },
  { id: 's-binder', item: 'This binder + water/food storage', location: '', how: '' }
];

export const KEYINFO_SEED = [
  { id: 'k-address', label: 'Address for 911', value: '' },
  { id: 'k-cross', label: 'Nearest cross street / landmarks', value: '' },
  { id: 'k-gps', label: 'GPS coordinates', value: '' },
  { id: 'k-propane', label: 'Propane tank size / % / date', value: '' },
  { id: 'k-cistern', label: 'Cistern capacity (gal) / full depth', value: '' },
  { id: 'k-well', label: 'Well depth / static level / pump setting', value: '' },
  { id: 'k-wifi', label: 'Wi-Fi / router reset notes', value: '' },
  { id: 'k-noaa', label: 'NOAA frequency / county SAME code', value: '' },
  { id: 'k-radio', label: 'Family radio channel / privacy code', value: '' }
];

export const EQUIPMENT_SEED = [
  { id: 'eq-gen', equipment: 'Generator', makeModel: '', serial: '', manual: '', notes: '' },
  { id: 'eq-interlock', equipment: 'Interlock / inlet', makeModel: '', serial: '', manual: '', notes: '' },
  { id: 'eq-well', equipment: 'Well / water pump', makeModel: '', serial: '', manual: '', notes: '' },
  { id: 'eq-uv', equipment: 'Water treatment / UV / softener', makeModel: '', serial: '', manual: '', notes: '' },
  { id: 'eq-furnace', equipment: 'Furnace / heater', makeModel: '', serial: '', manual: '', notes: '' },
  { id: 'eq-propane', equipment: 'Propane tank', makeModel: '', serial: '', manual: '', notes: '' }
];
