#!/usr/bin/env python3
"""Makes data/furniture.txt: what the 3D models in the Amazon Berkeley Objects are (CC BY 4.0, https://amazon-berkeley-objects.s3.amazonaws.com).

They lie there under numbers only, and what a number is stands in long lists that are too big to ask for in a game. So this keeps
one short line for each: where it lies, and what it is.   python3 tools/make_furniture.py <empty folder for the lists>
"""
import collections, csv, gzip, io, json, os, re, sys, urllib.request

HOME = "https://amazon-berkeley-objects.s3.amazonaws.com/"
DULL = {"CELLULAR_PHONE_CASE", "PORTABLE_ELECTRONIC_DEVICE_COVER", "ACCESSORY_OR_PART_OR_SUPPLY", "RUG", "HARDWARE", "SHEET", "MAT", "OTHER", "HOME", "WALL_ART", "SCREEN_PROTECTOR", "ART_SUPPLIES", "BLANKET",
    "HOME_FURNITURE_AND_DECOR", "FURNITURE", "FURNITURE_COVER", "MATERIAL", "PROFESSIONAL_HEALTHCARE", "SPORTING_GOODS", "AUTO_ACCESSORY", "HOME_BED_AND_BATH", "MULTIPORT_HUB", "CURTAIN"}
PLAIN = {"STOOL_SEATING": "stool", "HOME_MIRROR": "mirror", "LIGHT_FIXTURE": "ceiling lamp", "BEAN_BAG_CHAIR": "bean bag", "CLOTHES_RACK": "clothes rack"}
MOST = 45  # of one color of one sort of thing

def get(path, folder):
    here = os.path.join(folder, path.replace("/", "_"))
    if not os.path.exists(here):
        with urllib.request.urlopen(HOME + path, timeout=300) as r, open(here, "wb") as f:
            f.write(r.read())
    return gzip.open(here, "rb").read()

def english(values):
    for v in values or []:
        if str(v.get("language_tag", "en")).startswith("en"):
            return str(v.get("standardized_values", [v.get("value", "")])[0])
    return ""

def main():
    folder = sys.argv[1]
    there = {}
    for row in csv.DictReader(io.StringIO(get("3dmodels/metadata/3dmodels.csv.gz", folder).decode())):
        there[row["3dmodel_id"]] = [row["path"], int(row["faces"]), min(float(row["extent_x"]), float(row["extent_y"]), float(row["extent_z"]))]
    lines, seen, many = [], set(), collections.Counter()
    for n in "0123456789abcdef":
        for line in get(f"listings/metadata/listings_{n}.json.gz", folder).decode().splitlines():
            it = json.loads(line)
            which = it.get("3dmodel_id")
            if which not in there or which in seen:
                continue
            sort = it["product_type"][0]["value"]
            path, faces, thin = there[which]
            if sort in DULL or faces > 250000 or thin < 0.01:
                continue
            color = re.sub(r"[^A-Za-z ]", "", english(it.get("color"))).strip().lower()
            name = ((color + " ") if color and len(color) < 14 and "multi" not in color else "") + PLAIN.get(sort, sort.replace("_", " ").lower())
            if many[name] >= MOST:
                continue
            seen.add(which)
            many[name] += 1
            lines.append(f"{path}|{name}")
    lines.sort(key=lambda l: l.split("|")[1])
    with open("data/furniture.txt", "w") as f:
        f.write("\n".join(lines) + "\n")
    print(len(lines), "things,", len(many), "names")
    print(collections.Counter(re.sub(r"^\w+ ", "", l.split("|")[1]) for l in lines).most_common(60))

main()
