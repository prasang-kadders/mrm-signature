# MRM Healthcare — email signature

## Use it
Open **`index.html`** (double-click, or host it — it is one self-contained file).
Fill in name / title / email / phone, then pick one:

| Button | What it does | When |
|---|---|---|
| **Download .html** | `MRM-Signature-<name>.html`, ~5 KB | Default. Real text, clickable links, images over HTTPS. |
| **Download PNG** | `MRM-Signature-<name>.png`, 1660 × 514 (retina) | When you want the card as a plain image file. |

To use the `.html` file as a signature: open it in a browser, select all, copy, and paste into your
mail app's signature box — the layout and the links both come across intact.

`signature.html` is the same signature as a static template with `[Employee Name]` placeholders,
for anyone who wants to hand-edit the markup.

## Host it
The signature links its six images over HTTPS from the deployed site; `build.py`'s `ASSET_BASE` is
the one line that says where. Change it if the site moves, then re-run `python build.py`.

Images are **not** embedded as Base64. Gmail does not render a `data:` URI in received mail, and
some antispam filters treat one as suspicious — so a Base64 signature arrives with holes in it.

### Deploy to Vercel
It is a static site: no framework, no `package.json`, nothing to build. `.vercelignore` keeps
`build.py`, `_builder.tpl`, `README.md` and the two source art files out of the deployment.
`images/gen/` **is** deployed — that is where the signature's images are served from, so the
folder must stay public.

```
npm i -g vercel
vercel        # first run: links the project and gives a preview URL
vercel --prod # publish to the production domain
```

Or connect a Git repo (Settings → Build & Development → Framework Preset: **Other**, leave the
build command empty, output directory `.`); every push then redeploys.

After changing the design, run `python build.py` and deploy again — Vercel serves the committed
HTML, it does not run the generator.

## Testing it in Gmail and Outlook
Rendering is verified on every build (headless Chrome, pixel diff), but delivery is not something a
build can check — send yourself a real message and look for these:

| Check | Why it can fail |
|---|---|
| All six images appear | `ASSET_BASE` points at a URL the recipient cannot reach |
| Images blocked → every line still readable | the text would be inside an image |
| Phone, email, website are clickable | the client rewrote or stripped the `href` |
| No blue underline on the text links | the client overrode the colour; the `<span>` inside each `<a>` is what prevents it |
| No `[Message clipped]` in Gmail | the body passed ~102 KB; the signature itself is under 5 KB |
| Outlook desktop: columns line up, no gaps | Word's rendering engine; the fixed `width` attributes are what hold it |
| Dark mode: paper stays light | clients that invert; `bgcolor` plus a matching inline `background-color` resists it |

Both Gmail and Outlook rewrite pasted HTML. Paste into the signature editor, **save**, then send a
test — what the editor shows before saving is not what gets sent.

## How responsive is it?

| Part | Behaviour |
|---|---|
| The builder page (`index.html`) | Fully responsive. Stacks to one column under 860px; tested 360px → 1400px. |
| The exported **PNG** | Fully responsive wherever it is placed at `max-width:100%`. |
| The exported **.html** | Fixed at 830px wide. Mobile clients scale the whole message to fit. |

A pasted signature cannot truly reflow: mail clients strip `<style>` blocks, so media queries never
survive, and inline CSS alone cannot stack columns. Letting the table shrink is worse than not —
the live-text column squeezes while the fixed image tiles do not, and the card falls apart. So the
HTML version is deliberately rigid: it keeps its proportions at every width and lets the client
scale it. **If mobile matters, use the PNG.**

## Why the email version looks the way it does
Mail clients sanitise pasted HTML. These three were breaking it, and are now designed out:

| Stripped by mail clients | What we do instead |
|---|---|
| CSS gradients (`linear-gradient`) | The green panel is a flat PNG with the logo baked in |
| `background-image` | The decorative blob is a real `<img>` in its own column |
| `font:` shorthand | Only longhand `font-family` / `font-size` / `font-weight` / `line-height` |

### The watermark, and where it stops
**No mail client keeps a background behind live text.** The HTML4 `background` attribute, CSS
`background-image` (data-URI and hosted URL alike) and Outlook's VML `<v:fill type="tile">` were all
implemented and all stripped on paste. It is a limit of the format, not of this code.

The text could be shipped as images instead, and that version was built and measured — it matched
the design to a mean of 0.10/255. It was dropped on purpose: an image-only text column disappears
when a client blocks images, reads as nothing to a screen reader, and cannot be selected, searched
or resized. A faint decorative pattern is not worth any of that.

So the signature is live text, and the pattern lives inside the baked `art.png` strip, masked with a
gradient so it fades out before it reaches the text. A hard edge there reads as a rendering bug; a
fade reads as texture. The **PNG** export still carries the full design, watermark and all — it is a
picture, so nothing is stripped from it. The builder's preview shows the PNG.

Every `<img>` is also wrapped in a link to www.mrmcare.com. A bare image gets the mail client's own
click behaviour — Gmail opens a lightbox, Outlook an image viewer — so a recipient clicking the logo
was shown the raw image file. No HTML attribute or inline style turns that off; giving the image a
link is the only lever, and it replaces the preview with an ordinary link to the site.

Pasted PNGs also get re-encoded to JPEG by some clients, which turns transparency into white
boxes — so every tile in `images/gen/` is **opaque**, with its background baked in. Rounded corners
survive only in the image version; the HTML version is intentionally square so it renders the same
everywhere.

## Matching the approved design
The layout is not eyeballed — it was measured off the approved export and verified by pixel diff:

- card **830 × 257**, paper `#F9FBFA`, corner radius 8
- divider bar `x 566–576`, gradient panel `x 576–830` (lime → ink, top to bottom)
- blob at `x 399, y 0` at its natural 159 × 129
- logo lockup `172 × 47.5` at `x 617, y 107`
- text at `x 33`; name baseline 50, role baseline 74, rule at `y 102` (44 × 3), contact rows every 28px
- **watermark**: the brand mark itself, flattened to `#042B39`, drawn 43px on a 51px grid offset
  `-10px`, at `fill-opacity .02` **per shape** — the per-shape alpha matters, because overlapping
  shapes have to darken to ~4%; a group opacity flattens them first and comes out too light

Decorative areas diff to a mean of **0.17/255** against the export. The remaining difference is the
text, because Satoshi is not installed — see below.

## Change the design
```
python build.py          # rewrites index.html, signature.html and images/gen/*.png
```
- Colours, size and the fixed details (phone, site, address) are the constants at the top of `build.py`.
- Swap `images/Group.svg` (blob) or `images/MRM logo badge.png` (logo lockup) and rebuild.
- `images/gen/` is generated — never edit it by hand. Rebuilding needs Chrome or Edge installed
  (it rasterises the tiles); without one, `build.py` reuses the existing PNGs.
- `ASSET_BASE` in `build.py`: leave empty for self-contained output, or set it to a public folder URL
  (e.g. `https://mrmcare.com/sig/`) to serve `images/gen/*.png` from there in the email HTML.

## Notes
- Designed in **Satoshi**; falls back to Poppins / Segoe UI / Arial where it is not installed.
  To bake Satoshi into the image, drop the font file in and embed it in the SVG `<style>`.
- Long names and job titles shrink automatically instead of overflowing the card.
