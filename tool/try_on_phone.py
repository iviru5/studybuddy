"""Installs the release app on an emulator and uses it like a person would.

Checks what the other tests can't: that Android really keeps the timer running,
and that the break reminder arrives while the app is in the background.
"""
import os
import re
import subprocess
import sys
import time

APP = "com.studybuddy.studybuddy"
OUT = "phone-screens"


def adb(*args, check=True):
    r = subprocess.run(["adb", *args], capture_output=True, timeout=120)
    if check and r.returncode:
        raise SystemExit(f"adb {' '.join(args)} failed: {r.stdout.decode()}{r.stderr.decode()}")
    return r.stdout


def shell(cmd, check=True):
    return adb("shell", cmd, check=check).decode(errors="replace")


def shot(name):
    with open(f"{OUT}/{name}.png", "wb") as f:
        f.write(adb("exec-out", "screencap", "-p"))


def screen():
    shell("uiautomator dump /sdcard/ui.xml", check=False)
    return shell("cat /sdcard/ui.xml", check=False)


def wait(what, test, seconds=90):
    end = time.time() + seconds
    while time.time() < end:
        found = test()
        if found:
            print("ok:", what, flush=True)
            return found
        time.sleep(1)
    shot("failed")
    print(screen())
    print(adb("logcat", "-d", "-t", "400").decode(errors="replace"))
    raise SystemExit(f"Did not happen: {what}")


def find(label):
    for node in re.findall(r"<node [^>]*>", screen()):
        words = re.findall(r'(?:text|content-desc)="([^"]*)"', node)
        if any(re.fullmatch(label, w) for w in words):
            l, t, r, b = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
            return (l + r) // 2, (t + b) // 2


def tap(label):
    x, y = wait(f"tap {label}", lambda: find(label))
    shell(f"input tap {x} {y}")


def main():
    os.makedirs(OUT, exist_ok=True)
    adb("root", check=False)
    adb("wait-for-device")
    shell("settings put global auto_time 0")
    # A busy emulator's own launcher can hang at first and cover the screen with
    # a dialog. Our app's hangs still fail the run: see the log check at the end.
    shell("settings put global hide_error_dialogs 1")
    shell("am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS", check=False)
    adb("install", "-r", sys.argv[1])
    shell(f"pm grant {APP} android.permission.POST_NOTIFICATIONS")
    adb("logcat", "-c", check=False)
    shell(f"am start -W -n {APP}/.MainActivity")
    tap("Skip")
    time.sleep(1)
    shot("1-home")
    tap("Start")
    wait("the timer runs as a foreground service",
         lambda: "isForeground=true" in shell(f"dumpsys activity services {APP}"))
    time.sleep(2)
    shot("2-studying")

    shell("input keyevent KEYCODE_HOME")
    wait("a break reminder is planned", lambda: "ScheduledNotificationReceiver" in shell("dumpsys alarm"))
    later = (int(shell("date +%s")) + 46 * 60) * 1000
    shell(f"cmd alarm set-time {later}")
    wait("the break reminder arrives", lambda: "Time for a break" in shell("dumpsys notification --noredact"))
    shell("cmd statusbar expand-notifications")
    time.sleep(2)
    shot("3-reminder")
    shell("cmd statusbar collapse")

    shell(f"am start -W -n {APP}/.MainActivity")
    tap("Take a break")
    time.sleep(2)
    shot("4-break")
    wait("pausing ends the service", lambda: "isForeground=true" not in shell(f"dumpsys activity services {APP}"))

    # Turning the phone sideways keeps everything in reach
    shell("settings put system accelerometer_rotation 0")
    shell("settings put system user_rotation 1")
    wait("the screen turns sideways", lambda: re.search(r'rotation="1"', screen()))
    wait("the timer's buttons fit sideways", lambda: find("Keep going") and find("Stop"))
    time.sleep(1)
    shot("5-sideways")
    shell("settings put system user_rotation 0")

    # Closing the app and coming back keeps the time
    shell(f"am force-stop {APP}")
    shell(f"am start -W -n {APP}/.MainActivity")
    tap("Stop")
    wait("46 minutes of points", lambda: find(r"(4[5-9]|[5-9]\d) points\. Open the room shop"))
    shot("6-finished")

    log = adb("logcat", "-d").decode(errors="replace")
    bad = [l for l in log.splitlines() if "FATAL EXCEPTION" in l or "Notification problem" in l or f"ANR in {APP}" in l or
           ("E/flutter" in l or " E flutter" in l)]
    if bad:
        print(log)
        raise SystemExit("Errors in the log:\n" + "\n".join(bad))
    print("All good")


main()
