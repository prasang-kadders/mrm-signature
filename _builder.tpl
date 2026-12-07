<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>$CO — Email Signature Generator</title>
<style>
  :root{ --ink:$INK; --lime:$LIME; --line:#1d4452; }
  *{ box-sizing:border-box; }
  body{ margin:0; min-height:100vh; padding:clamp(16px,4vw,40px); background:var(--ink); color:#e8f0f2;
        font:15px/1.55 'Satoshi','Segoe UI',system-ui,-apple-system,sans-serif; }
  header{ max-width:1180px; margin:0 auto 22px; }
  h1{ margin:0; font-size:clamp(17px,2.4vw,21px); font-weight:700; letter-spacing:-.2px; }
  header p{ margin:4px 0 0; color:#8aa6ae; font-size:13px; }
  .app{ max-width:1180px; margin:0 auto; display:grid; gap:24px;
        grid-template-columns:minmax(0,340px) minmax(0,1fr); align-items:start; }
  .panel{ background:#0a394a; border:1px solid var(--line); border-radius:16px; padding:22px; }
  label{ display:block; margin:16px 0 6px; font-size:11px; font-weight:700; letter-spacing:.9px;
         text-transform:uppercase; color:#8aa6ae; }
  label:first-child{ margin-top:0; }
  input{ width:100%; padding:11px 13px; border-radius:10px; border:1px solid var(--line);
         background:#042B39; color:#e8f0f2; font:inherit; font-size:14px; }
  input::placeholder{ color:#56808f; opacity:1; }
  input:focus{ outline:none; border-color:var(--lime); box-shadow:0 0 0 3px rgb(172 233 72 / .18); }
  .acts{ display:grid; gap:10px; margin-top:20px; }
  button{ padding:12px 14px; border:0; border-radius:10px; cursor:pointer; background:#15536a;
          color:#e8f0f2; font:700 13px/1.3 inherit; transition:filter .15s; }
  button:hover{ filter:brightness(1.18); }
  button.go{ background:var(--lime); color:#042B39; }
  button small{ display:block; margin-top:3px; font-weight:500; font-size:11px; opacity:.72; }
  .note{ margin:16px 0 0; font-size:12px; line-height:1.7; color:#8aa6ae; }
  .note b{ color:#cfe0e5; }
  .stage{ background:#e9edef; border-radius:16px; padding:clamp(14px,3vw,30px); display:grid; place-items:center; }
  .stage svg{ display:block; width:100%; height:auto; filter:drop-shadow(0 10px 26px rgb(4 43 57 / .28)); }
  .toast{ position:fixed; inset:auto 0 24px; margin:auto; width:max-content; max-width:90vw; background:var(--lime);
          color:#042B39; font:700 13px/1 inherit; padding:12px 20px; border-radius:30px; opacity:0;
          transform:translateY(14px); transition:.25s; pointer-events:none; }
  .toast.on{ opacity:1; transform:none; }
  @media(max-width:860px){ .app{ grid-template-columns:minmax(0,1fr); } }
</style>
</head>
<body>
<header>
  <h1>$CO — Email Signature</h1>
  <p>Fill in the details, then download the signature.</p>
</header>

<main class="app">
  <section class="panel">
    <label for="name">Employee name</label><input id="name" placeholder="Employee Name" autocomplete="off">
    <label for="title">Job title</label><input id="title" placeholder="Job Title" autocomplete="off">
    <label for="email">Email</label><input id="email" type="email" placeholder="name@mrmcare.com" autocomplete="off">
    <label for="phone">Phone</label><input id="phone" placeholder="$PHONE" autocomplete="off">

    <div class="acts">
      <button class="go" id="png">Download PNG<small>Retina, 1660 × 514</small></button>
      <button id="dlhtml">Download .html<small>Clickable phone, email and website</small></button>
    </div>

    <p class="note">The <b>PNG</b> looks identical in every mail app, but its text is not clickable.
      The <b>.html</b> file keeps the phone, email and website links live — open it, select all, and
      paste into your signature box.</p>
  </section>

  <section class="stage"><div id="preview"></div></section>
</main>

<div class="toast" id="toast"></div>
<script type="text/template" id="tpl">/*TPL*/</script>
<script>
const W = $W, H = $H, SCALE = 2, INK = '$INK', LIME = '$LIME', MUTED = '$MUTED', FONT = "$FONT";
const ICONS = /*ICONS*/, ART = '/*ART*/', BADGE = '/*BADGE*/';
const SITE_URL = 'https://$SITE';
const $ = id => document.getElementById(id);
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;' }[c]));
const slug = s => s.replace(/[^a-z0-9]+/gi, '-').replace(/^-|-$/g, '') || 'signature';

const data = () => ({
  name:  $('name').value.trim()  || 'Employee Name',
  title: $('title').value.trim() || 'Job Title',
  email: $('email').value.trim() || 'name@mrmcare.com',
  phone: $('phone').value.trim() || '$PHONE',
});

/* One SVG drives the preview and the exported image. */
const svgFor = d => {
  const href = { phone: 'tel:' + d.phone.replace(/[^\d+]/g, ''), mail: 'mailto:' + d.email, web: SITE_URL, pin: '' };
  const rows = [['phone', d.phone], ['mail', d.email], ['web', '$SITE'], ['pin', '$ADDR']]
    .map(([k, v], i) => {
      const y = 138.5 + i * 28;
      const label = `<text class="fit" data-max="335" x="59" y="${y}" font-size="12" font-weight="500" fill="${INK}">${esc(v)}</text>`;
      return `<g transform="translate(33,${y - 14.5}) scale(.6667)" /*STROKE*/>${ICONS[k]}</g>`
           + (href[k] ? `<a href="${esc(href[k])}" target="_blank">${label}</a>` : label);
    }).join('');

  return `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="${W}" height="${H}"
    viewBox="0 0 ${W} ${H}" font-family="${FONT}" role="img" aria-label="${esc(d.name)} — $CO">
    <defs>
      <clipPath id="card"><rect width="${W}" height="${H}" rx="8"/></clipPath>
      <linearGradient id="side" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="${LIME}"/><stop offset="1" stop-color="${INK}"/></linearGradient>
    </defs>
    <g clip-path="url(#card)">
      ${ART}
      <rect x="$WIDE" width="10" height="${H}" fill="${INK}"/>
      <rect x="${$WIDE + 10}" width="254" height="${H}" fill="url(#side)"/>
      <image x="617" y="107" width="172" height="47.5" href="${BADGE}" xlink:href="${BADGE}"/>
      <text class="fit" data-max="360" x="33" y="50" font-size="20" font-weight="700" fill="${INK}">${esc(d.name)}</text>
      <text class="fit" data-max="360" x="33" y="74" font-size="12" font-weight="500" fill="${MUTED}">${esc(d.title)} | $CO</text>
      <rect x="33" y="102" width="44" height="3" fill="${LIME}"/>${rows}
    </g></svg>`;
};

const mailFor = d => $('tpl').textContent.trim()
  .replace(/{{NAME}}/g, esc(d.name)).replace(/{{TITLE}}/g, esc(d.title)).replace(/{{EMAIL}}/g, esc(d.email))
  .replace(/{{TEL}}/g, d.phone.replace(/[^\d+]/g, '')).replace(/{{PHONE}}/g, esc(d.phone));

/* Shrink a line that would run past its column rather than letting it overflow. */
const autoFit = svg => svg.querySelectorAll('.fit').forEach(t => {
  const max = +t.dataset.max; let size = +t.getAttribute('font-size');
  while (t.getComputedTextLength() > max && size > 7) t.setAttribute('font-size', size -= .5);
});

let svgText = '';
const render = () => {
  const d = data();
  $('preview').innerHTML = svgFor(d);
  autoFit($('preview').firstElementChild);
  svgText = new XMLSerializer().serializeToString($('preview').firstElementChild);
  return d;
};

const toast = m => { const t = $('toast'); t.textContent = m; t.classList.add('on');
  clearTimeout(t.t); t.t = setTimeout(() => t.classList.remove('on'), 2600); };

/* data-URI SVG -> canvas -> PNG. No library, no tainted canvas, works offline. */
const png = () => new Promise((ok, no) => {
  const img = new Image();
  img.onload = () => {
    const c = Object.assign(document.createElement('canvas'), { width: W * SCALE, height: H * SCALE });
    c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
    c.toBlob(b => b ? ok(b) : no(), 'image/png');
  };
  img.onerror = no;
  img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svgText);
});

const save = (blob, file) => {
  const a = Object.assign(document.createElement('a'), { href: URL.createObjectURL(blob), download: file });
  document.body.append(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(a.href), 5000);
};

$('png').onclick = async () => {
  const d = render();
  save(await png(), `MRM-Signature-${slug(d.name)}.png`);
  toast('PNG saved');
};

$('dlhtml').onclick = () => {
  const d = render();
  const doc = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>${esc(d.name)} — $CO</title></head>
`
    + `<body style="margin:0;padding:32px;background:#fff;">
<!-- SIGNATURE START -->
${mailFor(d)}
<!-- SIGNATURE END -->
</body></html>
`;
  save(new Blob([doc], { type: 'text/html;charset=utf-8' }), `MRM-Signature-${slug(d.name)}.html`);
  toast('HTML saved');
};

document.querySelectorAll('input').forEach(i => i.oninput = render);
render();
</script>
</body>
</html>
