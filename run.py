#!/usr/bin/env python3
"""Drive MaaCore against Arknights in the hidden labwc desktop.

usage: run.py [TASK ...]      run the given task names from tasks.json (default: all, in order)
       run.py --shot OUT.png  connect, save one MAA screenshot, exit
"""
import json, os, pathlib, sys, threading

HERE = pathlib.Path(__file__).resolve().parent
APP = HERE / "app"
sys.path.insert(0, str(APP / "Python"))
from asst.asst import Asst  # noqa: E402
from asst.utils import InstanceOptionType, Message  # noqa: E402

done = threading.Event()
failed = []

QUIET = {Message.SubTaskStart, Message.SubTaskCompleted, Message.SubTaskExtraInfo, Message.AsyncCallInfo}


@Asst.CallBackType
def on_msg(msg, details, _arg):
    m = Message(msg)
    d = json.loads(details.decode("utf-8"))
    if m == Message.TaskChainError:  # SubTaskErrors are retries MAA recovers from
        failed.append(d.get("taskchain"))
    if m in QUIET and m != Message.SubTaskExtraInfo:
        return
    if m == Message.SubTaskExtraInfo:
        what = d.get("what")
        if what in ("StageDrops", "RecruitResult", "RecruitTagsDetected", "SanityBeforeStage", "UseMedicine", "EnterFacility"):
            print(f"  {what}: {json.dumps(d.get('details'), ensure_ascii=False)[:200]}", flush=True)
        return
    print(m.name, {k: d[k] for k in ("taskchain", "what", "why", "details") if k in d}, flush=True)
    if m in (Message.AllTasksCompleted,):
        done.set()


def wl_socket():
    run = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    path = pathlib.Path(run) / "wayland-maa"
    if not path.exists():
        sys.exit("hidden desktop not running (./nest.sh)")
    return str(path.resolve())


def main():
    args = sys.argv[1:]
    Asst.load(path=APP, user_dir=HERE / "logs")
    Asst.load(path=APP, incremental_path=APP / "resource" / "global" / "YoStarEN")
    # scaled -pc templates for the EN PC client (tools/gen_overrides.py); Asst.load would reload the base first
    if (HERE / "overrides" / "resource").is_dir() and not os.environ.get("MAA_NO_OVERRIDES"):
        Asst._Asst__lib.AsstLoadResource(str(HERE / "overrides").encode())
    asst = Asst(callback=on_msg)
    asst.set_instance_option(InstanceOptionType.touch_type, "MaaFw")
    Asst.set_connection_extras("MaaFw", {
        "control_unit": "MaaLinuxControlUnit",
        "target_is_pc": True,
        "screencap_method": 1,  # wlroots
        "input_method": 1,      # wlroots virtual pointer
        "wlr_socket_path": wl_socket(),
    })
    if not asst.connect("N/A", "N/A", "N/A"):
        sys.exit("connect failed (see logs/debug/asst.log)")
    print("connected", flush=True)

    if args[:1] == ["--shot"]:
        img = asst.get_image(1 << 25)
        pathlib.Path(args[1]).write_bytes(img or b"")
        print("saved", args[1], len(img or b""))
        return

    tasks = json.loads((HERE / "tasks.json").read_text())
    for name, params in tasks:
        if not args or name in args:
            asst.append_task(name, params)
    asst.start()
    try:
        done.wait()
    except KeyboardInterrupt:
        asst.stop()
    print("failed chains:", failed or "none")


if __name__ == "__main__":
    main()
