#!/usr/bin/env python3
"""Sets keys in a JSON settings file that may hold comments and trailing commas
(Sublime Text's .sublime-settings, VSCodium's settings.json), changing only those keys.

  editor-setting.py FILE set KEY VALUE...      set "KEY": "VALUE" (pairs; added after the first "{" if missing)
  editor-setting.py FILE add-to-list KEY ITEM  add "ITEM" to the list "KEY": [...] if it is not in it

A missing file is created. Every other line stays as it is. Prints what changed.
"""
import json
import os
import re
import sys


def quoted(text):
    return json.dumps(text, ensure_ascii=False)


def set_key(text, key, value):
    pattern = re.compile(r'("%s"\s*:\s*)"(?:[^"\\]|\\.)*"' % re.escape(key))
    if pattern.search(text):
        new = pattern.sub(lambda m: m.group(1) + quoted(value), text, count=1)
        return new, new != text
    brace = text.find("{")
    if brace < 0:
        return "{\n\t%s: %s,\n}\n" % (quoted(key), quoted(value)), True
    return text[: brace + 1] + "\n\t%s: %s," % (quoted(key), quoted(value)) + text[brace + 1 :], True


def add_to_list(text, key, item):
    m = re.search(r'"%s"\s*:\s*\[' % re.escape(key), text)
    if not m:
        brace = text.find("{")
        line = "\n\t%s: [%s]," % (quoted(key), quoted(item))
        if brace < 0:
            return "{%s\n}\n" % line, True
        return text[: brace + 1] + line + text[brace + 1 :], True
    end = text.find("]", m.end())
    if quoted(item) in text[m.end() : end]:
        return text, False
    return text[: m.end()] + "\n\t\t%s," % quoted(item) + text[m.end() :], True


def main():
    if len(sys.argv) < 5:
        sys.exit(__doc__)
    path, action, args = sys.argv[1], sys.argv[2], sys.argv[3:]
    text = open(path, encoding="utf-8").read() if os.path.exists(path) else "{\n}\n"
    changed = False
    if action == "set":
        if len(args) % 2:
            sys.exit("set needs KEY VALUE pairs")
        for key, value in zip(args[::2], args[1::2]):
            text, c = set_key(text, key, value)
            changed |= c
    elif action == "add-to-list" and len(args) == 2:
        text, changed = add_to_list(text, args[0], args[1])
    else:
        sys.exit(__doc__)
    if changed:
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        print("changed " + path)
    else:
        print("unchanged " + path)


if __name__ == "__main__":
    main()
