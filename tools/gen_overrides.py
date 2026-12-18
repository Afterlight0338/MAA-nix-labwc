#!/usr/bin/env python3
"""The EN PC client draws parts of its UI smaller than MAA's EN templates (captured on mobile).
For each template in overrides.json write a scaled copy <name>-pc.png into OUT/resource/template and
re-declare every task that uses the template with the copy appended (MAA binds template files when a
layer's tasks load, so the copy alone is not enough).
Output is its own resource layer (OUT/resource/...): load it after YoStarEN with AsstLoadResource(OUT).
It cannot live inside the YoStarEN pack: a task defined twice in one layer makes MAA reject the file.
usage: gen_overrides.py APP_DIR OVERRIDES_JSON OUT_DIR      (needs opencv)"""
import fnmatch, json, pathlib, shutil, sys
import cv2

app, spec_path, out = map(pathlib.Path, sys.argv[1:4])
spec = {k: v for k, v in json.loads(spec_path.read_text()).items() if not k.startswith("_")}  # "_doc", "_tasks"
base_t = app / "resource/template"
en_t = app / "resource/global/YoStarEN/resource/template"
shutil.rmtree(out / "resource", ignore_errors=True)
# "*": default scale for every template not listed
default = spec.pop("*", None)
patterns = {k: spec.pop(k) for k in [k for k in spec if "*" in k]}  # e.g. "infrast/B*.png": 0.94
if default or patterns:
    every = {str(p.relative_to(base_t)) for p in base_t.rglob("*.png")} | {str(p.relative_to(en_t)) for p in en_t.rglob("*.png")}
    every = {r for r in every if not r.startswith("items/")}  # item icons go through item_index.json, not tasks
    for rel in every:
        if rel[:-4].endswith(("-pc", "-90")) or rel in spec:  # never scale our own output
            continue
        hit = next((v for k, v in patterns.items() if fnmatch.fnmatch(rel, k)), default)
        if hit:
            spec[rel] = hit
PAD = 16
renamed, seen_name = {}, {}
for rel in spec:
    n = rel.split("/")[-1]
    seen_name[n] = seen_name.get(n, 0) + 1
for rel, scale in spec.items():
    if scale == 1.0:
        continue
    src = en_t / rel if (en_t / rel).exists() else base_t / rel
    img = cv2.imread(str(src), cv2.IMREAD_UNCHANGED)
    dst_rel = rel[:-4] + "-pc.png"
    dst = out / "resource/template" / dst_rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(dst), cv2.resize(img, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA))
    # tasks name templates by path under template/ ("UiTheme/Default/X.png" is written "Default/X.png"
    # inside UiTheme tasks, bare file names elsewhere): match on any suffix of the path
    parts = rel.split("/")
    for i in range(len(parts) - 1):
        renamed["/".join(parts[i:])] = "/".join(dst_rel.split("/")[i:])
    if seen_name[parts[-1]] == 1:  # bare file names only when unambiguous
        renamed[parts[-1]] = dst_rel.split("/")[-1]

tasks, all_tasks = {}, {}
files = [*sorted((app / "resource/tasks").rglob("*.json")),
         *sorted((app / "resource/global/YoStarEN/resource/tasks").rglob("*.json"))]  # EN last: its tweaks win
for f in files:
    try:
        data = json.loads(f.read_text(encoding="utf-8"))
    except (ValueError, UnicodeDecodeError):
        continue
    for name, t in data.items():
        if not isinstance(t, dict):
            continue
        all_tasks[name] = {**all_tasks.get(name, {}), **t}
        prev = tasks.get(name, {})
        merged = {**prev, **t}
        mtpl = merged.get("template")
        if mtpl is None and merged.get("algorithm", "MatchTemplate") == "MatchTemplate":
            mtpl = name + ".png"  # MAA default: template named after the task
        mtpl = [mtpl] if isinstance(mtpl, str) else list(mtpl or [])
        algo, base_name, hops = merged.get("algorithm"), merged.get("baseTask"), 0
        while algo is None and base_name and hops < 20:  # algorithm may come from baseTask
            algo, base_name, hops = all_tasks.get(base_name, {}).get("algorithm"), all_tasks.get(base_name, {}).get("baseTask"), hops + 1
        if (algo or "MatchTemplate") != "MatchTemplate" or "empty.png" in mtpl or not all(isinstance(x, str) for x in mtpl):
            tasks.pop(name, None)  # FeatureMatch etc. take exactly one template
            continue
        extra = [(i, renamed[x]) for i, x in enumerate(mtpl) if x in renamed and renamed[x] not in mtpl]
        if extra or name in tasks:
            merged["template"] = mtpl + [e for _, e in extra]
            # per-template lists must stay as long as the template list
            for k in ("templThreshold", "method"):
                v = merged.get(k)
                if isinstance(v, list) and len(v) == len(mtpl):
                    merged[k] = v + [v[i] for i, _ in extra]
            roi = merged.get("roi")
            if extra and isinstance(roi, list) and len(roi) == 4:  # smaller UI shifts edges a little: widen the search
                # the smaller UI shrinks toward the screen centre: search the union of the original roi and
                # the roi shrunk the same way, plus a margin
                x, y, w, h = roi
                sc = 0.9  # the common scale; per-template exceptions are close enough for the search area
                cx, cy = 640, 360
                sx, sy = cx + sc * (x - cx), cy + sc * (y - cy)
                x0 = int(max(0, min(x, sx) - PAD)); y0 = int(max(0, min(y, sy) - PAD))
                x1 = int(min(1280, max(x + w, sx + sc * w) + PAD)); y1 = int(min(720, max(y + h, sy + sc * h) + PAD))
                merged["roi"] = [x0, y0, x1 - x0, y1 - y0]
            tasks[name] = merged
# hand-written task tweaks (overrides.json "_tasks"), applied last
for name, t in json.loads(spec_path.read_text()).get("_tasks", {}).items():
    if name.startswith("_"):
        continue
    base = dict(tasks.get(name) or all_tasks.get(name, {}))
    if t.get("algorithm", "MatchTemplate") != "MatchTemplate":
        for k in ("template", "templThreshold", "method", "maskRange", "colorScales"):
            base.pop(k, None)
    tasks[name] = {**base, **t}
tdir = out / "resource/tasks"
tdir.mkdir(parents=True, exist_ok=True)
(tdir / "pc-overrides.json").write_text(json.dumps(tasks, ensure_ascii=False, indent=4), encoding="utf-8")
print(len(spec), "templates,", len(tasks), "tasks:", ", ".join(sorted(tasks)))
