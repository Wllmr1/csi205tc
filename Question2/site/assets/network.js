// Network Lab: visualise the Navigation Timing phases of this page load
// (DNS -> TCP -> TLS -> request -> response) and measure HTTP round-trip time.
(function () {
  const n = performance.getEntriesByType('navigation')[0];
  const wf = document.getElementById('waterfall');
  const facts = document.getElementById('facts');
  if (!n) { wf.textContent = 'Navigation Timing is not supported in this browser.'; return; }

  const tlsStart = n.secureConnectionStart > 0 ? n.secureConnectionStart : n.connectEnd;
  const phases = [
    ['DNS lookup', n.domainLookupStart, n.domainLookupEnd],
    ['TCP connect', n.connectStart, tlsStart],
    ['TLS handshake', tlsStart, n.connectEnd],
    ['Request → first byte', n.requestStart, n.responseStart],
    ['Response download', n.responseStart, n.responseEnd],
    ['DOM processing', n.responseEnd, n.domComplete],
  ];
  const total = Math.max(n.domComplete, n.responseEnd) || 1;
  phases.forEach(([name, s, e]) => {
    const d = Math.max(0, e - s);
    const row = document.createElement('div');
    row.className = 'wf-row';
    row.innerHTML = `<span class="wf-label">${name}</span>
      <span class="wf-track"><span class="wf-bar" style="left:${(s / total) * 100}%;width:${Math.max(0.5, (d / total) * 100)}%"></span></span>
      <span class="wf-val mono">${d.toFixed(1)} ms</span>`;
    wf.appendChild(row);
  });
  if (n.domainLookupEnd - n.domainLookupStart === 0 && n.connectEnd - n.connectStart === 0) {
    const note = document.createElement('p');
    note.className = 'note';
    note.textContent = 'DNS and TCP show 0 ms: the browser reused a cached DNS answer and an open connection. ' +
      'Open this page in a private window to see a cold start.';
    wf.appendChild(note);
  }
  const add = (k, v) => { facts.insertAdjacentHTML('beforeend', `<dt>${k}</dt><dd class="mono">${v}</dd>`); };
  add('Protocol', n.nextHopProtocol || 'unknown');
  add('Transferred', `${n.transferSize} bytes (${n.encodedBodySize} compressed body)`);
  add('Time to first byte', `${(n.responseStart - n.startTime).toFixed(1)} ms`);
  add('Page fully loaded', `${total.toFixed(1)} ms`);

  // Application-level RTT: 10 tiny HEAD requests that bypass the cache
  document.getElementById('rtt-btn').addEventListener('click', async () => {
    const out = document.getElementById('rtt-out');
    out.textContent = 'measuring...';
    const samples = [];
    for (let i = 0; i < 10; i++) {
      const t0 = performance.now();
      try { await fetch(`favicon.ico?nocache=${Date.now()}-${i}`, { method: 'HEAD', cache: 'no-store' }); }
      catch (e) { /* ignore */ }
      samples.push(performance.now() - t0);
    }
    samples.sort((a, b) => a - b);
    const avg = samples.reduce((a, b) => a + b, 0) / samples.length;
    out.textContent = `min ${samples[0].toFixed(1)} ms · median ${samples[5].toFixed(1)} ms · ` +
      `avg ${avg.toFixed(1)} ms · max ${samples[9].toFixed(1)} ms`;
  });
})();
