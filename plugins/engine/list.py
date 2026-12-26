#!/usr/bin/env python3
"""The wallpapers of Wallpaper Engine in all Steam folders, one JSON line for each."""
import json, os, re

home = os.path.expanduser("~")
steam = [f"{home}/.local/share/Steam", f"{home}/.steam/steam", f"{home}/.var/app/com.valvesoftware.Steam/.local/share/Steam"]
libraries = {}          # the real path, so that a link does not count twice
for folder in steam:
    libraries[os.path.realpath(folder)] = True
    try:
        with open(f"{folder}/steamapps/libraryfolders.vdf", encoding="utf-8", errors="replace") as f:
            for path in re.findall(r'"path"\s+"((?:[^"\\]|\\.)*)"', f.read()):
                libraries[os.path.realpath(path.replace("\\\\", "\\"))] = True
    except OSError:
        pass

for library in libraries:
    shop = f"{library}/steamapps/workshop/content/431960"
    try:
        names = os.listdir(shop)
    except OSError:
        continue
    for name in names:
        folder = f"{shop}/{name}"
        try:
            with open(f"{folder}/project.json", encoding="utf-8-sig", errors="replace") as f:
                p = json.load(f)
            kind = str(p.get("type", "")).lower()
            if kind not in ("scene", "video", "web"):
                continue
            preview = os.path.basename(str(p.get("preview") or ""))
            file = os.path.normpath(f"{folder}/{p.get('file', '')}")
            print(json.dumps({"id": name, "title": str(p.get("title") or name)[:200], "kind": kind, "folder": folder,
                              "preview": f"{folder}/{preview}" if preview else "",
                              "file": file if kind == "video" and file.startswith(folder + "/") else ""}))
        except (OSError, ValueError, AttributeError):
            continue
