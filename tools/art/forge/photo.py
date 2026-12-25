"""Photographs figures in the studio. Overwrites its pictures; removes nothing."""
import os, resource, subprocess

resource.setrlimit(resource.RLIMIT_STACK, (65536 * 1024, resource.getrlimit(resource.RLIMIT_STACK)[1]))
env = dict(os.environ, LD_LIBRARY_PATH="/opt/godot44/usr/lib/x86_64-linux-gnu")


def shoot(out, figures, cam, size, extra=("--studio=1", "--exp=0.88")):
    cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", "/opt/godot44/usr/bin/godot",
           "--rendering-method", "mobile", "--rendering-driver", "vulkan", "--audio-driver", "Dummy",
           "--resolution", size, "--fixed-fps", "30", "res://look.tscn", "--", *extra,
           "--f=" + figures, "--cam=" + cam, "--out=" + out]
    for _ in range(3):
        r = subprocess.run(cmd, cwd="/home/claude/realm/game", env=env, capture_output=True, text=True, timeout=120)
        if "SCRIPT ERROR" not in r.stdout + r.stderr and os.path.exists(out):
            return print("ok", out)
    print("failed", out)


if __name__ == "__main__":
    shoot("/tmp/set0.png", "tank_kaeln:0:0:192:Idle_Shield_Loop:0.4", "0.0,1.3,7,0.0,1.10,0,17", "1000x900")
    shoot("/tmp/set1.png", "swift_lyran:0:0:184:Sword_Idle:0.4", "0.1,1.3,7,0.1,0.90,0,17", "1000x900")
    shoot("/tmp/set2.png", "mage_arian:0:0:178:Idle_Loop:0.4", "-0.1,1.3,7,-0.1,1.10,0,17", "1000x900")
    shoot("/tmp/set3.png", "great_dornn:0:0:172:Sword_Idle:0.4", "-0.18,1.3,7,-0.18,1.10,0,17", "1000x900")
