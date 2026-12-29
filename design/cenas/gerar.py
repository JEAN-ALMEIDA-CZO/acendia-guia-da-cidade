#!/usr/bin/env python3
"""
Cenas animadas do app, a partir dos desenhos do site (AcendiaShop):
  - balcão das telas de entrar: includes/acesso_cena.php (ax_scene), cores de assets/css/acesso.css
  - aberturas da Central do cliente: central/_conta_cenas.php (cz_scene), cores de assets/css/conta-cenas.css

Os SVG exportados ficam em design/cenas/fontes (exportar.php gera de novo a partir do site).
Este script troca as classes CSS por cores, separa as partes que se mexem em camadas e escreve
lib/art/cenas.g.dart. O movimento de cada camada (nome do passo em lib/art/scene.dart) e o ponto de giro
saem das regras abaixo, que repetem as do CSS do site.

Uso, na raiz do repositório:  php design/cenas/exportar.php /caminho/do/AcendiaShop  (só quando o site mudar)
                               python3 design/cenas/gerar.py
"""
import copy
import io
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

from svgelements import SVG, Matrix

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'design', 'cenas', 'fontes')
OUT = os.path.join(ROOT, 'lib', 'art', 'cenas.g.dart')

AX1, AX2, AX3, AX4 = '#B5532E', '#D97757', '#F6C3A9', '#FFF3EB'
INK = '#2A1A13'

# classe -> atributos (o CSS do site vence o atributo, então aqui também)
CLS = {
    'axc-sun': {'fill': '#FDEBDF', 'opacity': '.85'},
    'axc-c1': {'fill': AX1}, 'axc-c2': {'fill': AX2}, 'axc-c3': {'fill': AX3}, 'axc-f4': {'fill': AX4}, 'axc-f3': {'fill': AX3}, 'axc-f1': {'fill': AX1},
    'axc-s1': {'stroke': AX1}, 'axc-s2': {'stroke': AX2}, 'axc-s3': {'stroke': AX3}, 'axc-s4': {'stroke': AX4},
    'axc-dark': {'fill': INK}, 'axc-dark2': {'fill': '#3D281E'}, 'axc-hole': {'fill': AX3},
    'axc-kraft': {'fill': '#D9A877'}, 'axc-kraft2': {'fill': '#B98352'}, 'axc-g1': {'fill': '#F2C14E'}, 'axc-g2': {'fill': '#D79A23'},
    'axc-card': {'fill': '#FFFFFF'},
    'axc-shirt': {'fill': '#FFF6EF'}, 'axc-top': {'fill': AX1}, 'axc-apron': {'fill': AX1}, 'axc-collar': {'stroke': AX2},
    'axc-sleeve': {'stroke': INK, 'stroke-opacity': '.13'},
    'axc-cheeks': {'fill': '#E2603F', 'opacity': '.17'},
    'axc-desk': {'fill': AX4}, 'axc-desk2': {'fill': AX2, 'opacity': '.32'},
    'axc-cord': {'stroke': INK, 'stroke-width': '4', 'fill': 'none'},
    'axc-glass': {'fill': '#FFFFFF', 'fill-opacity': '.62', 'stroke': INK, 'stroke-width': '4'},
    'axc-glow': {'opacity': '.95'},
    'axc-shackle': {'stroke': INK, 'stroke-linecap': 'round'},
    'axc-er-n': {'fill': '#FCEBE8', 'stroke': '#C4352B', 'stroke-width': '2.5'},
    'axc-bulbs': {'fill': '#FFD98A'},
    'axc-waves': {'stroke': AX2}, 'axc-net': {'stroke': AX1},
    'cz-ln': {'fill': 'none', 'stroke': '#E6DACD', 'stroke-width': '6', 'stroke-linecap': 'round'},
    'cz-w': {'fill': 'none', 'stroke': '#FFFFFF', 'stroke-width': '2.4', 'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
    'cz-cord': {'fill': 'none', 'stroke': '#54463D', 'stroke-width': '4', 'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
    'cz-ring': {'fill': 'none', 'stroke': '#D97757', 'stroke-width': '4', 'stroke-linecap': 'round'},
    'cz-cone2': {'fill': '#FFF6E4', 'opacity': '.24'},
    'cz-t': {'font-family': 'Fraunces', 'font-weight': '600'},
    'cz-t--m': {'text-anchor': 'middle'}, 'cz-t--e': {'text-anchor': 'end'},
    'cz-t--u': {'font-family': 'Familjen Grotesk', 'font-weight': '700'}, 'cz-t--s': {'font-family': 'Familjen Grotesk', 'font-weight': '500'},
    'axc-say': {'font-family': 'Familjen Grotesk', 'font-weight': '700', 'font-size': '17'},
}
DESC = {  # regras "pai filho" do CSS
    'axc-steam': {'fill': 'none', 'stroke': '#FFFFFF', 'stroke-width': '5', 'stroke-linecap': 'round', 'opacity': '.8'},
}
REMOVE = {'axc-cord--m'}

# classe -> condição para aparecer (o app liga e desliga os estados)
COND = {
    'axc-lids': 'secret', 'axc-eyes': '!secret',
    'axc-sad': 'oops', 'axc-glad': '!oops', 'axc-air': '!oops', 'axc-oops': 'oops',
    **{f'axc-er--{k}': f'er:{k}' for k in ('senha', 'codigo', 'espera', 'acesso', 'rede', 'outro')},
}

# classe -> [(passo, origem, estado)]; origem: ('vb', x, y) no sistema do elemento, ('box', fx, fy) na caixa do desenho
ANIM = {
    'axc-lamp': [('lamp', ('vb', 136, -200), None)],
    'axc-head': [('nod', ('vb', 262, 320), None), ('no', ('vb', 262, 320), 'oops')],
    'axc-body': [('sigh', ('vb', 262, 520), 'oops')],
    'axc-eye': [('blink', ('box', .5, .5), None)],
    'axc-fl': [('flame', ('box', .5, 1), None), ('weak', ('box', .5, 1), 'oops')],
    'axc-glow': [('glow', ('box', .5, .5), None), ('dim', ('box', .5, .5), 'oops')],
    'axc-float': [('float', ('vb', 0, 0), None)],
    'axc-swing': [('swing', ('vb', 420, 192), None)],
    'axc-key': [('key', ('vb', 0, 0), None)],
    'axc-leaf': [('leaf', ('vb', 421, 474), None)],
    'axc-letter': [('letter', ('vb', 0, 0), None)],
    'axc-shackle': [('shackle', ('vb', 0, 0), None)],
    'axc-awn': [('awn', ('box', .5, 0), None)],
    'axc-er': [('drop', ('vb', 0, 0), 'oops')],
    'axc-lock': [('jam', ('box', .5, .5), 'oops')],
    'axc-try': [('try', ('box', .5, .5), 'oops')],
    'axc-no': [('noin', ('box', .5, .5), 'oops')],
    'axc-hand': [('spin', ('box', .5, 1), None)],
    'axc-plate': [('plate', ('vb', 431, 178), 'oops')],
    'axc-plug': [('plug', ('box', .5, .5), None)],
    'axc-zap': [('zap', ('box', .5, .5), None)],
    'cz-bell': [('bell', ('vb', 240, 12), None)],
    'cz-ring': [('ring', ('vb', 0, 0), None)],
    'cz-card--a': [('card', ('box', .5, .5), None)], 'cz-card--b': [('card_b', ('box', .5, .5), None)],
    'cz-card--c': [('card_c', ('box', .5, .5), None)], 'cz-card--d': [('card_d', ('box', .5, .5), None)],
    'cz-hang': [('hang', ('style', 0, 0), None)], 'cz-hang--b': [('hang_b', ('style', 0, 0), None)],
    'cz-hang--c': [('hang_c', ('style', 0, 0), None)], 'cz-hang--d': [('hang_d', ('style', 0, 0), None)],
    'cz-shutter': [('shutter', ('vb', 0, 0), None)],
    'cz-tail': [('tail', ('box', 1, 1), None)],
    'cz-leaf': [('sway', ('box', .5, 1), None)],
    'cz-walk--a': [('walk', ('vb', 0, 0), None)], 'cz-walk--b': [('walkb', ('vb', 0, 0), None)],
    'cz-walk__b': [('bob', ('vb', 0, 0), None)],
    'cz-leg': [('leg', ('vb', 0, 164), None)], 'cz-leg--b': [('leg_b', ('vb', 0, 164), None)],
    'cz-cone2': [('spot', ('vb', 0, 0), None)],
    'cz-poster': [('poster', ('vb', 0, 0), None)],
}
# quando uma classe tem variante, a de cima vence (cz-hang--b sobre cz-hang)
PRIORITY = ['cz-hang--b', 'cz-hang--c', 'cz-hang--d', 'cz-leg--b', 'cz-card--a', 'cz-card--b', 'cz-card--c', 'cz-card--d', 'cz-walk--a', 'cz-walk--b']
DEFS_TAGS = ('radialGradient', 'linearGradient', 'clipPath')


def classes(el):
    return (el.get('class') or '').split()


def anim_of(el):
    cs = classes(el)
    for c in PRIORITY:
        if c in cs:
            return c
    for c in cs:
        if c in ANIM:
            return c
    return None


def cond_of(el):
    for c in classes(el):
        if c in COND:
            return COND[c]
    return None


def inline(el, parent_desc=None):
    for c in classes(el):
        for k, v in CLS.get(c, {}).items():
            el.set(k, v)
    if parent_desc:
        for k, v in parent_desc.items():
            el.set(k, v)
    desc = None
    for c in classes(el):
        if c in DESC:
            desc = DESC[c]
    # cor rgba() vira cor + opacidade (o desenho do app só lê #RRGGBB)
    for k in ('fill', 'stroke'):
        v = el.get(k) or ''
        m = re.match(r'rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)', v)
        if m:
            el.set(k, '#%02X%02X%02X' % tuple(int(x) for x in m.groups()[:3]))
            el.set(k + '-opacity', m.group(4))
    for ch in list(el):
        if ch.tag in ('text',) and not (ch.text or '').strip() and not len(ch):
            el.remove(ch)
            continue
        if any(c in REMOVE for c in classes(ch)):
            el.remove(ch)
            continue
        inline(ch, desc)


def strip_attrs(el):
    a = dict(el.attrib)
    for k in ('class', 'style', 'aria-hidden', 'focusable', 'data-w', 'data-cz-who'):
        a.pop(k, None)
    return a


def ser(el):
    e2 = copy.deepcopy(el)

    def clean(x):
        for k in ('class', 'style', 'aria-hidden', 'focusable', 'data-w', 'data-cz-who', 'pathLength'):
            x.attrib.pop(k, None)
        for ch in x:
            clean(ch)
    clean(e2)
    return ET.tostring(e2, encoding='unicode', short_empty_elements=True)


def open_tag(tag, attrs):
    return '<' + tag + ''.join(f' {k}="{v}"' for k, v in attrs.items()) + '>'


def ctm_of(chain):
    m = Matrix()
    for el in chain:
        t = el.get('transform')
        if t:
            m = Matrix(t) * m
    return m


def bbox_of(el, chain, vb):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}">' + ''.join(open_tag(w.tag, {k: v for k, v in strip_attrs(w).items() if k == 'transform'}) for w in chain) \
          + ser(el) + ''.join(f'</{w.tag}>' for w in reversed(chain)) + '</svg>'
    doc = SVG.parse(io.StringIO(svg), reify=True)
    b = doc.bbox()
    if b is None:
        return (0, 0, 0, 0)
    return b


def origin_for(spec, el, chain, vb):
    kind, x, y = spec
    if kind == 'box':
        x0, y0, x1, y1 = bbox_of(el, chain, vb)
        return (x0 + (x1 - x0) * x, y0 + (y1 - y0) * y)
    if kind == 'style':
        m = re.search(r'--o:\s*([-\d.]+)px\s+([-\d.]+)px', el.get('style') or '')
        x, y = (float(m.group(1)), float(m.group(2))) if m else (0.0, 0.0)
    m = ctm_of(chain + [el])
    p = m.point_in_matrix_space((x, y))
    return (float(p[0]), float(p[1]))


def has_special(el):
    return any(anim_of(d) or cond_of(d) for d in el.iter() if d is not el)


def split(svg_text, vb_override=None):
    root = ET.fromstring(svg_text)
    vb = vb_override or root.get('viewBox')
    inline(root)
    defs = {}
    for parent in list(root.iter()):
        for ch in list(parent):
            if ch.tag in DEFS_TAGS:
                defs[ch.get('id')] = ser(ch)
                parent.remove(ch)
    segs = []  # [chain_ids, anims, conds, chain(elements), parts]

    def emit(content, chain, anims, conds):
        key = (tuple(id(c) for c in chain), tuple(a['key'] for a in anims), tuple(conds))
        if segs and segs[-1][0] == key:
            segs[-1][4].append(content)
        else:
            segs.append([key, list(anims), list(conds), list(chain), [content]])

    def walk(el, chain, anims, conds):
        for ch in el:
            a = anim_of(ch)
            c = cond_of(ch)
            na, nc = anims, conds
            if a:
                na = anims + [{'key': f'{a}@{id(ch)}', 'steps': [(n, origin_for(o, ch, chain, vb), st) for n, o, st in ANIM[a]]}]
            if c:
                nc = conds + [c]
            if ch.tag == 'g' and (a or c or has_special(ch)):
                walk(ch, chain + [ch], na, nc)
            elif has_special(ch):  # elemento com filhos especiais que não é grupo (raro): vai inteiro
                emit(ser(ch), chain, na, nc)
            else:
                emit(ser(ch), chain, na, nc)

    walk(root, [], [], [])
    layers = []
    for key, anims, conds, chain, parts in segs:
        body = ''.join(parts)
        used = [d for i, d in defs.items() if f'#{i})' in body or any(f'#{i})' in (w.get('clip-path') or '') + (w.get('fill') or '') for w in chain)]
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}">' + (f'<defs>{"".join(used)}</defs>' if used else '') \
              + ''.join(open_tag(w.tag, strip_attrs(w)) for w in chain) + body + ''.join(f'</{w.tag}>' for w in reversed(chain)) + '</svg>'
        layers.append({'svg': svg, 'anims': [[(n, o, st) for n, o, st in a['steps']] for a in anims], 'when': conds})
    w, h = [float(x) for x in vb.split()[2:4]]
    return w, h, layers


def dart_str(s):
    return "r'''" + s.replace("'''", "") + "'''"


def dart_scene(name, w, h, layers):
    out = [f'const {name} = SceneDef({w}, {h}, [']
    for L in layers:
        groups = []
        for steps in L['anims']:
            groups.append('[' + ', '.join(f"Step('{n}', {o[0]:.2f}, {o[1]:.2f}{', on: ' + repr(st).replace(chr(39), chr(39)) if st else ''})" for n, o, st in steps) + ']')
        when = ', '.join(f"'{c}'" for c in L['when'])
        out.append(f"  SceneLayer({dart_str(L['svg'])}, anims: [{', '.join(groups)}], when: [{when}]),")
    out.append(']);')
    return '\n'.join(out)


def main():
    scenes = [
        ('axEntrar', 'ax-comprador.svg'), ('axCriar', 'ax-criar.svg'), ('axEsqueci', 'ax-esqueci.svg'),
        ('axCodigo', 'ax-codigo.svg'), ('axNova', 'ax-nova.svg'),
        ('czAvisos', 'cz-notif.svg'), ('czConta', 'cz-dados.svg'), ('czSair', 'cz-cancelar.svg'), ('czVitrine', 'cz-anuncios.svg'), ('czLojas', 'cz-lojas.svg'),
    ]
    parts = ['// Gerado por design/cenas/gerar.py a partir dos desenhos do site. Não edite à mão.',
             '// ignore_for_file: lines_longer_than_80_chars', '', "import 'scene.dart';", '']
    for name, f in scenes:
        txt = open(os.path.join(SRC, f), encoding='utf-8').read()
        # nome e iniciais no crachá da cena da conta: o app troca na hora
        txt = txt.replace('data-cz-who x="226" y="121" data-w="62" font-size="14" fill="#141413">Seu nome<', 'x="226" y="121" font-size="14" fill="#141413">{{nome}}<')
        txt = txt.replace('<text x="199" y="131" font-size="17" fill="#fff" class="cz-t cz-t--m"></text>', '<text x="199" y="131" font-size="17" fill="#fff" class="cz-t cz-t--m">{{ini}}</text>')
        txt = txt.replace('>Responsável<', '>{{papel}}<')
        w, h, layers = split(txt)
        parts.append(dart_scene(name, w, h, layers))
        parts.append('')
        print(f'{name}: {len(layers)} camadas', file=sys.stderr)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, 'w', encoding='utf-8').write('\n'.join(parts))
    # ícones de traço do site (icones.json, de exportar.php)
    ij = os.path.join(SRC, 'icones.json')
    if os.path.exists(ij):
        icons = json.load(open(ij, encoding='utf-8'))
        out = ['// Gerado a partir de includes/icones.php do site (linha com a chama-folha). {{c}} = cor do traço, {{m}} = cor do símbolo.',
               '', 'const acIconSvg = <String, String>{']
        for k, v in icons.items():
            out.append(f"  '{k}': r'''{v}''',")
        out.append('};')
        open(os.path.join(os.path.dirname(OUT), 'icons.g.dart'), 'w', encoding='utf-8').write('\n'.join(out) + '\n')
        print(f'ícones: {len(icons)}', file=sys.stderr)


if __name__ == '__main__':
    main()
