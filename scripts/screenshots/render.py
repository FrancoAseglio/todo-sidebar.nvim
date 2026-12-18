#!/usr/bin/env python3
"""Render the README screenshots.

Starts Neovim with scripts/screenshots/demo.lua, captures its screen through the
UI protocol (no terminal or screen-recording permission needed) and draws it to
PNG files in assets/screenshots/.

Requirements: Neovim 0.10+, Python 3 with `msgpack` and `pillow`, and a Nerd Font.

    python3 -m venv .venv && .venv/bin/pip install msgpack pillow
    .venv/bin/python scripts/screenshots/render.py

Environment variables:
    SCREENSHOT_FONT_DIR   directory containing HackNerdFontMono-*.ttf
                          (default: ~/Library/Fonts)
"""

import os
import select
import subprocess
import tempfile
import time
from pathlib import Path

import msgpack
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "screenshots"
COLS, ROWS = 120, 32
FONT_SIZE = 24
FONT_DIR = Path(os.environ.get("SCREENSHOT_FONT_DIR", Path.home() / "Library" / "Fonts"))
FALLBACK_FONTS = [
    "/System/Library/Fonts/Menlo.ttc",
    "/System/Library/Fonts/Apple Symbols.ttf",
    "/System/Library/Fonts/Supplemental/Arial Unicode.ttf",
]

# name -> (keys typed after the demo opens, description)
SCENARIOS = {
    "overview": ([], "Sidebar with pinned, done and truncated items"),
    "add": (["a", "Benchmark startup time"], "Adding an item"),
    "help": ([], "Help menu on an empty list"),
}


# ---------------------------------------------------------------------------
# Capturing the screen
# ---------------------------------------------------------------------------


class Screen:
    """Keeps a cell grid up to date from Neovim's `redraw` events (ext_linegrid)."""

    def __init__(self, cols, rows):
        self.cols, self.rows = cols, rows
        self.cells = [[(" ", 0)] * cols for _ in range(rows)]
        self.attrs = {0: {}}
        self.default_fg, self.default_bg = 0xE0E2EA, 0x14161B
        self.cursor = (0, 0)

    def handle(self, name, args):
        handler = getattr(self, "on_" + name, None)
        if handler:
            for arg in args:
                handler(*arg)

    def on_grid_resize(self, _grid, cols, rows):
        self.cols, self.rows = cols, rows
        self.cells = [[(" ", 0)] * cols for _ in range(rows)]

    def on_default_colors_set(self, fg, bg, *_):
        if fg >= 0:
            self.default_fg = fg
        if bg >= 0:
            self.default_bg = bg

    def on_hl_attr_define(self, hl_id, rgb_attr, *_):
        self.attrs[hl_id] = rgb_attr

    def on_grid_clear(self, _grid):
        self.cells = [[(" ", 0)] * self.cols for _ in range(self.rows)]

    def on_grid_cursor_goto(self, _grid, row, col):
        self.cursor = (row, col)

    def on_grid_line(self, _grid, row, col, cells, *_):
        hl_id = 0
        for cell in cells:
            text = cell[0]
            if len(cell) > 1:
                hl_id = cell[1]
            repeat = cell[2] if len(cell) > 2 else 1
            for _ in range(repeat):
                if col < self.cols:
                    self.cells[row][col] = (text, hl_id)
                col += 1

    def on_grid_scroll(self, _grid, top, bot, left, right, rows, _cols):
        region = [line[left:right] for line in self.cells[top:bot]]
        for i in range(top, bot):
            src = i - top + rows
            if 0 <= src < len(region):
                self.cells[i][left:right] = region[src]


class Nvim:
    """Minimal msgpack-RPC client for an embedded Neovim."""

    def __init__(self, env, cwd):
        self.proc = subprocess.Popen(
            ["nvim", "--embed", "-n", "-i", "NONE", "-u", str(ROOT / "scripts/screenshots/demo.lua")],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            env=env,
            cwd=cwd,
        )
        self.unpacker = msgpack.Unpacker(raw=False, strict_map_key=False)
        self.msgid = 0
        self.screen = Screen(COLS, ROWS)

    def request(self, method, *params):
        self.msgid += 1
        self.proc.stdin.write(msgpack.packb([0, self.msgid, method, list(params)]))
        self.proc.stdin.flush()

    def pump(self, idle=0.6, timeout=10):
        """Processes messages until Neovim has been quiet for `idle` seconds."""
        deadline = time.time() + timeout
        last = time.time()
        fd = self.proc.stdout.fileno()
        while time.time() < deadline and time.time() - last < idle:
            ready, _, _ = select.select([fd], [], [], 0.05)
            if not ready:
                continue
            data = os.read(fd, 65536)
            if not data:
                break
            last = time.time()
            self.unpacker.feed(data)
            for msg in self.unpacker:
                if msg[0] == 2 and msg[1] == "redraw":
                    for event in msg[2]:
                        self.screen.handle(event[0], event[1:])
                elif msg[0] == 1 and msg[2]:
                    raise RuntimeError(f"Neovim error: {msg[2]}")

    def close(self):
        self.proc.kill()
        self.proc.wait()


def capture(name, keys):
    with tempfile.TemporaryDirectory() as data:
        env = dict(os.environ, SCENARIO=name, TODO_SIDEBAR_ROOT=str(ROOT), TODO_SIDEBAR_DATA=data)
        nvim = Nvim(env, cwd=ROOT)
        try:
            nvim.request("nvim_ui_attach", COLS, ROWS, {"rgb": True, "ext_linegrid": True})
            nvim.pump()
            for key in keys:
                nvim.request("nvim_input", key)
                nvim.pump()
            return nvim.screen
        finally:
            nvim.close()


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------


class Fonts:
    def __init__(self):
        def load(style):
            return ImageFont.truetype(str(FONT_DIR / f"HackNerdFontMono-{style}.ttf"), FONT_SIZE)

        self.styles = {
            (False, False): load("Regular"),
            (True, False): load("Bold"),
            (False, True): load("Italic"),
            (True, True): load("BoldItalic"),
        }
        self.fallbacks = [ImageFont.truetype(p, FONT_SIZE) for p in FALLBACK_FONTS if Path(p).exists()]
        regular = self.styles[(False, False)]
        ascent, descent = regular.getmetrics()
        self.cell_w = round(regular.getlength("M"))
        # No extra line spacing: box-drawing characters must touch to form lines
        self.cell_h = ascent + descent
        self.baseline = ascent
        self._missing = {}

    @staticmethod
    def _raster(font, ch):
        img = Image.new("L", (FONT_SIZE * 3, FONT_SIZE * 2), 0)
        ImageDraw.Draw(img).text((0, 0), ch, font=font, fill=255)
        return img.tobytes()

    def _has_glyph(self, font, ch):
        """A font lacks a glyph if it draws the same box it draws for an unassigned code point."""
        key = id(font)
        if key not in self._missing:
            self._missing[key] = self._raster(font, "\U0010fffd")
        return self._raster(font, ch) != self._missing[key]

    def pick(self, ch, bold, italic):
        font = self.styles[(bold, italic)]
        if self._has_glyph(font, ch):
            return font
        for fallback in self.fallbacks:
            if self._has_glyph(fallback, ch):
                return fallback
        return font


def rgb(value):
    return ((value >> 16) & 255, (value >> 8) & 255, value & 255)


def draw_terminal(screen, fonts):
    w, h = screen.cols * fonts.cell_w, screen.rows * fonts.cell_h
    img = Image.new("RGB", (w, h), rgb(screen.default_bg))
    draw = ImageDraw.Draw(img)

    for row, line in enumerate(screen.cells):
        for col, (text, hl_id) in enumerate(line):
            attr = screen.attrs.get(hl_id, {})
            fg = attr.get("foreground", screen.default_fg)
            bg = attr.get("background", screen.default_bg)
            if attr.get("reverse"):
                fg, bg = bg, fg
            if (row, col) == screen.cursor:
                fg, bg = bg, screen.default_fg
            x, y = col * fonts.cell_w, row * fonts.cell_h
            if bg != screen.default_bg:
                draw.rectangle([x, y, x + fonts.cell_w - 1, y + fonts.cell_h - 1], fill=rgb(bg))
            if text and text != " ":
                font = fonts.pick(text, bool(attr.get("bold")), bool(attr.get("italic")))
                draw.text((x, y + fonts.baseline), text, font=font, fill=rgb(fg), anchor="ls")
            if attr.get("underline"):
                draw.line([x, y + fonts.cell_h - 2, x + fonts.cell_w, y + fonts.cell_h - 2], fill=rgb(fg))
    return img


def frame(terminal):
    """Puts the terminal in a simple window with a title bar and a soft shadow."""
    margin, bar, radius, pad = 48, 44, 14, 12
    tw, th = terminal.size
    win_w, win_h = tw + pad * 2, th + bar + pad
    canvas = Image.new("RGBA", (win_w + margin * 2, win_h + margin * 2), (0, 0, 0, 0))

    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [margin, margin + 10, margin + win_w, margin + win_h + 10], radius, fill=(0, 0, 0, 140)
    )
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(18)))

    window = Image.new("RGBA", (win_w, win_h), (0, 0, 0, 0))
    wdraw = ImageDraw.Draw(window)
    wdraw.rounded_rectangle([0, 0, win_w - 1, win_h - 1], radius, fill=terminal.getpixel((0, 0)) + (255,))
    for i, color in enumerate([(255, 95, 87), (254, 188, 46), (40, 200, 64)]):
        cx, cy = 22 + i * 24, bar // 2
        wdraw.ellipse([cx - 7, cy - 7, cx + 7, cy + 7], fill=color)
    window.paste(terminal, (pad, bar))

    mask = Image.new("L", window.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, win_w - 1, win_h - 1], radius, fill=255)
    canvas.paste(window, (margin, margin), mask)
    return canvas


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    fonts = Fonts()
    for name, (keys, description) in SCENARIOS.items():
        screen = capture(name, keys)
        path = OUT_DIR / f"{name}.png"
        frame(draw_terminal(screen, fonts)).save(path, optimize=True)
        print(f"{path.relative_to(ROOT)}  ({description})")


if __name__ == "__main__":
    main()
