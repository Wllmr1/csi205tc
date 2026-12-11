// Small enhancements shared by every page.
document.querySelectorAll('#year').forEach(el => { el.textContent = new Date().getFullYear(); });

// Show which HTTP version delivered this page (h2 / h3 / http/1.1)
const nav = performance.getEntriesByType('navigation')[0];
const badge = document.getElementById('proto-badge');
if (badge && nav && nav.nextHopProtocol) badge.textContent = `delivered over ${nav.nextHopProtocol}`;
