#!/usr/bin/env python3
"""Erzeugt das neXart-cook-Icon aus einer einzigen Szenenbeschreibung.

Idee: das neXart-N (aus nexart.de, Farben Blau #3fa9f5 / Schiefer #566b80 / Marine #203240)
trägt eine Kochmütze; Stil: nexart.de (dunkles Marine, Leiterbahnen, blauer Schein)
kombiniert mit dem Kochapp-Stil (Papierzettel, Klebeband in Koralle, Petrol-Signalpunkte).

Aufruf (im Projektstamm):
    python3 tool/icon/gen_icon.py            # SVG-Vorlage + Android-Vektor-Drawables
    python3 tool/icon/gen_icon.py --png      # zusätzlich PNG-Rückfälle und App-Logo
                                             # (braucht Google Chrome/Chromium für das Rendern)

Ausgabe:
    assets/branding/icon.svg                                   Vorlage (Hintergrund + Vordergrund)
    android/app/src/main/res/drawable/ic_launcher_*.xml        adaptives Icon (Vektor)
    android/app/src/main/res/mipmap-anydpi-v26/ic_launcher*.xml
    android/app/src/main/res/mipmap-*dpi/ic_launcher*.png      Rückfall bis Android 7 (mit --png)
    assets/branding/logo.png                                   Logo für die Oberfläche (mit --png)
"""
import os
import subprocess
import sys
from dataclasses import dataclass, field
from typing import List, Optional, Tuple, Union

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')

# --- Farben -------------------------------------------------------------------------------
NAVY_BG = '#0e1720'
NAVY_TOP = '#16293a'
PANEL = '#122029'
LINE_STRONG = '#2d4252'
BLUE = '#3fa9f5'
BLUE_LIGHT = '#6cc6ff'
SLATE = '#566b80'
NAVY = '#203240'
CORAL = '#E8604C'
TEAL = '#5fd0c0'
PAPER = '#FBF6EC'
PAPER_EDGE = '#DCCFB1'
WHITE = '#FFFFFF'
FOLD = '#dfe8f1'

# --- N-Logo von nexart.de (Koordinaten 0..1681) ----------------------------------------------
N_SLATE = "M1472.09,39.7c-19.2,21.28-30.89,49.48-30.89,80.4v288.89l-261.33,261.34-509.54,509.54-456.42,456.41c16.46-20.54,26.29-46.62,26.29-74.98v-289.7L1010.67,501.13,1472.09,39.7Z"
N_BLUE = "M1681.4,120.1v1201c0,92.21-35.17,184.42-105.53,254.77-140.7,140.71-368.83,140.71-509.54,0L240.2,749.74v811.56c0,28.36-9.83,54.44-26.29,74.98-5.55,6.96-11.87,13.28-18.83,18.83-20.54,16.46-46.62,26.29-74.98,26.29-66.33,0-120.1-53.77-120.1-120.1V360.3c0-92.21,35.17-184.42,105.53-254.77,35.18-35.18,75.82-61.56,119.19-79.15C354.84-26.38,509.54,0,615.07,105.53l395.6,395.6,169.2,169.2,261.33,261.33V120.1c0-30.92,11.69-59.12,30.89-80.4,2.78-3.09,5.72-6.03,8.81-8.81,21.29-19.2,49.48-30.89,80.4-30.89,33.17,0,63.2,13.44,84.93,35.17,21.73,21.74,35.17,51.76,35.17,84.93Z"
N_NAVY = "M501.25,331.4l849.24,849.24c22.24,22.24,33.94,51.04,35.08,80.17,0,.03,0,.06,0,.1.12,3.1.12,6.21,0,9.31,0,.03,0,.07,0,.1-1.15,29.13-12.84,57.92-35.08,80.17-46.9,46.9-122.95,46.9-169.85,0L331.4,501.25c-46.9-46.9-46.9-122.95,0-169.85,23.45-23.45,54.19-35.18,84.92-35.18s61.47,11.73,84.92,35.18Z"
N_SIZE = 1681.4


# --- Szenenmodell -------------------------------------------------------------------------
@dataclass
class Stop:
    offset: float
    color: str
    opacity: float = 1.0


@dataclass
class Gradient:
    kind: str  # 'linear' | 'radial'
    stops: List[Stop]
    # linear: x1,y1,x2,y2   radial: cx,cy,r
    coords: Tuple[float, ...]


@dataclass
class Path:
    d: str
    fill: Union[str, Gradient, None] = None
    fill_opacity: float = 1.0
    stroke: Optional[str] = None
    stroke_width: float = 0.0
    stroke_opacity: float = 1.0
    cap: str = 'butt'
    join: str = 'miter'
    even_odd: bool = False


@dataclass
class Group:
    # Operationen in SVG-Schreibweise (zuerst genannt = außen): ('translate', x, y), ('rotate', a), ('scale', s)
    ops: List[tuple] = field(default_factory=list)
    children: list = field(default_factory=list)


def rrect(x, y, w, h, r):
    return (f'M{x + r:g} {y:g}H{x + w - r:g}A{r:g} {r:g} 0 0 1 {x + w:g} {y + r:g}V{y + h - r:g}'
            f'A{r:g} {r:g} 0 0 1 {x + w - r:g} {y + h:g}H{x + r:g}A{r:g} {r:g} 0 0 1 {x:g} {y + h - r:g}'
            f'V{y + r:g}A{r:g} {r:g} 0 0 1 {x + r:g} {y:g}Z')


def circle(cx, cy, r):
    return f'M{cx - r:g} {cy:g}A{r:g} {r:g} 0 1 0 {cx + r:g} {cy:g}A{r:g} {r:g} 0 1 0 {cx - r:g} {cy:g}Z'


# --- Bausteine ----------------------------------------------------------------------------
def n_logo(navy: str = NAVY) -> list:
    blue = Gradient('linear', [Stop(0, BLUE_LIGHT), Stop(1, BLUE)], (0, 0, N_SIZE, N_SIZE))
    return [Path(N_SLATE, fill=SLATE), Path(N_BLUE, fill=blue), Path(N_NAVY, fill=navy)]


def hat_color() -> list:
    """Kochmütze (Toque), Ursprung unten Mitte des Bandes, Breite ca. 300."""
    body = ('M-120 -40C-168 -52 -176 -128 -118 -150C-112 -214 -34 -238 0 -190'
            'C34 -238 112 -214 118 -150C176 -128 168 -52 120 -40Z')
    return [
        Path(body, fill=WHITE, stroke=NAVY, stroke_width=6, join='round'),
        Path('M-62 -48C-70 -92 -66 -128 -58 -156', stroke=FOLD, stroke_width=9, cap='round'),
        Path('M0 -48C-6 -92 -4 -140 0 -176', stroke=FOLD, stroke_width=9, cap='round'),
        Path('M62 -48C70 -92 66 -128 58 -156', stroke=FOLD, stroke_width=9, cap='round'),
        Path(rrect(-124, -52, 248, 62, 20), fill=CORAL),
        Path(rrect(-104, -40, 120, 10, 5), fill=WHITE, fill_opacity=0.28),
    ]


def hat_mono() -> list:
    """Einfarbige Mütze: Wölbung und Band durch einen schmalen Spalt getrennt."""
    body = ('M-118 -66C-166 -76 -176 -134 -118 -156C-112 -214 -34 -238 0 -190'
            'C34 -238 112 -214 118 -156C176 -134 166 -76 118 -66Z')
    return [Path(body, fill='#000000'), Path(rrect(-124, -52, 248, 62, 20), fill='#000000')]


def circuit() -> list:
    """Feine Leiterbahnen im Stil von nexart.de."""
    lines = [
        'M0 300H170L230 240H360', 'M0 780H130L200 850H330', 'M1080 330H930L870 270H760',
        'M1080 760H950L890 820H770', 'M300 0V110L360 170', 'M780 1080V980L720 920', 'M520 1080V1010',
    ]
    out = [Path(d, stroke=LINE_STRONG, stroke_width=5, cap='round', join='round') for d in lines]
    nodes = [(360, 240, 12), (330, 850, 12), (760, 270, 12), (770, 820, 12), (360, 170, 10), (720, 920, 10)]
    out += [Path(circle(x, y, r), fill=PANEL, stroke=LINE_STRONG, stroke_width=5) for x, y, r in nodes]
    out += [Path(circle(x, y, 6), fill=TEAL) for x, y in ((360, 240), (770, 820))]
    return out


def background_layer() -> list:
    glow = Gradient('radial', [Stop(0, BLUE, 0.38), Stop(1, BLUE, 0.0)], (540, 500, 560))
    sky = Gradient('linear', [Stop(0, NAVY_TOP), Stop(1, NAVY_BG)], (0, 0, 0, 1080))
    return [
        Path('M0 0H1080V1080H0Z', fill=sky),
        *circuit(),
        Path(circle(540, 500, 560), fill=glow),
    ]


# Maße der Zettel-Szene (relativ zur Mitte, vor dem Schrumpfen auf die Sicherheitszone)
SCENE_SCALE = 0.86
SCENE_CENTER = (540, 548)
NS = 0.222
NX, NY = -1681 * NS / 2 - 6, -1681 * NS / 2 + 38


def foreground_layer() -> list:
    card_glow = Gradient('radial', [Stop(0, BLUE, 0.40), Stop(1, BLUE, 0.0)], (0, 0, 340))
    tape = ('M70 -276H212L226 -250L212 -224L226 -198L212 -172H70L84 -198L70 -224L84 -250Z')
    scene = Group([('translate', *SCENE_CENTER), ('scale', SCENE_SCALE)], [
        Path(circle(0, 0, 340), fill=card_glow),
        Group([('rotate', -3)], [
            Path(rrect(-246, -216, 500, 490, 44), fill='#000000', fill_opacity=0.30),
            Path(rrect(-250, -232, 500, 490, 44), fill=PAPER, stroke=PAPER_EDGE, stroke_width=4),
            Group([('translate', 150, -224), ('rotate', 10), ('translate', -150, 224)],
                  [Path(tape, fill=CORAL, fill_opacity=0.92)]),
            Group([('translate', NX, NY), ('scale', NS)], n_logo()),
            Group([('translate', NX + 135 * NS, NY + 20 * NS), ('rotate', -12), ('scale', 0.84)], hat_color()),
        ]),
    ])
    return [scene]


def monochrome_layer() -> list:
    """Themed icon (Android 13+): N mit Mütze als einfarbige Silhouette, größer als im Farbicon.

    Vom N bleibt die Hauptform mit dem Schlitz (die Schiefer-Fläche entfällt, sie wirkte einfarbig
    wie ein zweites, kreuzendes N). Maße: Silhouette (N plus Mütze) misst etwa 450 x 504 px und
    liegt mit dem Mittelpunkt auf (540, 540); weitester Punkt 309 px vom Zentrum, also innerhalb
    der Sicherheitszone (Kreis mit Radius 330 px = 33 dp) jeder Launcher-Maske."""
    k = 0.21
    nx, ny = -1681 * k / 2, -1681 * k / 2 + 78
    n = [Path(N_BLUE + N_NAVY, fill='#000000', even_odd=True)]
    return [Group([('translate', 591, 540)], [
        Group([('translate', nx, ny), ('scale', k)], n),
        Group([('translate', nx + 135 * k, ny + 30 * k), ('rotate', -12), ('scale', 0.72)], hat_mono()),
    ])]


# --- SVG-Ausgabe --------------------------------------------------------------------------
class SvgWriter:
    def __init__(self):
        self.defs: List[str] = []
        self.counter = 0

    def gradient(self, g: Gradient) -> str:
        self.counter += 1
        gid = f'g{self.counter}'
        stops = ''.join(
            f'<stop offset="{s.offset:g}" stop-color="{s.color}" stop-opacity="{s.opacity:g}"/>' for s in g.stops)
        if g.kind == 'linear':
            x1, y1, x2, y2 = g.coords
            self.defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" '
                             f'x1="{x1:g}" y1="{y1:g}" x2="{x2:g}" y2="{y2:g}">{stops}</linearGradient>')
        else:
            cx, cy, r = g.coords
            self.defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" '
                             f'cx="{cx:g}" cy="{cy:g}" r="{r:g}">{stops}</radialGradient>')
        return gid

    def node(self, n) -> str:
        if isinstance(n, Group):
            inner = ''.join(self.node(c) for c in n.children)
            if not n.ops:
                return inner
            ops = ' '.join(self.op(o) for o in n.ops)
            return f'<g transform="{ops}">{inner}</g>'
        attrs = [f'd="{n.d}"']
        if isinstance(n.fill, Gradient):
            attrs.append(f'fill="url(#{self.gradient(n.fill)})"')
        elif n.fill:
            attrs.append(f'fill="{n.fill}"')
            if n.fill_opacity != 1:
                attrs.append(f'fill-opacity="{n.fill_opacity:g}"')
        else:
            attrs.append('fill="none"')
        if n.stroke:
            attrs += [f'stroke="{n.stroke}"', f'stroke-width="{n.stroke_width:g}"']
            if n.stroke_opacity != 1:
                attrs.append(f'stroke-opacity="{n.stroke_opacity:g}"')
            if n.cap != 'butt':
                attrs.append(f'stroke-linecap="{n.cap}"')
            if n.join != 'miter':
                attrs.append(f'stroke-linejoin="{n.join}"')
        if n.even_odd:
            attrs.append('fill-rule="evenodd"')
        return f'<path {" ".join(attrs)}/>'

    @staticmethod
    def op(o) -> str:
        if o[0] == 'translate':
            return f'translate({o[1]:g} {o[2]:g})'
        if o[0] == 'rotate':
            return f'rotate({o[1]:g})'
        return f'scale({o[1]:g})'


def svg_document(layers: list, title: str, size: int = 1080, clip: Optional[str] = None) -> str:
    w = SvgWriter()
    body = ''.join(w.node(n) for layer in layers for n in layer)
    if clip:
        body = f'<g clip-path="url(#clip)">{body}</g>'
        w.defs.append(f'<clipPath id="clip">{clip}</clipPath>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 1080" width="{size}" height="{size}">'
            f'<title>{title}</title><defs>{"".join(w.defs)}</defs>{body}</svg>')


# --- Android-Vektor-Drawable --------------------------------------------------------------
def aarrggbb(color: str, opacity: float) -> str:
    c = color.lstrip('#')
    if len(c) == 3:
        c = ''.join(ch * 2 for ch in c)
    a = round(max(0.0, min(1.0, opacity)) * 255)
    return f'#{a:02X}{c.upper()}'


class XmlWriter:
    def __init__(self):
        self.lines: List[str] = []
        self.depth = 1

    def emit(self, text: str):
        self.lines.append('    ' * self.depth + text)

    def node(self, n):
        if isinstance(n, Group):
            if not n.ops:
                for c in n.children:
                    self.node(c)
                return
            self.open_groups(n.ops, n.children)
            return
        self.path(n)

    def open_groups(self, ops, children):
        if not ops:
            for c in children:
                self.node(c)
            return
        o, rest = ops[0], ops[1:]
        if o[0] == 'translate':
            self.emit(f'<group android:translateX="{o[1]:g}" android:translateY="{o[2]:g}">')
        elif o[0] == 'rotate':
            self.emit(f'<group android:rotation="{o[1]:g}" android:pivotX="0" android:pivotY="0">')
        else:
            self.emit(f'<group android:scaleX="{o[1]:g}" android:scaleY="{o[1]:g}" '
                      f'android:pivotX="0" android:pivotY="0">')
        self.depth += 1
        self.open_groups(rest, children)
        self.depth -= 1
        self.emit('</group>')

    def gradient_xml(self, g: Gradient, attr: str):
        self.emit(f'<aapt:attr name="android:{attr}">')
        self.depth += 1
        if g.kind == 'linear':
            x1, y1, x2, y2 = g.coords
            self.emit(f'<gradient android:type="linear" android:startX="{x1:g}" android:startY="{y1:g}" '
                      f'android:endX="{x2:g}" android:endY="{y2:g}">')
        else:
            cx, cy, r = g.coords
            self.emit(f'<gradient android:type="radial" android:centerX="{cx:g}" android:centerY="{cy:g}" '
                      f'android:gradientRadius="{r:g}">')
        self.depth += 1
        for s in g.stops:
            self.emit(f'<item android:offset="{s.offset:g}" android:color="{aarrggbb(s.color, s.opacity)}"/>')
        self.depth -= 1
        self.emit('</gradient>')
        self.depth -= 1
        self.emit('</aapt:attr>')

    def path(self, n: Path):
        attrs = [f'android:pathData="{n.d}"']
        gradient = None
        if isinstance(n.fill, Gradient):
            gradient = n.fill
        elif n.fill:
            attrs.append(f'android:fillColor="{aarrggbb(n.fill, n.fill_opacity)}"')
        if n.stroke:
            attrs += [f'android:strokeColor="{aarrggbb(n.stroke, n.stroke_opacity)}"',
                      f'android:strokeWidth="{n.stroke_width:g}"']
            if n.cap != 'butt':
                attrs.append(f'android:strokeLineCap="{n.cap}"')
            if n.join != 'miter':
                attrs.append(f'android:strokeLineJoin="{n.join}"')
        if n.even_odd:
            attrs.append('android:fillType="evenOdd"')
        if gradient is None:
            self.emit(f'<path {" ".join(attrs)}/>')
        else:
            self.emit(f'<path {" ".join(attrs)}>')
            self.depth += 1
            self.gradient_xml(gradient, 'fillColor')
            self.depth -= 1
            self.emit('</path>')


def vector_xml(layer: list, name: str) -> str:
    w = XmlWriter()
    for n in layer:
        w.node(n)
    body = '\n'.join(w.lines)
    return (f'<?xml version="1.0" encoding="utf-8"?>\n'
            f'<!-- {name}: erzeugt von tool/icon/gen_icon.py, nicht von Hand ändern. -->\n'
            f'<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            f'    xmlns:aapt="http://schemas.android.com/aapt"\n'
            f'    android:width="108dp"\n    android:height="108dp"\n'
            f'    android:viewportWidth="1080"\n    android:viewportHeight="1080">\n{body}\n</vector>\n')


ADAPTIVE_XML = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <!-- Themed icon (Android 13+); ignored on older versions. -->
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
'''


def write(path: str, text: str):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)
    print('geschrieben:', os.path.relpath(path, ROOT))


# --- PNG-Rückfälle über Chrome -------------------------------------------------------------
def find_chrome() -> Optional[str]:
    for candidate in (
        os.environ.get('CHROME'),
        '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
        '/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser',
    ):
        if candidate and os.path.exists(candidate):
            return candidate
    return None


def render_png(chrome: str, svg: str, size: int, out: str, transparent: bool):
    """Rendert ein SVG, das mit svg_document(..., size=size) erzeugt wurde, als PNG."""
    import tempfile
    html = ('<html><body style="margin:0;background:transparent">'
            f'<div style="width:{size}px;height:{size}px">{svg}</div></body></html>')
    with tempfile.TemporaryDirectory() as tmp:
        page = os.path.join(tmp, 'icon.html')
        with open(page, 'w', encoding='utf-8') as f:
            f.write(html)
        args = [chrome, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                f'--window-size={size},{size}', f'--screenshot={out}']
        if transparent:
            args.append('--default-background-color=00000000')
        args.append('file://' + page)
        subprocess.run(args, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('gerendert:', os.path.relpath(out, ROOT), f'({size} px)')


def legacy_clip(round_icon: bool) -> str:
    return ('<circle cx="540" cy="540" r="540"/>' if round_icon
            else '<rect x="0" y="0" width="1080" height="1080" rx="216" ry="216"/>')


def main():
    png = '--png' in sys.argv
    bg, fg, mono = background_layer(), foreground_layer(), monochrome_layer()

    write(os.path.join(ROOT, 'assets', 'branding', 'icon.svg'),
          '<?xml version="1.0" encoding="UTF-8"?>\n'
          '<!-- Vorlage des neXart-cook-Icons (Hintergrund + Vordergrund). Erzeugt von tool/icon/gen_icon.py;\n'
          '     die Android-Ressourcen entstehen aus derselben Szene. Nicht in pubspec.yaml eingetragen. -->\n'
          + svg_document([bg, fg], 'neXart cook - App-Icon (neXart-N mit Kochmütze auf Papierzettel)') + '\n')
    write(os.path.join(RES, 'drawable', 'ic_launcher_background.xml'), vector_xml(bg, 'Hintergrund'))
    write(os.path.join(RES, 'drawable', 'ic_launcher_foreground.xml'), vector_xml(fg, 'Vordergrund'))
    write(os.path.join(RES, 'drawable', 'ic_launcher_monochrome.xml'), vector_xml(mono, 'Einfarbig'))
    write(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher.xml'), ADAPTIVE_XML)
    write(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher_round.xml'), ADAPTIVE_XML)

    if not png:
        print('Hinweis: PNG-Rückfälle und Logo mit --png erzeugen.')
        return
    chrome = find_chrome()
    if chrome is None:
        sys.exit('Chrome/Chromium nicht gefunden (Umgebungsvariable CHROME setzen).')
    sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    for density, px in sizes.items():
        for round_icon in (False, True):
            name = 'ic_launcher_round.png' if round_icon else 'ic_launcher.png'
            svg = svg_document([bg, fg], 'icon', size=px, clip=legacy_clip(round_icon))
            render_png(chrome, svg, px, os.path.join(RES, f'mipmap-{density}', name), transparent=True)
    logo = svg_document([bg, fg], 'neXart cook', size=256, clip=legacy_clip(False))
    render_png(chrome, logo, 256, os.path.join(ROOT, 'assets', 'branding', 'logo.png'), transparent=True)


if __name__ == '__main__':
    main()
