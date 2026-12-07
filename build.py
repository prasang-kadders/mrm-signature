# -*- coding: utf-8 -*-
"""MRM Healthcare signature generator.

  python build.py

Emits two self-contained files:
  index.html      editor + live preview + PNG / clipboard export  (host this one)
  signature.html  static email template with [placeholders]

The decorative parts of the email version are pre-rasterised to opaque PNGs in
images/gen/. Mail clients strip CSS gradients and background images, and some
re-encode pasted PNGs as JPEG (turning transparency into white boxes), so the
email markup uses flat <img> tiles and longhand font properties only.
"""
import base64, io, json, os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
IMG, GEN = os.path.join(HERE, "images"), os.path.join(HERE, "images", "gen")

# "" keeps the email HTML self-contained. Set to a public folder URL
# (e.g. "https://mrmcare.com/sig/") to serve images/gen/*.png from there instead.
ASSET_BASE = ""

# --- brand tokens (Figma reference) -----------------------------------------
INK, LIME, PAPER, MUTED = "#042B39", "#ACE948", "#F9FBFA", "#6B7280"
FONT = "'Satoshi','Poppins','Segoe UI',Arial,Helvetica,sans-serif"
W, H, RADIUS = 830, 257, 8                 # card, measured off the approved export
TEXT, ART, BAR, SIDE = 399, 167, 10, 254   # the four email columns
COMPANY, SITE = "MRM Healthcare", "www.mrmcare.com"
ADDR, PHONE = "2240 E 12th St Suite 101, Casper, WY, 82609", "+1(307) 410-3484"

b64 = lambda raw, mime: "data:%s;base64,%s" % (mime, base64.b64encode(raw).decode())
read = lambda p: open(p, "rb").read()
BADGE = b64(read(os.path.join(IMG, "MRM logo badge.png")), "image/png")
BLOB = re.sub(r">\s+<", "><", re.search(r"<svg[^>]*>(.*)</svg>",
       open(os.path.join(IMG, "Group.svg")).read(), re.S).group(1)).strip()
MARK = re.sub(r'fill="#[0-9A-Fa-f]{6}"', 'fill="%s" fill-opacity=".02"' % INK, BLOB)

# 16px outline icons drawn on a 24 grid (1.8 => 1.2px on screen, per Figma)
ICONS = {
 "phone": '<path d="M22 16.92v2.6a2 2 0 0 1-2.18 2 19.8 19.8 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.12 3.8 2 2 0 0 1 4.11 1.6h2.6a2 2 0 0 1 2 1.72c.12.9.35 1.78.67 2.62a2 2 0 0 1-.45 2.11L7.82 9.16a16 16 0 0 0 6 6l1.11-1.11a2 2 0 0 1 2.11-.45c.84.32 1.72.55 2.62.67a2 2 0 0 1 1.72 2.03z"/>',
 "mail":  '<rect x="2" y="4.5" width="20" height="15" rx="2.5"/><path d="m2.8 6.2 8.1 5.9a2 2 0 0 0 2.2 0l8.1-5.9"/>',
 "web":   '<circle cx="12" cy="12" r="9.3"/><path d="M2.7 12h18.6"/><path d="M12 2.7a14.3 14.3 0 0 1 3.8 9.3A14.3 14.3 0 0 1 12 21.3 14.3 14.3 0 0 1 8.2 12 14.3 14.3 0 0 1 12 2.7z"/>',
 "pin":   '<path d="M20.5 10.2c0 6.3-8.5 11.8-8.5 11.8S3.5 16.5 3.5 10.2a8.5 8.5 0 0 1 17 0z"/><circle cx="12" cy="10" r="3.1"/>',
}
STROKE = 'fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"' % INK

def svg(w, h, body, extra=""):
    return ('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            'width="%s" height="%s" viewBox="0 0 %s %s"%s>%s</svg>' % (w, h, w, h, extra, body))

# left-panel art: faint logo watermark + the brand blob, reused by preview and PNG
WM = ('<defs><pattern id="wm" width="51" height="51" patternUnits="userSpaceOnUse" '
      'patternTransform="translate(-10,0)"><svg width="43" height="43" viewBox="0 -30 159 159"'
      '>%s</svg></pattern></defs>' % MARK)

PANEL_ART = (WM + '<rect width="%s" height="%s" fill="%s"/><rect width="%s" height="%s" fill="url(#wm)"/>'
 '<svg x="399" y="0" width="159" height="129" viewBox="0 0 159 129">%s</svg>'
) % (TEXT + ART, H, PAPER, TEXT + ART, H, BLOB)

# --- rasteriser: mail clients need opaque PNGs, not SVG ---------------------
CHROME = next((p for p in [
    shutil.which("chrome"), shutil.which("msedge"),
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    "/usr/bin/chromium", "/usr/bin/google-chrome",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
] if p and os.path.exists(p)), None)

def raster(name, w, h, body, scale=2):
    """SVG -> opaque 2x PNG in images/gen/. Reuses the file when Chrome is absent."""
    out = os.path.join(GEN, name)
    if not CHROME:
        if os.path.exists(out):
            return out
        sys.exit("Chrome/Edge not found and %s is missing - install one, or restore images/gen/." % name)
    page = os.path.join(tempfile.mkdtemp(), "p.html")
    io.open(page, "w", encoding="utf-8").write(
        '<body style="margin:0;background:%s">%s</body>' % (PAPER, svg(w, h, body)))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--force-device-scale-factor=%s" % scale, "--window-size=%s,%s" % (w, h),
                    "--screenshot=" + out, page], capture_output=True, check=True)
    return out

os.path.isdir(GEN) or os.makedirs(GEN)
TILES = {
    "art.png":   raster("art.png", ART, H, '<g transform="translate(-399,0)">%s</g>' % PANEL_ART),
    "tile.png":  raster("tile.png", 51, 51,
        WM + '<rect width="51" height="51" fill="%s"/><rect width="51" height="51" fill="url(#wm)"/>' % PAPER, scale=1),
    "panel.png": raster("panel.png", SIDE, H,
        '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/>'
        '<stop offset="1" stop-color="%s"/></linearGradient></defs><rect width="%s" height="%s" fill="url(#g)"/>'
        '<image x="41" y="107" width="172" height="47.5" href="%s" xlink:href="%s"/>' % (LIME, INK, SIDE, H, BADGE, BADGE)),
}
for k in ICONS:
    TILES[k + ".png"] = raster(k + ".png", 16, 16,
        '<rect width="16" height="16" fill="%s"/><g transform="scale(.6667)" %s>%s</g>' % (PAPER, STROKE, ICONS[k]))

tile = lambda n: (ASSET_BASE + n) if ASSET_BASE else b64(read(TILES[n]), "image/png")

# --- email markup: tables, flat images, longhand font properties only -------
def css(size, weight, color, lh):
    return ("font-family:%s;font-size:%spx;font-weight:%s;line-height:%spx;color:%s;"
            "-webkit-text-size-adjust:none;" % (FONT, size, weight, lh, color))

def email_html(name, title, email, phone, href=None):
    link = lambda u, t: ('<a href="%s" style="color:%s;text-decoration:none;"><span style="color:%s;'
                         'text-decoration:none;">%s</span></a>' % (u, INK, INK, t))
    rows = [("phone", phone, "tel:" + (href or "".join(c for c in phone if c.isdigit() or c == "+"))),
            ("mail", email, "mailto:" + email), ("web", SITE, "https://" + SITE), ("pin", ADDR, None)]
    tr = "".join(
        '<tr><td width="26" valign="middle" style="padding:0 0 %spx;"><img src="%s" width="16" height="16" '
        'alt="" style="display:block;border:0;"></td><td valign="middle" style="padding:0 0 %spx;%s">%s</td></tr>'
        % (p, tile(k + ".png"), p, css(12, 500, INK, 16), link(u, t) if u else t)
        for (k, t, u), p in ((r, 0 if i == 3 else 12) for i, r in enumerate(rows)))

    return ('<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="%(W)s" '
     'style="width:%(W)spx;border-collapse:collapse;background-color:%(PAPER)s;"><tr>'
     '<td width="%(TEXT)s" valign="top" bgcolor="%(PAPER)s" style="width:%(TEXT)spx;padding:30px 0 0 33px;'
       'background-color:%(PAPER)s;background-image:url(%(T_TILE)s);background-repeat:repeat;">'
       '<table role="presentation" cellpadding="0" cellspacing="0" border="0">'
       '<tr><td style="%(S_NAME)s">%(NAME)s</td></tr>'
       '<tr><td style="padding-top:4px;%(S_ROLE)s">%(TITLE)s&nbsp;|&nbsp;%(CO)s</td></tr>'
       '<tr><td style="padding:20px 0 19px;"><table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>'
         '<td width="44" height="3" bgcolor="%(LIME)s" style="width:44px;height:3px;line-height:3px;font-size:0;">&nbsp;</td>'
       '</tr></table></td></tr>'
       '<tr><td><table role="presentation" cellpadding="0" cellspacing="0" border="0">%(ROWS)s</table></td></tr></table>'
     '</td>'
     '<td width="%(ART)s" bgcolor="%(PAPER)s" style="width:%(ART)spx;font-size:0;line-height:0;">'
       '<img src="%(T_ART)s" width="%(ART)s" height="%(H)s" alt="" style="display:block;border:0;"></td>'
     '<td width="%(BAR)s" bgcolor="%(INK)s" style="width:%(BAR)spx;background-color:%(INK)s;font-size:0;line-height:0;">&nbsp;</td>'
     '<td width="%(SIDE)s" bgcolor="%(INK)s" style="width:%(SIDE)spx;font-size:0;line-height:0;">'
       '<img src="%(T_SIDE)s" width="%(SIDE)s" height="%(H)s" alt="%(CO)s" style="display:block;border:0;"></td>'
     '</tr></table>') % dict(W=W, H=H, TEXT=TEXT, ART=ART, BAR=BAR, SIDE=SIDE, PAPER=PAPER, INK=INK, LIME=LIME,
                             CO=COMPANY, NAME=name, TITLE=title, ROWS=tr,
                             S_NAME=css(20, "bold", INK, 28), S_ROLE=css(12, 500, MUTED, 20),
                             T_ART=tile("art.png"), T_SIDE=tile("panel.png"), T_TILE=tile("tile.png"))

def write(f, text):
    io.open(os.path.join(HERE, f), "w", encoding="utf-8", newline="\n").write(text)
    print("%-16s %7d bytes" % (f, len(text.encode())))

write("signature.html", '<!DOCTYPE html>\n<html lang="en"><head><meta charset="utf-8">'
 '<title>%s \u2014 Email Signature</title></head>\n<body style="margin:0;padding:32px;background:#e9edef;">\n'
 '<!-- Replace [Employee Name] / [Job Title] / [Employee Email]. Copy everything between the markers.\n'
 '     Easier: open index.html, fill the form, press Copy. -->\n<!-- SIGNATURE START -->\n%s\n'
 '<!-- SIGNATURE END -->\n</body></html>\n' % (COMPANY, email_html("[Employee Name]", "[Job Title]", "[Employee Email]", PHONE)))

write("index.html", io.open(os.path.join(HERE, "_builder.tpl"), encoding="utf-8").read()
    .replace("/*TPL*/", email_html("{{NAME}}", "{{TITLE}}", "{{EMAIL}}", "{{PHONE}}", href="{{TEL}}"))
    .replace("/*ICONS*/", json.dumps(ICONS))
    .replace("/*ART*/", PANEL_ART).replace("/*BADGE*/", BADGE).replace("/*STROKE*/", STROKE)
    .replace("$WIDE", str(TEXT + ART)).replace("$W", str(W)).replace("$H", str(H))
    .replace("$INK", INK).replace("$LIME", LIME).replace("$PAPER", PAPER).replace("$MUTED", MUTED)
    .replace("$FONT", FONT.replace("'", "\\'")).replace("$PHONE", PHONE).replace("$SITE", SITE)
    .replace("$ADDR", ADDR).replace("$CO", COMPANY))
