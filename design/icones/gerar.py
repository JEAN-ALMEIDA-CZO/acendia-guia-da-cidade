import cairosvg, re, sys
out=sys.argv[1]
FL='M50 4C62 20 80 38 80 60C80 80 66 96 50 96C34 96 20 82 20 63C20 50 27 41 33 34C34 42 37 47 41 50C40 34 43 18 50 4Z'
def mark(x,y,s):
    return f'<g transform="translate({x} {y}) scale({s/100})"><path fill="#D97757" d="{FL}"/><path d="M49 91C47 72 49 52 55 32" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/><path d="M48.6 74L37 64M50.2 58L61 48" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round"/></g>'
def svg(body,w=1024,h=1024): return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>'
def png(name,body,w=1024,h=1024): cairosvg.svg2png(bytestring=svg(body,w,h).encode(),write_to=f'{out}/{name}',output_width=w,output_height=h)
glow='<defs><radialGradient id="g" cx="50%" cy="58%" r="45%"><stop offset="0" stop-color="#3A2219"/><stop offset="1" stop-color="#141413"/></radialGradient></defs>'
# iOS/Android (quadrado cheio, sem transparência)
png('icone-app.png', glow+'<rect width="1024" height="1024" fill="url(#g)"/>'+mark(512-300,512-300,600))
# Android adaptativo: só a frente (zona segura = 66% do centro)
png('icone-app-frente.png', mark(512-230,512-230,460))
# Mac: forma arredondada da Apple (824 em 1024) com sombra leve
png('icone-app-mac.png', glow+'<defs><filter id="s" x="-10%" y="-10%" width="120%" height="130%"><feDropShadow dx="0" dy="12" stdDeviation="14" flood-opacity=".32"/></filter></defs><rect x="100" y="100" width="824" height="824" rx="185" fill="url(#g)" filter="url(#s)"/>'+mark(512-240,512-240,480))
# Abertura
png('abertura.png', mark(0,0,288),288,288)
png('abertura-android12.png', mark(1152/2-250,1152/2-250,500),1152,1152)
# Ícone da loja do Google Play (512) e capa (1024×500)
png('play-icone-512.png', glow+'<rect width="512" height="512" fill="url(#g)"/>'+mark(256-150,256-150,300),512,512)

# ---- Ícones nos projetos (rode da raiz do repositório: python3 design/icones/gerar.py design/icones) ----
import os
from PIL import Image
base = Image.open(f'{out}/icone-app.png').convert('RGB')
mac = Image.open(f'{out}/icone-app-mac.png').convert('RGBA')
front = Image.open(f'{out}/icone-app-frente.png').convert('RGBA')
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for f in os.listdir(ios):
    m = re.match(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png', f)
    if m:
        px = round(float(m.group(1)) * int(m.group(2)))
        base.resize((px, px), Image.LANCZOS).save(f'{ios}/{f}')
macd = 'macos/Runner/Assets.xcassets/AppIcon.appiconset'
for n in (16, 32, 64, 128, 256, 512, 1024):
    mac.resize((n, n), Image.LANCZOS).save(f'{macd}/app_icon_{n}.png')
res = 'android/app/src/main/res'
for d, n in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    os.makedirs(f'{res}/mipmap-{d}', exist_ok=True)
    base.resize((n, n), Image.LANCZOS).save(f'{res}/mipmap-{d}/ic_launcher.png')
    front.resize((n * 108 // 48, n * 108 // 48), Image.LANCZOS).save(f'{res}/mipmap-{d}/ic_launcher_foreground.png')
os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n  <background android:drawable="@color/ic_launcher_background"/>\n  <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n  <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
open(f'{res}/values/ic_launcher_background.xml', 'w').write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n  <color name="ic_launcher_background">#141413</color>\n</resources>\n')
print('ícones gravados')
