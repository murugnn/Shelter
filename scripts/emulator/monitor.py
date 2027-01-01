"""Used by logs.sh. Shows relevant system logs, and the progress of a rebuild.

Shelter logs nothing about rebuilds on purpose. Its debug build allows us to read the state it
saves anyway, so this needs no change to the app."""
import json
import re
import subprocess
import sys
import threading
import time

ADB, SERIAL, PATH = sys.argv[1:]
PKG = "net.typeblog.shelter"
BUSY = ("SCANNING", "PREPARING", "STAGING", "VERIFYING", "REMOVAL", "WAITING", "PROFILE_REMOVED",
        "PROVISIONING", "AWAITING_PROVISIONING", "RESTORING")
# Everything from these...
TAGS = re.compile(r"(ManagedProvisioning|AndroidRuntime|DevicePolicyManager|PackageInstallerSession|"
                  r"PackageInstaller|UserController|UserManagerService|MainActivity|FileShuttleService)\s*:")
# ...and from anything else if it is about us
ABOUT = re.compile(r"net\.typeblog\.shelter|com\.shelter\.sample|managed.?profile|Removing user|wipe", re.I)
NOISE = re.compile(r"AppsFilter|Calling main entry|Shutting down VM|START com.android.internal|"
                   r"boot image|lock profiling|InputMethod|ImeTracker|CoreBackPreview|WindowManager|"
                   r"InputManager|InputDispatcher|ViewRoot|BLASTBuffer|SurfaceFlinger|uiautomator", re.I)
SECRET = re.compile(r"((?:auth_key|signature|token|password)\W{1,4})[\w+/=-]+", re.I)

out = open(PATH, "a", buffering=1)
lock = threading.Lock()
status = ""


def show(line, color=""):
    line = SECRET.sub(r"\1<hidden>", line)
    with lock:
        out.write(line + "\n")
        print("\r\033[K" + (f"\033[{color}m{line}\033[0m" if color else line))
        if status and sys.stdout.isatty():
            print(status, end="", flush=True)


def adb(*args, **kw):
    return [ADB, "-s", SERIAL, *args]


def logcat():
    while True:
        p = subprocess.Popen(adb("logcat", "-v", "time", "-T", "1"), stdout=subprocess.PIPE,
                             stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, text=True, errors="replace")
        for line in p.stdout:
            line = line.rstrip()
            crash = "AndroidRuntime" in line and re.search(r"\bE/", line)
            if crash or ((TAGS.search(line) or ABOUT.search(line)) and not NOISE.search(line)):
                show(line[:240], "31" if crash else "2")
        time.sleep(2)


def read_operation():
    p = subprocess.run(adb("shell", "run-as", PKG, "cat", "no_backup/rebuild/operation.json"),
                       capture_output=True, stdin=subprocess.DEVNULL, timeout=10)
    try:
        return json.loads(p.stdout.decode().split("\n", 1)[1])
    except (ValueError, IndexError):
        return None


def main():
    global status
    threading.Thread(target=logcat, daemon=True).start()
    show(f"Watching {SERIAL}. Saved to {PATH}", "1;34")
    op_id = state = None
    apps = {}
    began = mark = None
    while True:
        try:
            op = read_operation()
        except subprocess.TimeoutExpired:
            op = None
        now = time.time()
        if op:
            if op["id"] != op_id:
                op_id, state, apps, began = op["id"], None, {}, None
                show("[rebuild] new operation", "1;32")
            if op["state"] != state:
                took = f" (after {now - mark:.1f} s)" if state and mark else ""
                state, mark = op["state"], now
                if state == "REMOVAL_REQUESTED" or (began is None and op.get("consentAt", 0) > 0):
                    began = op.get("consentAt", 0) / 1000 or now
                error = op.get("error", "NONE")
                show(f"[rebuild] {state}{took}" + ("" if error == "NONE" else f"  {error}"), "1;32")
            for a in op.get("apps", []):
                name, s = a.get("label") or a.get("packageName"), a.get("status")
                if apps.get(name) != s:
                    if name in apps:
                        show(f"[rebuild]   {name}: {s}", "32")
                    apps[name] = s
        elif op_id:
            show("[rebuild] closed", "1;32")
            op_id = state = None
        busy = state and state.startswith(BUSY)
        status = f"\033[1;33m>> {state}  {now - (began or mark):.0f} s\033[0m" if busy else ""
        if sys.stdout.isatty():
            with lock:
                print("\r\033[K" + status, end="", flush=True)
        time.sleep(0.5 if busy else 1)


try:
    main()
except KeyboardInterrupt:
    print(f"\nSaved to {PATH}")
