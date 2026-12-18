#!/usr/bin/env python3
"""The EN PC client draws parts of its UI smaller than MAA's EN templates (captured on mobile).
For each template in overrides.json write a scaled copy <name>-pc.png into OUT/resource/template and
re-declare every task that uses the template with the copy appended (MAA binds template files when a
layer's tasks load, so the copy alone is not enough).
usage: gen_overrides.py APP_DIR OVERRIDES_JSON OUT_DIR      (needs opencv)"""
import json, pathlib, shutil, sys
import cv2

app, spec_path, out = map(pathlib.Path, sys.argv[1:4])
spec = {k: v for k, v in json.loads(spec_path.read_text()).items() if not k.startswith("_")}
base_t = app / "resource/template"
en_t = app / "resource/global/YoStarEN/resource/template"
shutil.rmtree(out / "resource", ignore_errors=True)
# "*": default scale for every template not listed
default = spec.pop("*", None)
if default:
    every = {str(p.relative_to(base_t)) for p in base_t.rglob("*.png")} | {str(p.relative_to(en_t)) for p in en_t.rglob("*.png")}
    every = {r for r in every if not r.startswith("items/")}  # item icons go through item_index.json, not tasks
    for rel in every:
        if not rel[:-4].endswith(("-pc", "-90")) and rel not in spec:
            spec[rel] = default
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
            tasks[name] = merged
tdir = out / "resource/tasks"
tdir.mkdir(parents=True, exist_ok=True)
(tdir / "pc-overrides.json").write_text(json.dumps(tasks, ensure_ascii=False, indent=4), encoding="utf-8")
print(len(spec), "templates,", len(tasks), "tasks:", ", ".join(sorted(tasks)))
