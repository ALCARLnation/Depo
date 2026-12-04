/** Interactive checklist definitions */

export const FIRST_HOUR = [
  { id: 'h1', label: 'Account for everyone. Treat injuries first (Section 4).' },
  { id: 'h2', label: 'Check for fire, propane smell, CO alarms, downed lines.' },
  { id: 'h3', label: 'If propane smell: no switches/flames. Get out, shut tank if safe, call 911 + supplier.' },
  { id: 'h4', label: 'Learn what is happening: NOAA radio, alerts, utility outage map/line.' },
  { id: 'h5', label: 'Only your house? Check main breaker and neighbors before reporting.' },
  { id: 'h6', label: 'Keep fridge/freezer CLOSED. Note power-out time.' },
  { id: 'h7', label: 'Unplug sensitive electronics. Leave one light ON as return indicator.' },
  { id: 'h8', label: 'Winter: close unused rooms, hang blankets, dress in layers; check pipes.' },
  { id: 'h9', label: 'Fill containers from taps while pressure remains.' },
  { id: 'h10', label: 'Decide: shelter in place or evacuate.' }
];

export const FIRST_24 = [
  { id: 'd1', label: 'Outage over 4 hrs (or expected): set up generator outdoors (Section 7).' },
  { id: 'd2', label: 'Run Block A: fridge/freezer, water pump/treatment, freeze protection.' },
  { id: 'd3', label: 'Softener to BYPASS if present.' },
  { id: 'd4', label: 'Start logs: generator, water, food inventory (Section 11).' },
  { id: 'd5', label: 'Eat perishables first (Section 5). Plan outdoor cooking if needed.' },
  { id: 'd6', label: 'Set up sanitation: handwashing + bucket toilet if water limited (Section 4).' },
  { id: 'd7', label: 'Check on neighbors, especially elderly / medical equipment.' },
  { id: 'd8', label: 'Charge phones, power banks, radio batteries during generator run.' },
  { id: 'd9', label: 'Set communication check-in times.' }
];

export const FIRST_WEEK = [
  { id: 'w1', label: 'Settle into daily routine. Generator runs 2–4 hrs/day with staggered loads.' },
  { id: 'w2', label: 'Read propane/gasoline daily; estimate days remaining (Section 7).' },
  { id: 'w3', label: 'Private well/cistern: refill storage every 1–3 days (Section 8).' },
  { id: 'w4', label: 'Count food; decide whether to begin stretching (Section 5).' },
  { id: 'w5', label: 'Inspect generator daily: oil, hose, connections, snow clearance.' },
  { id: 'w6', label: 'Watch for illness: diarrhea, fever, CO symptoms, cold injuries.' },
  { id: 'w7', label: 'Evening family meeting: status, problems, tomorrow plan.' }
];

export const GO_BAG = [
  { id: 'g1', label: '3 days water and food (allergy-safe bins labeled)' },
  { id: 'g2', label: 'Epinephrine (if prescribed), medications, allergy action plans' },
  { id: 'g3', label: 'Documents pouch, cash, phone chargers' },
  { id: 'g4', label: 'Clothes, layers, rain gear, sturdy shoes' },
  { id: 'g5', label: 'Infant/toddler: diapers, wipes, milk powder, safe snacks, comfort item' },
  { id: 'g6', label: 'Headlamp, radio, first aid kit, N95 masks' },
  { id: 'g7', label: 'Pets: food, leash, carrier' },
  { id: 'g8', label: 'Map with 2 routes out' }
];

export const SANITATION = [
  { id: 's1', label: 'If water short: set up two-bucket toilet (urine + solids).' },
  { id: 's2', label: 'Place toilet in ventilated area with handwashing next to it.' },
  { id: 's3', label: 'Cover solids with kitty litter/sawdust/ash; bag at 1/3 full; double-bag.' },
  { id: 's4', label: 'Never dump waste near well head, cistern, or garden.' },
  { id: 's5', label: 'Handwashing station: jug with spigot, soap, catch bucket, towels.' },
  { id: 's6', label: 'Surface bleach mix: about 5 tbsp (1/3 cup) per gallon, fresh daily.' }
];

export const GEN_START = [
  { id: 'gs1', label: 'Check oil on level ground.' },
  { id: 'gs2', label: 'All generator breakers OFF. Nothing plugged in except house cord (not live).' },
  { id: 'gs3', label: 'Select fuel: LPG valve OPEN or gasoline valve ON.' },
  { id: 'gs4', label: 'Choke per manual → electric or recoil start.' },
  { id: 'gs5', label: 'Warm up 2–3 minutes unloaded; open choke gradually.' },
  { id: 'gs6', label: 'Follow Interlock Procedure to power the house.' }
];

export const GEN_INTERLOCK_TO_GEN = [
  { id: 'gi1', label: 'Turn OFF large-load breakers: water heater, range, well pump, dryer, A/C.' },
  { id: 'gi2', label: 'Turn MAIN breaker OFF.' },
  { id: 'gi3', label: 'Slide interlock so main is blocked and generator breaker can move.' },
  { id: 'gi4', label: 'Plug cord into inlet, then generator outlet (still unloaded).' },
  { id: 'gi5', label: 'Start generator and warm up if not already running.' },
  { id: 'gi6', label: 'Turn ON generator outlet breaker.' },
  { id: 'gi7', label: 'Turn ON panel generator (backfeed) breaker.' },
  { id: 'gi8', label: 'Turn ON Block A one at a time (~30 sec apart): fridge → water → freeze protection → essentials.' },
  { id: 'gi9', label: 'Add ONE Block B load at a time. Listen for bogging.' }
];

export const GEN_INTERLOCK_TO_GRID = [
  { id: 'gg1', label: 'Confirm grid is back (utility map/line, neighbors, line-side indicator).' },
  { id: 'gg2', label: 'Turn OFF Block B, then Block A breakers.' },
  { id: 'gg3', label: 'Turn OFF panel generator backfeed breaker.' },
  { id: 'gg4', label: 'Turn OFF generator outlet breaker; run 2–3 min unloaded; stop engine.' },
  { id: 'gg5', label: 'Slide interlock back; turn MAIN ON.' },
  { id: 'gg6', label: 'Turn branch circuits ON one at a time (motors last).' },
  { id: 'gg7', label: 'After cooling: unplug cord (generator end first), close propane, store, log hours.' }
];

export const WELL_ON_GEN = [
  { id: 'wg1', label: 'Generator running, Block A on, no other Block B load.' },
  { id: 'wg2', label: 'If start surge is a concern, shed other Block A briefly.' },
  { id: 'wg3', label: 'Turn ON well pump breaker. Listen for bog then recover.' },
  { id: 'wg4', label: 'If stalls/trips: shed all, start well alone, then restore Block A.' },
  { id: 'wg5', label: 'With cistern: note start level, time, end level; watch for overflow.' },
  { id: 'wg6', label: 'Without storage: fill containers and water heater while pumping.' },
  { id: 'wg7', label: 'Refill every 1–3 days. Do not let cistern pump run dry.' },
  { id: 'wg8', label: 'Turn well pump breaker OFF when finished and before next Block B load.' }
];

export const WELL_SIPHON = [
  { id: 'ws1', label: 'Wash hands. Sanitize siphon hose (≈1 tbsp bleach/gal), rinse with treated water.' },
  { id: 'ws2', label: 'Open cistern hatch. Keep debris/animals/hands out. Never enter cistern.' },
  { id: 'ws3', label: 'Weight intake with clean screen; hang 6–12 in. above bottom.' },
  { id: 'ws4', label: 'Prime with primer bulb or filled hose (never by mouth).' },
  { id: 'ws5', label: 'Outlet into clean container lower than cistern water surface.' },
  { id: 'ws6', label: 'Stop by lifting outlet above water level or closing valve.' },
  { id: 'ws7', label: 'Close and secure hatch.' },
  { id: 'ws8', label: 'Treat all siphoned water: filter, then boil 3 min or bleach. Log it.' }
];

export const ESCALATION = [
  {
    id: 'l1',
    level: 1,
    title: 'LEVEL 1 — Short outage (under 24 hrs)',
    trigger: 'Power out, cause known, restore expected same/next day.',
    actions: 'Fridge closed; flashlights; generator only if over 4 hrs or below freezing. Normal food. Tap water OK unless boil-water notice or treatment lost power.'
  },
  {
    id: 'l2',
    level: 2,
    title: 'LEVEL 2 — Multi-day (1–6 days)',
    trigger: 'Outage over 24 hrs, OR no restore estimate, OR major storm.',
    actions: 'Generator 2–4 hrs/day; logs started; softener bypassed; perishables first; daily propane reads; check neighbors. Boil/bleach drinking water if treatment lost power or boil-water notice.'
  },
  {
    id: 'l3',
    level: 3,
    title: 'LEVEL 3 — A week or more',
    trigger: 'Outage 7+ days, OR region affected, OR fuel/food resupply uncertain.',
    actions: 'Full inventory; calculate food/fuel days; consider Ration Level 80%; cut generator to 2 hrs/day; treat all drinking water; bucket toilet if short; plan garden if in season.'
  },
  {
    id: 'l4',
    level: 4,
    title: 'LEVEL 4 — Extreme / long-term',
    trigger: 'No resupply outlook over 30 days, OR fuel under 2 weeks, OR civil disorder.',
    actions: 'Ration Level 65% for adults (kids full); manual water (Sections 6 & 8); battery/solar/manual power (Section 9); garden & seed saving (Section 10); heightened security; fewer heated rooms.'
  }
];

export const DAILY_ROUTINE = [
  { time: '7:00 AM', task: 'Wake, weather/news on radio, propane gauge, frozen pipes', who: 'Lead' },
  { time: '7:30 AM', task: 'Breakfast (allergy-safe prep first)', who: '' },
  { time: '8:00 AM', task: 'Generator run #1 (Block A + refill or water heater). Charge everything.', who: 'Logistics' },
  { time: '9:30 AM', task: 'Water treatment for drinking; fill day containers; log', who: '' },
  { time: '10:00 AM', task: 'Chores: wood, sanitation, laundry by hand, garden', who: '' },
  { time: '12:00 PM', task: 'Lunch. Radio check-in.', who: '' },
  { time: '1:00 PM', task: 'Rest, kids’ play/school, toddler nap', who: '' },
  { time: '5:00 PM', task: 'Generator run #2 (Block A + cooking). Dinner.', who: 'Logistics' },
  { time: '7:00 PM', task: 'Family meeting: status, logs, tomorrow', who: 'All' },
  { time: '8:00 PM', task: 'Lights down. Fire safety. CO alarms. Lock up.', who: 'Lead' }
];
