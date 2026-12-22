#!/usr/bin/env python3
"""Builds steam/theme from steam/src. Only needed after editing src: the result is committed.

  build.py MILLENNIUM_CHECKOUT

In src, $(Name) and $(Name@Other) stand for a Steam class: Name from the module that also has Other.
Steam's real class names are hashes that change with its updates. Millennium knows the current ones by
name, and translates the names of an older client (build 11255874) in themes to them; this writes those.
"""
import base64
import glob
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
TOKEN = re.compile(r"\$\(([\w-]+)(?:@([\w-]+))?\)")


def main(millennium):
    text = open(millennium + "/src/typescript/sdk/src/sharedjscontext/class-map-data.ts", encoding="utf-8").read()
    modules = [json.loads(m) for m in re.findall(r'\{ n: "[^"]*", v: (\{.*?\}) \}', text)]
    newest = sorted(glob.glob(millennium + "/src/class_maps/*.json"))[-1]
    old = {new: name for name, new in json.load(open(newest, encoding="utf-8"))["map"].items()}

    def resolve(m):
        name, other = m[1], m[2]
        hits = sorted({old.get(v[name], v[name]) for v in modules if name in v and (not other or other in v)})
        if not hits:
            sys.exit("no Steam class for %s" % m[0])
        return hits

    out = ROOT + "/theme"
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    built = {}
    for path in sorted(glob.glob(ROOT + "/src/*")):
        src = open(path, encoding="utf-8").read()
        # ".$(X)" becomes ".hash", or ":is(.a, .b)" when several modules match
        src = re.sub(r"\.(%s)" % TOKEN.pattern, lambda m: (lambda h: "." + h[0] if len(h) == 1 else ":is(%s)" % ", ".join("." + x for x in h))(resolve(TOKEN.match(m[1]))), src)
        built[os.path.basename(path)] = src
    # "@file name" in a script becomes that file in base64 (main.js sends some to the store page)
    for name, src in built.items():
        src = re.sub(r"'@file ([\w.]+)'", lambda m: "'" + base64.b64encode(built[m[1]].encode()).decode() + "'", src)
        src = src.replace('@version', json.loads(built['skin.json'])['version'])
        open(out + "/" + name, "w", encoding="utf-8").write(src)
    print("built", ", ".join(sorted(os.listdir(out))))


if __name__ == "__main__":
    main(sys.argv[1]) if len(sys.argv) == 2 else sys.exit(__doc__)
