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
      <button class="go" id="dlhtml">Download .html<small>Full background, clickable phone / email / website</small></button>
      <button id="png">Download PNG<small>Retina, 1660 × 514</small></button>
    </div>

    <p class="note">Open the <b>.html</b> file, select all, copy, and paste it into your signature box.
      It looks exactly like the preview — background included — and the phone, email and website stay clickable.
      The <b>PNG</b> is the same picture as a plain image file.</p>
  </section>

  <section class="stage"><div id="preview"></div></section>
</main>

<div class="toast" id="toast"></div>
<script type="text/template" id="tpl">/*TPL*/</script>
<script>
const W = $W, H = $H, TEXT = $TEXT, SCALE = 2, BANDS = $BANDS, PAPER = '$PAPER', FONT = "$FONT";
const MASTER = /*MASTER*/;
const ASSETS = /*ASSETS*/, ASSET_DIR = '$ASSETDIR';
/* Served over http(s) the fixed tiles are linked from the deployed site; opened
   from disk there is nothing to link to, so they are embedded instead. */
const asset = n => location.protocol.startsWith('http') ? new URL(ASSET_DIR + n, location.href).href : ASSETS[n];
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

const fill = (s, d) => s
  .replace(/{{NAME}}/g, esc(d.name)).replace(/{{TITLE}}/g, esc(d.title)).replace(/{{EMAIL}}/g, esc(d.email))
  .replace(/{{TEL}}/g, d.phone.replace(/[^\d+]/g, '')).replace(/{{PHONE}}/g, esc(d.phone));

/* build.py's `master` is the only description of the card; this wraps it. */
const svgFor = d => `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
  width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="${FONT}" role="img"
  aria-label="${esc(d.name)} — $CO">${fill(MASTER, d)}</svg>`;

/* One link per image band of the text column, in BANDS order. */
const links = d => [SITE_URL, 'tel:' + d.phone.replace(/[^\d+]/g, ''), 'mailto:' + d.email, SITE_URL, SITE_URL];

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

/* data-URI SVG -> canvas. No library, no tainted canvas, works offline. */
const canvas = () => new Promise((ok, no) => {
  const img = new Image();
  img.onload = () => {
    const c = Object.assign(document.createElement('canvas'), { width: W * SCALE, height: H * SCALE });
    c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
    ok(c);
  };
  img.onerror = no;
  img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svgText);
});

/* Painted on paper first: the card's rounded corners leave the cut transparent,
   and clients that re-encode a pasted PNG as JPEG turn transparency into a box. */
const cut = (c, y0, y1) => {
  const s = Object.assign(document.createElement('canvas'), { width: TEXT * SCALE, height: (y1 - y0) * SCALE });
  const g = s.getContext('2d');
  g.fillStyle = PAPER; g.fillRect(0, 0, s.width, s.height);
  g.drawImage(c, 0, y0 * SCALE, s.width, s.height, 0, 0, s.width, s.height);
  return s.toDataURL('image/png');
};

/* The pasted signature's text column is image bands cut from the card above:
   every mail client strips a background that sits behind live text, so the only
   way to keep the watermark there is to bake the text into the picture. Each
   band is still its own link, so phone, email and website stay clickable. */
const mailFor = async d => {
  const c = await canvas(), L = links(d);
  return fill($('tpl').textContent.trim(), d)
    .replace(/{{A}}([a-z]+\.png)/g, (_, n) => asset(n))
    .replace(/{{S(\d)}}/g, (_, i) => cut(c, BANDS[+i], BANDS[+i + 1]))
    .replace(/{{L(\d)}}/g, (_, i) => esc(L[+i]));
};

const save = (blob, file) => {
  const a = Object.assign(document.createElement('a'), { href: URL.createObjectURL(blob), download: file });
  document.body.append(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(a.href), 5000);
};

$('png').onclick = async () => {
  const d = render(), c = await canvas();
  c.toBlob(b => { save(b, `MRM-Signature-${slug(d.name)}.png`); toast('PNG saved'); }, 'image/png');
};

$('dlhtml').onclick = async () => {
  const d = render();
  const doc = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>${esc(d.name)} — $CO</title></head>
<body style="margin:0;padding:32px;background:#fff;">
<!-- SIGNATURE START -->
${await mailFor(d)}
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
