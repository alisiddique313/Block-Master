#!/usr/bin/env python3
"""Generate Block Master candy-block logo, app icon, and web icons."""
from __future__ import annotations

import base64
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BRANDING = ROOT / "assets" / "branding"
WEB = ROOT / "web"

NAVY = (61, 76, 154, 255)
NAVY_DEEP = (51, 68, 140, 255)
WHITE = (255, 255, 255, 255)
GOLD = (255, 209, 90, 255)
PALETTE = [
    (232, 90, 98, 255),
    (240, 160, 58, 255),
    (92, 191, 74, 255),
    (62, 143, 224, 255),
    (164, 90, 212, 255),
    (242, 201, 58, 255),
]


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def write_png(path: Path, width: int, height: int, pixels: bytearray) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(pixels[y * stride : (y + 1) * stride])
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def blend(pixels, width, x, y, color, alpha):
    if alpha <= 0 or x < 0 or y < 0 or x >= width:
        return
    index = (y * width + x) * 4
    if index < 0 or index + 3 >= len(pixels):
        return
    src_a = (color[3] / 255) * alpha
    dst_a = pixels[index + 3] / 255
    out_a = src_a + dst_a * (1 - src_a)
    if out_a <= 0:
        return
    for i in range(3):
        dst = pixels[index + i]
        pixels[index + i] = int(
            (color[i] * src_a + dst * dst_a * (1 - src_a)) / out_a
        )
    pixels[index + 3] = int(out_a * 255)


def rounded_coverage(px, py, left, top, right, bottom, radius):
    if px < left or px >= right or py < top or py >= bottom:
        return 0.0
    cx = min(max(px, left + radius), right - radius)
    cy = min(max(py, top + radius), bottom - radius)
    dx = px - cx
    dy = py - cy
    dist = (dx * dx + dy * dy) ** 0.5
    if dist <= radius - 0.6:
        return 1.0
    if dist >= radius + 0.6:
        return 0.0
    return max(0.0, min(1.0, radius + 0.6 - dist))


def fill_round_rect(pixels, width, height, left, top, right, bottom, radius, color):
    x0 = max(0, int(left) - 2)
    y0 = max(0, int(top) - 2)
    x1 = min(width, int(right) + 3)
    y1 = min(height, int(bottom) + 3)
    for y in range(y0, y1):
        for x in range(x0, x1):
            cover = rounded_coverage(x + 0.5, y + 0.5, left, top, right, bottom, radius)
            if cover:
                blend(pixels, width, x, y, color, cover)


def fill_candy(pixels, width, height, left, top, size, color):
    right = left + size
    bottom = top + size
    radius = size * 0.22
    shadow = lerp(color, (0, 0, 0, 255), 0.22)
    fill_round_rect(pixels, width, height, left, top, right, bottom, radius, shadow)
    face_l = left + size * 0.04
    face_t = top + size * 0.03
    face_r = left + size * 0.96
    face_b = top + size * 0.89
    face_radius = size * 0.18
    x0 = max(0, int(face_l) - 2)
    y0 = max(0, int(face_t) - 2)
    x1 = min(width, int(face_r) + 3)
    y1 = min(height, int(face_b) + 3)
    light = lerp(color, WHITE, 0.34)
    dark = lerp(color, (0, 0, 0, 255), 0.10)
    for y in range(y0, y1):
        for x in range(x0, x1):
            cover = rounded_coverage(
                x + 0.5, y + 0.5, face_l, face_t, face_r, face_b, face_radius
            )
            if not cover:
                continue
            tx = 0 if face_r == face_l else (x + 0.5 - face_l) / (face_r - face_l)
            ty = 0 if face_b == face_t else (y + 0.5 - face_t) / (face_b - face_t)
            t = max(0.0, min(1.0, (tx + ty) / 2))
            shade = lerp(light, color, min(1.0, t * 1.15))
            shade = lerp(shade, dark, max(0.0, t - 0.45) / 0.55)
            blend(pixels, width, x, y, shade, cover)
    hi_l = left + size * 0.16
    hi_t = top + size * 0.10
    hi_r = left + size * 0.84
    hi_b = top + size * 0.32
    fill_round_rect(
        pixels,
        width,
        height,
        hi_l,
        hi_t,
        hi_r,
        hi_b,
        size * 0.12,
        (255, 255, 255, 72),
    )


def paint_logo(size: int, pad_ratio: float = 0.12) -> bytearray:
    pixels = bytearray(NAVY * size * size)
    pad = size * pad_ratio
    plate = size - pad * 2
    gap = plate * 0.07
    crown = plate * 0.13
    crown_y = pad + plate * 0.02
    mid = size / 2
    fill_candy(pixels, size, size, mid - crown * 1.55, crown_y + crown * 0.18, crown * 0.78, PALETTE[5])
    fill_candy(pixels, size, size, mid - crown / 2, crown_y, crown, GOLD)
    fill_candy(pixels, size, size, mid + crown * 0.77, crown_y + crown * 0.18, crown * 0.78, PALETTE[5])
    board_top = crown_y + crown + gap * 0.9
    board_left = pad
    board_size = size - pad - board_top
    fill_round_rect(
        pixels,
        size,
        size,
        board_left,
        board_top,
        board_left + board_size,
        board_top + board_size,
        board_size * 0.16,
        NAVY_DEEP,
    )
    origin_x = board_left + gap
    origin_y = board_top + gap
    cell = (board_size - gap * 3) / 2
    fill_candy(pixels, size, size, origin_x, origin_y, cell, PALETTE[5])
    fill_candy(pixels, size, size, origin_x + cell + gap, origin_y, cell, PALETTE[0])
    fill_candy(pixels, size, size, origin_x, origin_y + cell + gap, cell, PALETTE[2])
    fill_candy(
        pixels, size, size, origin_x + cell + gap, origin_y + cell + gap, cell, PALETTE[3]
    )
    return pixels


def save_icon(path: Path, size: int, pad_ratio: float) -> None:
    write_png(path, size, size, paint_logo(size, pad_ratio))


def main() -> None:
    BRANDING.mkdir(parents=True, exist_ok=True)
    icon_path = BRANDING / "app_icon.png"
    save_icon(icon_path, 1024, 0.12)
    (BRANDING / "app_icon.png.base64").write_text(
        base64.b64encode(icon_path.read_bytes()).decode("ascii")
    )
    save_icon(WEB / "favicon.png", 64, 0.08)
    save_icon(WEB / "icons" / "Icon-192.png", 192, 0.10)
    save_icon(WEB / "icons" / "Icon-512.png", 512, 0.10)
    save_icon(WEB / "icons" / "Icon-maskable-192.png", 192, 0.18)
    save_icon(WEB / "icons" / "Icon-maskable-512.png", 512, 0.18)
    print("Generated Block Master logo assets")


if __name__ == "__main__":
    main()
