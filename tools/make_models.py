#!/usr/bin/env python3
"""Writes data/models.txt from the catalog of https://github.com/mintdotgg/free-3d-models (models and catalog: CC0).
One line for each model: name|kind|where the file is|name of its page, if that's written differently

  git clone --depth 1 https://github.com/mintdotgg/free-3d-models
  python3 tools/make_models.py free-3d-models/catalog.json
"""
import base64, json, re, sys

FILES = "https://cdn.mint.gg/owned-artifacts/"


def main():
    models = json.load(open(sys.argv[1], encoding="utf-8"))
    kinds = sorted({m["categoryName"] for m in models})
    out = ["#" + "|".join(kinds)]
    for m in sorted(models, key=lambda m: m["name"]):
        if not m["glbUrl"].startswith(FILES) or "|" in m["name"] or m["glbBytes"] > 8_000_000:
            continue
        there = m["glbUrl"][len(FILES):]
        if not re.fullmatch(r"[0-9a-f]{64}", there):
            continue
        plain = re.sub(r"[^a-z0-9]+", "-", m["name"].lower()).strip("-")
        out.append("|".join([m["name"], str(kinds.index(m["categoryName"])), base64.urlsafe_b64encode(bytes.fromhex(there)).decode().rstrip("="), "" if plain == m["slug"] else m["slug"]]))
    open("data/models.txt", "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
    print(len(out) - 1, "models")


main()
