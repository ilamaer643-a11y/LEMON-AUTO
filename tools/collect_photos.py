import json, io, time, hashlib, re, html
from pathlib import Path
import requests
from PIL import Image, ImageOps

def fingerprint(im):
    a=list(im.convert('L').resize((9,8)).getdata())
    return sum((a[y*9+x]>a[y*9+x+1]) << (y*8+x) for y in range(8) for x in range(8))

def normalize(value):
    return re.sub(r'[^a-z0-9а-я]+',' ',value.lower()).strip()

def matches(title, car):
    t=' '+normalize(title)+' '
    brand=normalize(car['brand'])
    aliases={'lada':['lada','vaz','ваз','лада'],'mercedes-benz':['mercedes','mercedes benz'],'volkswagen':['volkswagen','vw']}
    brands=aliases.get(brand,[brand])
    model=normalize(car['model'])
    return any(' '+b+' ' in t for b in brands) and ' '+model+' ' in t

def angle(title):
    t=title.lower()
    for key,words in [('interior',('interior','cockpit','dashboard','salon')),('rear',('rear','heck','back view')),('side',('side','profile','seite')),('front',('front','vorne'))]:
        if any(w in t for w in words): return key
    return 'unknown'


out=Path("data/photos")
out.mkdir(parents=True,exist_ok=True)
manifest=out/"index.json"
index=json.loads(manifest.read_text()) if manifest.exists() else {}
session=requests.Session()
session.headers["User-Agent"]="LEMON-AUTO photo collector/0.1 (https://github.com/ilamaer643-a11y/LEMON-AUTO)"
catalog=json.loads(Path("data/car_catalog.json").read_text())
catalog.append({"brand":"Ferrari","model":"296 GTB"})
for car in catalog:
    name=car["brand"]+" "+car["model"]
    records=index.setdefault(name,[])
    clean=[]
    hashes=[]
    for record in records:
        path=out/record['path'].split('/')[-1]
        if not path.is_file(): continue
        if not matches(record['title'],car): continue
        try:
            with Image.open(path) as im: h=fingerprint(im)
        except Exception: continue
        if any((h^old).bit_count()<=5 for old in hashes): continue
        hashes.append(h)
        record['angle']=angle(record['title'])
        clean.append(record)
    records[:]=clean
    if len(records)>=15: continue
    search=name if car["brand"]!="LADA" else "Lada "+car["model"]
    try:
        response=session.get("https://commons.wikimedia.org/w/api.php",params={"action":"query","format":"json","generator":"search","gsrsearch":'"'+search+'" filetype:bitmap',"gsrnamespace":6,"gsrlimit":50,"prop":"imageinfo","iiprop":"url|extmetadata|mime|sha1","iiurlwidth":800,"iiextmetadatafilter":"LicenseShortName|LicenseUrl|Artist|Attribution|Restrictions"},timeout=40)
        response.raise_for_status()
        pages=response.json().get("query",{}).get("pages",{})
        candidates=[p for p in pages.values() if matches(p['title'],car)]
        while candidates:
            counts={a:sum(r.get('angle')==a for r in records) for a in ('front','rear','side','interior','unknown')}
            candidates.sort(key=lambda x:(angle(x['title'])=='unknown',counts[angle(x['title'])],x.get('index',999)))
            page=candidates.pop(0)
            if len(records)>=15: break
            info=page["imageinfo"][0]
            meta=info.get("extmetadata",{})
            def field(k): return html.unescape(re.sub("<[^>]+>","",meta.get(k,{}).get("value",""))).strip()
            license=field("LicenseShortName")
            if not (license in ("CC0","Public domain") or re.fullmatch(r"CC BY [1-4]\.0",license)): continue
            if field("Restrictions"): continue
            author=field("Attribution") or field("Artist")
            if license.startswith("CC BY") and (not author or not field("LicenseUrl")): continue
            if info.get("mime") not in ("image/jpeg","image/png","image/webp"): continue
            if any(x["sha1"]==info["sha1"] for x in records): continue
            time.sleep(1)
            raw=session.get(info.get("thumburl",info["url"]),timeout=45)
            raw.raise_for_status()
            image=ImageOps.exif_transpose(Image.open(io.BytesIO(raw.content))).convert("RGB")
            image.thumbnail((800,600))
            if min(image.size)<200: continue
            h=fingerprint(image)
            if any((h^old).bit_count()<=5 for old in hashes): continue
            hashes.append(h)
            filename=hashlib.sha256((name+info["sha1"]).encode()).hexdigest()[:24]+".webp"
            image.save(out/filename,"WEBP",quality=75)
            records.append({"path":"res://data/photos/"+filename,"title":page["title"],"angle":angle(page["title"]),"match_review":"title_match_visual_review_pending","author":author,"license":license,"license_url":field("LicenseUrl"),"source":info["descriptionurl"],"sha1":info["sha1"],"changes":"Resized and converted to WebP; model match pending review"})
            manifest.write_text(json.dumps(index,ensure_ascii=False,indent=2))
    except Exception as exc:
        print(name,exc,flush=True)
    print(name,len(records),flush=True)
    time.sleep(1)
manifest.write_text(json.dumps(index,ensure_ascii=False,indent=2))
used={r["path"].split("/")[-1] for records in index.values() for r in records}
for path in out.glob("*.webp"):
    if path.name not in used: path.unlink()
print("Photos:",sum(map(len,index.values())))
print("Models with photos:",sum(bool(v) for v in index.values()))
