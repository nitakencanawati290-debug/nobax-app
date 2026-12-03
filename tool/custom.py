import os, re, shutil

bid = os.environ.get('BUILD_ID', '')
d = 'uploads/b/' + bid
if not bid or not os.path.isdir(d):
    print('tidak ada file unggahan; pakai bawaan')
    raise SystemExit(0)

h = os.path.join(d, 'index.html')
if os.path.exists(h):
    shutil.copy(h, 'assets/nobax.html')
    print('HTML sendiri dipasang')

ic = os.path.join(d, 'icon.png')
if os.path.exists(ic):
    from PIL import Image
    im = Image.open(ic).convert('RGBA')
    big = im.resize((1024, 1024), Image.LANCZOS)
    big.convert('RGB').save('assets/icon.png')
    # ikon adaptif: latar = warna sudut, latar depan = ikon 66%
    bg = big.getpixel((6, 6))[:3]
    hexbg = '#%02x%02x%02x' % bg
    s = int(1024 * 0.66)
    fg = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
    fg.paste(big.resize((s, s), Image.LANCZOS), ((1024 - s) // 2, (1024 - s) // 2))
    fg.save('assets/icon_fg.png')
    y = 'tool/icons/android.yaml'
    if os.path.exists(y):
        t = open(y).read()
        t = re.sub(r'adaptive_icon_background:\s*"[^"]*"', 'adaptive_icon_background: "%s"' % hexbg, t)
        open(y, 'w').write(t)
    for dn, sz in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        p = 'tool/icons/res/mipmap-' + dn
        os.makedirs(p, exist_ok=True)
        im.resize((sz, sz), Image.LANCZOS).convert('RGB').save(p + '/ic_launcher.png')
    print('ikon sendiri dipasang')
