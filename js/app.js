import { openDb, getMeta, saveMeta } from './db.js';
import { SECTIONS, DISCLAIMER } from './content/copy.js';
import { esc, toast } from './ui.js';
import { renderHome } from './sections/home.js';
import { renderInventory, searchInventory, ensureInventorySeeded } from './sections/inventory.js';
import { renderContacts, searchContacts } from './sections/contacts.js';
import { renderGuidelines } from './sections/guidelines.js';
import { renderHealth } from './sections/health.js';
import { renderFood } from './sections/food.js';
import { renderWater } from './sections/water.js';
import { renderGenerator } from './sections/generator.js';
import { renderWell } from './sections/well.js';
import { renderExtreme } from './sections/extreme.js';
import { renderGarden } from './sections/garden.js';
import { renderLogs, searchLogs } from './sections/logs.js';

const main = document.getElementById('main');
const drawer = document.getElementById('drawer');
const backdrop = document.getElementById('drawer-backdrop');
const searchPanel = document.getElementById('search-panel');
const searchInput = document.getElementById('search-input');
const searchResults = document.getElementById('search-results');

let current = 'home';
let navOpts = {};

const api = {
  navigate,
};

async function navigate(sectionId, opts = {}) {
  current = sectionId || 'home';
  navOpts = opts || {};
  closeDrawer();
  closeSearch();
  location.hash = current === 'home' ? '' : `#${current}`;
  document.querySelectorAll('.bottom-nav button').forEach((b) => {
    b.classList.toggle('active', b.dataset.nav === current ||
      (current === 'guidelines' && b.dataset.nav === 'guidelines'));
  });
  document.querySelectorAll('#drawer-nav .nav-link').forEach((b) => {
    b.classList.toggle('active', b.dataset.nav === current);
  });
  main.innerHTML = '<p class="section-lead">Loading…</p>';
  try {
    if (current === 'home') await renderHome(main, api);
    else if (current === 'inventory') await renderInventory(main);
    else if (current === 'contacts') await renderContacts(main);
    else if (current === 'guidelines') await renderGuidelines(main);
    else if (current === 'health') await renderHealth(main);
    else if (current === 'food') await renderFood(main, api);
    else if (current === 'water') await renderWater(main, api);
    else if (current === 'generator') await renderGenerator(main, api);
    else if (current === 'well') await renderWell(main, api);
    else if (current === 'extreme') await renderExtreme(main);
    else if (current === 'garden') await renderGarden(main);
    else if (current === 'logs') await renderLogs(main, navOpts);
    else await renderHome(main, api);
    main.focus({ preventScroll: true });
    window.scrollTo(0, 0);
    if (current === 'home' && location.hash === '#emergency-start') {
      document.getElementById('emergency-start')?.scrollIntoView({ behavior: 'smooth' });
    }
  } catch (err) {
    console.error(err);
    main.innerHTML = `<div class="disclaimer"><strong>Error loading section.</strong> ${esc(err.message || err)}</div>`;
  }
}

function openDrawer() {
  backdrop.hidden = false;
  requestAnimationFrame(() => {
    backdrop.classList.add('open');
    drawer.classList.add('open');
  });
}
function closeDrawer() {
  backdrop.classList.remove('open');
  drawer.classList.remove('open');
  setTimeout(() => { backdrop.hidden = true; }, 200);
}

function openSearch() {
  searchPanel.classList.remove('hidden');
  searchInput.focus();
}
function closeSearch() {
  searchPanel.classList.add('hidden');
  searchInput.value = '';
  searchResults.innerHTML = '';
}

async function runSearch(q) {
  if (!q || q.length < 2) {
    searchResults.innerHTML = '';
    return;
  }
  const [inv, contacts, logs] = await Promise.all([
    searchInventory(q),
    searchContacts(q),
    searchLogs(q)
  ]);
  const sectionHits = SECTIONS.filter((s) =>
    s.title.toLowerCase().includes(q.toLowerCase()) ||
    s.short.toLowerCase().includes(q.toLowerCase())
  ).map((s) => ({ section: s.id, title: s.title, meta: 'Section' }));

  const staticHits = [
    { section: 'home', title: 'IN AN EMERGENCY, START HERE', meta: 'Quick Start', match: 'emergency start quick 911' },
    { section: 'logs', title: 'Bleach dosing quick card', meta: 'Quick cards', match: 'bleach dosing drops' },
    { section: 'well', title: 'Well pump on generator', meta: 'Section 8', match: 'cistern siphon hand pump' },
    { section: 'generator', title: 'Interlock procedure', meta: 'Section 7', match: 'interlock grid generator' }
  ].filter((h) => h.title.toLowerCase().includes(q.toLowerCase()) || h.match.includes(q.toLowerCase()));

  const all = [...sectionHits, ...staticHits, ...inv, ...contacts, ...logs].slice(0, 40);
  searchResults.innerHTML = all.length
    ? all.map((h) => `
        <li><button type="button" data-go="${esc(h.section)}">
          <div>${esc(h.title)}</div>
          <div class="meta">${esc(h.meta || '')}</div>
        </button></li>`).join('')
    : '<li class="empty">No matches</li>';

  searchResults.querySelectorAll('[data-go]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const opts = {};
      if (btn.textContent.includes('Bleach') || btn.textContent.includes('quick card')) opts.tab = 'cards';
      navigate(btn.dataset.go, opts);
    });
  });
}

function buildDrawer() {
  const nav = document.getElementById('drawer-nav');
  nav.innerHTML = SECTIONS.map((s) =>
    `<button type="button" class="nav-link" data-nav="${esc(s.id)}">${esc(s.title)}</button>`
  ).join('');
  nav.querySelectorAll('[data-nav]').forEach((btn) => {
    btn.addEventListener('click', () => navigate(btn.dataset.nav));
  });
}

async function maybeShowDisclaimer() {
  const meta = await getMeta();
  const modal = document.getElementById('disclaimer-modal');
  document.getElementById('disc-body').textContent = DISCLAIMER;
  document.getElementById('disc-reviewed').value = meta.lastReviewed || '';
  document.getElementById('disc-by').value = meta.reviewedBy || '';

  const show = () => modal.classList.remove('hidden');
  const hide = () => modal.classList.add('hidden');

  if (!meta.disclaimerAccepted) show();

  document.getElementById('accept-disclaimer').onclick = async () => {
    await saveMeta({
      disclaimerAccepted: true,
      lastReviewed: document.getElementById('disc-reviewed').value,
      reviewedBy: document.getElementById('disc-by').value
    });
    hide();
    toast('Disclaimer accepted');
  };

  document.addEventListener('heb:show-disclaimer', show);
}

function registerSW() {
  if (!('serviceWorker' in navigator)) return;
  const register = () => {
    navigator.serviceWorker.register('./sw.js').catch((err) => {
      console.warn('SW registration failed', err);
    });
  };
  // boot() often runs after the load event, so register immediately when already complete
  if (document.readyState === 'complete') register();
  else window.addEventListener('load', register);
}

function wireChrome() {
  document.getElementById('menu-btn').addEventListener('click', openDrawer);
  backdrop.addEventListener('click', closeDrawer);
  document.getElementById('search-btn').addEventListener('click', () => {
    if (searchPanel.classList.contains('hidden')) openSearch();
    else closeSearch();
  });
  searchInput.addEventListener('input', () => runSearch(searchInput.value.trim()));
  document.querySelectorAll('.bottom-nav [data-nav]').forEach((btn) => {
    btn.addEventListener('click', () => {
      if (btn.dataset.nav === 'guidelines') navigate('guidelines');
      else navigate(btn.dataset.nav);
    });
  });
  window.addEventListener('hashchange', () => {
    const id = location.hash.replace(/^#/, '') || 'home';
    if (id === 'emergency-start') navigate('home');
    else if (id !== current) navigate(id);
  });
}

async function boot() {
  await openDb();
  buildDrawer();
  wireChrome();
  await maybeShowDisclaimer();
  ensureInventorySeeded().catch(() => {});
  registerSW();
  const initial = location.hash.replace(/^#/, '') || 'home';
  if (initial === 'emergency-start') await navigate('home');
  else await navigate(initial);
}

boot();
