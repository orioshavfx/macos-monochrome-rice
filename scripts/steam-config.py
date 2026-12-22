#!/usr/bin/env python3
"""Changes Millennium's config.json, keeping everything else in it. Only while Steam is closed:
Millennium writes the file when Steam quits.

  steam-config.py CONFIG_JSON theme FOLDER    make this the active theme
  steam-config.py CONFIG_JSON plugin NAME     enable this plugin
"""
import json
import os
import sys


def main(path, what, name):
    data = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    if what == "theme":
        data.setdefault("themes", {})["activeTheme"] = name
    elif what == "plugin":
        enabled = data.setdefault("plugins", {}).setdefault("enabledPlugins", [])
        if name not in enabled:
            enabled.append(name)
    else:
        sys.exit(__doc__)
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path + ".rice-new", "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
    os.replace(path + ".rice-new", path)


if __name__ == "__main__":
    main(*sys.argv[1:]) if len(sys.argv) == 4 else sys.exit(__doc__)
