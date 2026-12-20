import fcntl
import os
import struct
import subprocess
import sys
import termios
import time
from pathlib import Path


def styled(text, code):
    return f"\033[{code}m{text}\033[0m"


PANEL = 16


def row(text="", code=None, panel=""):
    width = columns - 4 - (PANEL if panel else 0)
    content = text[:width].ljust(width)
    if code:
        content = styled(content, code)
    return f"│ {content}{panel} │"


def label(text):
    return styled(text.ljust(PANEL), "38;5;245")


def background(colors):
    return "".join(styled("Aa", f"48;5;{color}") for color in colors)


def foreground(colors):
    return "".join(styled("Aa", f"1;38;5;{color}") for color in colors)


rows, columns, _, _ = struct.unpack(
    "HHHH", fcntl.ioctl(sys.stdout.fileno(), termios.TIOCGWINSZ, bytes(8))
)
Path(os.environ["SIZE_FILE"]).write_text(f"{columns}x{rows}")

rule = "─" * (columns - 2)
normal, bright = range(8), range(8, 16)
grays = (233, 237, 241, 245, 249, 252, 254, 255)
# Swatches sit right of the text, above the cursor-jump target on row 12.
panel = {
    1: label("background"),
    2: background(normal),
    3: background(bright),
    4: background(grays),
    5: label("foreground"),
    6: foreground(normal),
    7: foreground(bright),
    8: foreground(grays),
}
content = [
    ("$ nix develop", "1;32"),
    ("entering development environment", "38;5;245"),
    ("", None),
    ("GHOSTTY SHADERS", "1;36"),
    ("", None),
    ("target    x86_64-linux", "38;5;81"),
    ("font      FantasqueSansM Nerd Font Mono", "38;5;81"),
    ("size      24", "38;5;81"),
    ("", None),
    ("renderer  OpenGL", "38;5;245"),
    ("status    ready", "1;32"),
]
lines = [f"┌{rule}┐"]
lines += [
    row(text, code, panel.get(index, "")) for index, (text, code) in enumerate(content)
]
lines.extend([row()] * (rows - len(lines) - 2))
lines += [
    row("$", "1;32"),
    f"└{rule}┘",
]


def screenshot(path):
    subprocess.run(
        [os.environ["MAGICK_BIN"], "import", "-window", "root", path],
        check=True,
        timeout=15,
    )


def wait_for_render():
    # Software GL can take seconds to draw the first frame when builds run in parallel.
    deadline = time.monotonic() + 30
    while time.monotonic() < deadline:
        screenshot(shot)
        colors = subprocess.check_output(
            [os.environ["MAGICK_BIN"], "identify", "-format", "%k", str(shot)],
            text=True,
        )
        if int(colors) >= 4:
            return
        time.sleep(0.25)


def jump():
    print("\033[12;48H", end="", flush=True)
    time.sleep(float(os.environ["TRAIL_DELAY"]))
    screenshot(shot)


shot = Path(os.environ["SHOT"])
mode = os.environ["CAPTURE_MODE"]
print("\r\n".join(lines) + "\033[19;4H", end="", flush=True)
wait_for_render()
time.sleep(0.8)
if mode == "video":
    duration = 3
    recording = shot.with_suffix(".tmp.mp4")
    with subprocess.Popen(
        [
            "ffmpeg",
            "-nostdin",
            "-loglevel",
            "error",
            "-f",
            "x11grab",
            "-draw_mouse",
            "0",
            "-video_size",
            os.environ["RESOLUTION"],
            "-framerate",
            "30",
            "-i",
            os.environ["DISPLAY"],
            "-t",
            str(duration),
            "-c:v",
            "libx264",
            "-threads",
            "2",
            "-preset",
            "veryfast",
            "-crf",
            "17",
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            recording,
        ]
    ) as recorder:
        try:
            time.sleep(duration / 2)
            jump()
            if recorder.wait(timeout=15) == 0:
                recording.rename(shot.with_suffix(".mp4"))
        finally:
            if recorder.poll() is None:
                recorder.kill()
else:
    if mode == "original":
        screenshot(shot.with_name("start.png"))
    jump()
