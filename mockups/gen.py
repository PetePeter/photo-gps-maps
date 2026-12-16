import base64,sys
d=lambda f:"data:image/jpeg;base64,"+base64.b64encode(open(f,'rb').read()).decode()
opts=[('a','A — Classic pin','Google-style red pin. Instantly reads as "maps". Cleanest at 16px.'),
      ('b','B — Photo + pin','Landscape photo with pin overlay. Says "this photo\'s location". Busier at 16px.'),
      ('c','C — Folded map + pin','Paper map with pin. Most "map" looking, Google blue/red.')]
def menu(k,theme):
    bg,fg,sub,hov,brd=('#f9f9f9','#1a1a1a','#666','#e9e9e9','#e0e0e0') if theme=='l' else ('#2c2c2c','#f0f0f0','#aaa','#3a3a3a','#444')
    tb=''.join(f'<span class="tb" style="color:{fg}">{s}</span>' for s in ['✂','⧉','✎','⤴','🗑'])
    item=lambda ic,t,h=False:f'<div class="it" style="background:{hov if h else "transparent"}">{ic}<span>{t}</span></div>'
    gl=lambda s:f'<span class="gl" style="color:{sub}">{s}</span>'
    mine=f'<img class="ic" src="{d(k+"-"+theme+".jpg")}">'
    return f'''<div class="menu" style="background:{bg};color:{fg};border-color:{brd}">
<div class="tbr" style="border-color:{brd}">{tb}</div>
{item(gl("▢"),"Open")}{item(gl("↗"),"Open with")}{item(mine,"Open in Google Maps",True)}{item(gl("⭐"),"Add to Favorites")}
{item(gl("🗜"),"Compress to ZIP file")}{item(gl("⎘"),"Copy as path")}
<div class="sep" style="background:{brd}"></div>{item(gl("⋯"),"Show more options")}</div>'''
cards=''
for k,t,desc in opts:
    cards+=f'''<section><h2>{t}</h2><p>{desc}</p>
<div class="row"><div class="big"><img src="{d(k+"-l.jpg")}" width="64"><img src="{d(k+"-l.jpg")}" width="32"><img src="{d(k+"-l.jpg")}" width="16"></div>
<div class="file"><img src="{d("photo.jpg")}"><div>IMG_2041.jpg</div></div>{menu(k,"l")}{menu(k,"d")}</div></section>'''
print(f'''<!doctype html><html><head><meta charset="utf-8"><style>
body{{font-family:"Segoe UI Variable","Segoe UI",sans-serif;background:#eef1f5;margin:24px;color:#222}}
h1{{font-size:20px;font-weight:600}} h2{{font-size:16px;font-weight:600;margin:0 0 4px}} p{{font-size:13px;color:#555;margin:0 0 12px}}
section{{background:#fff;border-radius:10px;padding:16px;margin-bottom:16px;box-shadow:0 1px 3px #0001}}
.row{{display:flex;gap:20px;align-items:flex-start;flex-wrap:wrap}}
.big{{display:flex;gap:12px;align-items:end;padding:10px;background:#f9f9f9;border-radius:8px}}
.file{{text-align:center;font-size:12px}} .file img{{width:120px;border-radius:4px;outline:2px solid #4c9be8;outline-offset:2px}}
.menu{{width:250px;border:1px solid;border-radius:8px;padding:4px;font-size:13px;box-shadow:0 8px 16px #0003}}
.tbr{{display:flex;justify-content:space-around;padding:6px 0 8px;border-bottom:1px solid;margin-bottom:4px}} .tb{{font-size:15px}}
.it{{display:flex;align-items:center;gap:12px;padding:7px 10px;border-radius:4px}}
.ic{{width:16px;height:16px}} .gl{{width:16px;text-align:center;font-size:13px}} .sep{{height:1px;margin:4px 0}}
</style></head><body><h1>Open in Google Maps — icon options (Win11 menu, light &amp; dark)</h1>{cards}</body></html>''')
