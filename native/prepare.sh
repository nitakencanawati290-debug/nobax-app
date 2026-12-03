#!/usr/bin/env bash
# Menyiapkan proyek native: config, HTML, nama aplikasi (dipanggil oleh workflow apk-native.yml)
set -e
cd "$(dirname "$0")"
python3 - <<'PY'
import json, os, re, sys
kind = os.environ['KIND']
name = (os.environ.get('APP_NAME') or 'Nobax').strip()[:30] or 'Nobax'
url = (os.environ.get('TARGET_URL') or '').strip()
cfgurl = os.environ.get('CONFIG_URL', '')
mode = 'url' if kind == 'web2apk' else 'html'
if mode == 'url' and not re.match(r'^https?://\S+$', url):
    sys.exit('URL tidak valid untuk web2apk')
cfg = {'mode': mode, 'url': url, 'notify': kind == 'native', 'name': name}
os.makedirs('app/src/main/assets', exist_ok=True)
open('app/src/main/assets/config.json', 'w').write(json.dumps(cfg))
bid = os.environ.get('BUILD_ID', '')
cd = '../uploads/b/' + bid if bid else ''
if mode == 'html':
    src = cd + '/index.html' if cd and os.path.exists(cd + '/index.html') else '../assets/nobax.html'
    h = open(src, encoding='utf-8').read().replace('__NBX_CONFIG__', cfgurl)
    open('app/src/main/assets/index.html', 'w', encoding='utf-8').write(h)
if cd and os.path.exists(cd + '/icon.png'):
    try:
        from PIL import Image
        im = Image.open(cd + '/icon.png').convert('RGBA')
        for dn, sz in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
            os.makedirs('app/src/main/res/mipmap-' + dn, exist_ok=True)
            im.resize((sz, sz), Image.LANCZOS).save('app/src/main/res/mipmap-' + dn + '/ic_launcher.png')
        print('ikon sendiri dipasang')
    except Exception as e:
        print('ikon sendiri gagal:', e)
esc = name.replace('&', '&amp;').replace('<', '&lt;').replace("'", "\\'").replace('"', '\\"')
open('app/src/main/res/values/strings.xml', 'w', encoding='utf-8').write(
    '<resources><string name="app_name">' + esc + '</string></resources>')
safe = re.sub(r'[^A-Za-z0-9._-]+', '-', name).strip('-') or 'nobax'
appid = {'html2apk': 'app.nobax.h2a', 'web2apk': 'app.nobax.w2a', 'native': 'app.nobax.nat'}[kind]
with open(os.environ['GITHUB_ENV'], 'a') as f:
    f.write('APP_ID=' + appid + '\nOUT_APK=' + safe + '-' + kind + '.apk\n')
print('siap:', kind, name, mode)
PY
