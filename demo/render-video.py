#!/usr/bin/env python3
"""Render a `script` recording (typescript + timing) to an MP4.

Usage: render-video.py TIMING TYPESCRIPT OUT.mp4 [--cols 120 --rows 40 --max-pause 2]

Needs: pip install pyte pillow imageio-ffmpeg
Pauses longer than --max-pause seconds (for example waiting on the model)
are shortened to that length so the video stays watchable.
"""
import argparse
import subprocess

import imageio_ffmpeg
import pyte
from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
BG = (30, 30, 46)
FG = (205, 214, 244)
PALETTE = {
    "black": (69, 71, 90), "red": (243, 139, 168), "green": (166, 227, 161),
    "brown": (249, 226, 175), "yellow": (249, 226, 175), "blue": (137, 180, 250),
    "magenta": (245, 194, 231), "cyan": (148, 226, 213), "white": (186, 194, 222),
    "brightblack": (88, 91, 112), "brightred": (243, 139, 168), "brightgreen": (166, 227, 161),
    "brightyellow": (249, 226, 175), "brightblue": (137, 180, 250), "brightmagenta": (245, 194, 231),
    "brightcyan": (148, 226, 213), "brightwhite": (166, 173, 200),
}


def color(name, default):
    if name == "default":
        return default
    if name in PALETTE:
        return PALETTE[name]
    if len(name) == 6:
        try:
            return tuple(int(name[i:i + 2], 16) for i in (0, 2, 4))
        except ValueError:
            pass
    return default


def chunks(timing_path, script_path):
    data = open(script_path, "rb").read()
    pos = data.index(b"\n") + 1  # skip the "Script started" header
    for line in open(timing_path):
        delay, n = line.split()[:2]
        n = int(n)
        yield float(delay), data[pos:pos + n]
        pos += n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("timing")
    ap.add_argument("typescript")
    ap.add_argument("out")
    ap.add_argument("--cols", type=int, default=120)
    ap.add_argument("--rows", type=int, default=40)
    ap.add_argument("--max-pause", type=float, default=2.0)
    ap.add_argument("--fps", type=int, default=15)
    ap.add_argument("--tail", type=float, default=4.0, help="seconds to hold the last frame")
    args = ap.parse_args()

    font = ImageFont.truetype(FONT, 15)
    bold = ImageFont.truetype(FONT_BOLD, 15)
    cw = round(font.getlength("M"))
    ch = 19
    pad = 16
    width = (args.cols * cw + 2 * pad + 1) // 2 * 2
    height = (args.rows * ch + 2 * pad + 1) // 2 * 2

    screen = pyte.Screen(args.cols, args.rows)
    stream = pyte.ByteStream(screen)

    def render():
        img = Image.new("RGB", (width, height), BG)
        d = ImageDraw.Draw(img)
        for y in range(args.rows):
            row = screen.buffer[y]
            for x in range(args.cols):
                c = row[x]
                fg, bg = color(c.fg, FG), color(c.bg, BG)
                if c.reverse:
                    fg, bg = bg, fg
                px, py = pad + x * cw, pad + y * ch
                if bg != BG:
                    d.rectangle([px, py, px + cw - 1, py + ch - 1], fill=bg)
                if c.data.strip():
                    d.text((px, py + 1), c.data, font=bold if c.bold else font, fill=fg)
        if not screen.cursor.hidden:
            px, py = pad + screen.cursor.x * cw, pad + screen.cursor.y * ch
            d.rectangle([px, py, px + cw - 1, py + ch - 1], fill=(180, 190, 254))
        return img.tobytes()

    ffmpeg = subprocess.Popen(
        [imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error",
         "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{width}x{height}", "-r", str(args.fps), "-i", "-",
         "-c:v", "libx264", "-pix_fmt", "yuv420p", "-preset", "slow", "-crf", "20",
         "-movflags", "+faststart", args.out],
        stdin=subprocess.PIPE)

    step = 1 / args.fps
    clock = 0.0        # video time reached by the input so far
    written = 0        # frames written
    frame = render()
    for delay, data in chunks(args.timing, args.typescript):
        clock += min(delay, args.max_pause)
        # Emit frames showing the screen as it was before this chunk.
        while written * step < clock:
            ffmpeg.stdin.write(frame)
            written += 1
        stream.feed(data)
        frame = render()
    for _ in range(int(args.tail * args.fps)):
        ffmpeg.stdin.write(frame)
        written += 1
    ffmpeg.stdin.close()
    ffmpeg.wait()
    print(f"{args.out}: {width}x{height}, {written / args.fps:.1f}s")


if __name__ == "__main__":
    main()
