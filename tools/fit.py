#!/usr/bin/env python3
"""Measure at which scale the game draws a task's template(s).
usage: fit.py APP_DIR SCREEN_1280x720.png TASK [TASK ...]      (needs opencv)
Prints, per template: score at 1.0, best scale and score, and the overrides.json key to add."""
import json, pathlib, sys
import cv2

app, shot, names = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3:]
R = app / "resource"
tasks = {}
for f in [*sorted((R / "tasks").rglob("*.json")), *sorted((R / "global/YoStarEN/resource/tasks").rglob("*.json"))]:
    try:
        for k, v in json.loads(f.read_text(encoding="utf-8")).items():
            if isinstance(v, dict):
                tasks[k] = {**tasks.get(k, {}), **v}
    except (ValueError, UnicodeDecodeError):
        pass
files = {}
for root in (R / "template", R / "global/YoStarEN/resource/template"):  # EN last: wins
    for p in root.rglob("*.png"):
        files[p.name] = (root, p)
img = cv2.imread(shot)
assert img.shape[:2] == (720, 1280), "screenshot must be 1280x720 (grim -s 0.6667 at 1080p)"
for name in names:
    t = tasks.get(name.split("@")[-1], {}) | tasks.get(name, {})
    tpl = t.get("template", name.split("@")[-1] + ".png")
    x, y, w, h = t.get("roi", [0, 0, 1280, 720])
    pad = 40
    x0, y0 = max(0, x - pad), max(0, y - pad)
    roi = img[y0:min(720, y + h + pad), x0:min(1280, x + w + pad)]
    for tn in [tpl] if isinstance(tpl, str) else tpl:
        if pathlib.Path(tn).name not in files:
            print(name, tn, "template file not found"); continue
        root, p = files[pathlib.Path(tn).name]
        t_img = cv2.imread(str(p))
        res = []
        for s in [i / 100 for i in range(80, 113)]:
            ti = cv2.resize(t_img, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
            if ti.shape[0] > roi.shape[0] or ti.shape[1] > roi.shape[1]:
                continue
            _, mx, _, loc = cv2.minMaxLoc(cv2.matchTemplate(roi, ti, cv2.TM_CCOEFF_NORMED))
            res.append((round(mx, 3), s, (loc[0] + x0, loc[1] + y0)))
        at1 = next((r[0] for r in res if r[1] == 1.0), None)
        best = max(res)
        key = str(p.relative_to(root))
        print(f"{name:28} {tn:40} @1.0={at1}  best={best[0]} x{best[1]} at {best[2]}  roi={[x,y,w,h]}  -> \"{key}\": {best[1]}")
