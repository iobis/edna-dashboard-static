"""Post-process exported species.json files: point gallery images at the .webp
version when one exists in public/images/gallery (the original data references a
mix of .jpg/.jpeg/.png and .webp files). Run from the project root:
    python3 export/fix_images.py
"""
import glob
import json
import os

changed = missing = 0
for f in glob.glob('public/data/sites/*/species.json'):
    species = json.load(open(f))
    for s in species:
        img = s.get('img')
        if not img or img.startswith('http'):
            continue
        webp = os.path.splitext(img)[0] + '.webp'
        if img != webp and os.path.exists(os.path.join('public', webp)):
            s['img'] = webp
            changed += 1
        elif not os.path.exists(os.path.join('public', s['img'])):
            s['img'] = None
            missing += 1
    json.dump(species, open(f, 'w'), ensure_ascii=False, separators=(',', ':'))
print(f'rewrote {changed} image paths to .webp, {missing} missing images fall back to placeholders')
