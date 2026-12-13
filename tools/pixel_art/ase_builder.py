"""Portable Aseprite/LibreSprite (.ase) container builder, reader, and palette exporter.

Produces spec-compliant multi-layer, multi-frame, variable-duration, tagged RGBA .ase
files compatible with LibreSprite v1.3 GUI, LibreSprite CLI (--sheet / --data / --save-as),
and libresprite-mcp (get_pixel / set_pixel / set_pixels_bulk / get_png_data / export_png).

Contains zero hardcoded machine paths and depends only on the Python standard library + Pillow.
"""

from __future__ import annotations

import json
import struct
import zlib
from dataclasses import dataclass, field
from pathlib import Path
from PIL import Image


@dataclass(frozen=True)
class PaletteEntry:
    name: str
    rgba: tuple[int, int, int, int]
    role: str = ""

    @property
    def hex_rgba(self) -> str:
        r, g, b, a = self.rgba
        return f"#{r:02X}{g:02X}{b:02X}{a:02X}"

    @property
    def hex_rgb(self) -> str:
        r, g, b, _ = self.rgba
        return f"#{r:02X}{g:02X}{b:02X}"

    @property
    def rgb565_hex(self) -> str:
        """16-bit RGB565 representation for future ESP32-S3 / LVGL displays."""
        r, g, b, _ = self.rgba
        val = ((r & 0xF8) << 8) | ((g & 0xFC) << 3) | (b >> 3)
        return f"0x{val:04X}"


@dataclass(frozen=True)
class FrameTag:
    name: str
    from_frame: int
    to_frame: int
    color_rgb: tuple[int, int, int] = (78, 190, 94)
    loop: bool = True


@dataclass
class AseFrame:
    duration_ms: int
    layer_images: list[Image.Image]  # One RGBA Image per layer


@dataclass
class AseDocument:
    width: int
    height: int
    layer_names: list[str]
    palette: list[PaletteEntry] = field(default_factory=list)
    tags: list[FrameTag] = field(default_factory=list)
    frames: list[AseFrame] = field(default_factory=list)

    def add_frame(self, duration_ms: int, layer_images: list[Image.Image]) -> int:
        if len(layer_images) != len(self.layer_names):
            raise ValueError(
                f"Expected {len(self.layer_names)} layer images, got {len(layer_images)}"
            )
        normalized: list[Image.Image] = []
        for im in layer_images:
            if im.size != (self.width, self.height):
                raise ValueError(f"Layer image size {im.size} != {(self.width, self.height)}")
            normalized.append(im.convert("RGBA"))
        self.frames.append(AseFrame(duration_ms=duration_ms, layer_images=normalized))
        return len(self.frames) - 1

    def composite_frame(self, frame_index: int) -> Image.Image:
        """Flatten all layers of a single frame using standard alpha compositing."""
        out = Image.new("RGBA", (self.width, self.height), (0, 0, 0, 0))
        for layer_im in self.frames[frame_index].layer_images:
            out.alpha_composite(layer_im)
        return out

    def to_bytes(self) -> bytes:
        """Serialize document to binary .ase format."""
        if not self.frames:
            raise ValueError("AseDocument must contain at least one frame")

        frame_blobs: list[bytes] = []
        for f_idx, frame in enumerate(self.frames):
            chunks: list[bytes] = []
            if f_idx == 0:
                # 1. sRGB Color Profile chunk (0x2007)
                chunks.append(_chunk(0x2007, struct.pack("<HHI8s", 1, 0, 0, b"\x00" * 8)))

                # 2. Palette chunk (0x2019)
                if self.palette:
                    entries = bytearray()
                    for entry in self.palette:
                        r, g, b, a = entry.rgba
                        if entry.name:
                            entries += struct.pack("<HBBBB", 1, r, g, b, a) + _ase_str(entry.name)
                        else:
                            entries += struct.pack("<HBBBB", 0, r, g, b, a)
                    pal_hdr = struct.pack(
                        "<III8s", len(self.palette), 0, len(self.palette) - 1, b"\x00" * 8
                    )
                    chunks.append(_chunk(0x2019, pal_hdr + bytes(entries)))

                # 3. Layer chunks (0x2004)
                for layer_name in self.layer_names:
                    layer_payload = (
                        struct.pack("<HHHHHHB3s", 0x0003, 0, 0, 0, 0, 0, 255, b"\x00" * 3)
                        + _ase_str(layer_name)
                    )
                    chunks.append(_chunk(0x2004, layer_payload))

                # 4. Frame Tags chunk (0x2018)
                if self.tags:
                    tag_buf = bytearray(struct.pack("<H8s", len(self.tags), b"\x00" * 8))
                    for tag in self.tags:
                        tr, tg, tb = tag.color_rgb
                        tag_buf += struct.pack(
                            "<HHBH6sBBBB",
                            tag.from_frame,
                            tag.to_frame,
                            0,  # forward
                            0,
                            b"\x00" * 6,
                            tr,
                            tg,
                            tb,
                            0,
                        )
                        tag_buf += _ase_str(tag.name)
                    chunks.append(_chunk(0x2018, bytes(tag_buf)))

            # 5. Compressed Image Cel chunks (0x2005)
            for l_idx, layer_im in enumerate(frame.layer_images):
                raw_rgba = layer_im.tobytes("raw", "RGBA")
                compressed = zlib.compress(raw_rgba, level=9)
                cel_hdr = struct.pack(
                    "<HhhBHh5sHH",
                    l_idx,
                    0,
                    0,
                    255,
                    2,  # Compressed Image cel
                    0,
                    b"\x00" * 5,
                    self.width,
                    self.height,
                )
                chunks.append(_chunk(0x2005, cel_hdr + compressed))

            body = b"".join(chunks)
            n_chunks = len(chunks)
            frame_hdr = struct.pack(
                "<IHHH2sI",
                16 + len(body),
                0xF1FA,
                min(n_chunks, 0xFFFF),
                frame.duration_ms,
                b"\x00\x00",
                n_chunks,
            )
            frame_blobs.append(frame_hdr + body)

        all_frames = b"".join(frame_blobs)
        total_size = 128 + len(all_frames)
        header = struct.pack(
            "<IHHHHHIHIIB3sHBbhhHH84s",
            total_size,
            0xA5E0,
            len(self.frames),
            self.width,
            self.height,
            32,  # 32-bit RGBA
            1,   # Layer opacity valid
            self.frames[0].duration_ms,
            0,
            0,
            0,
            b"\x00" * 3,
            max(len(self.palette), 1),
            1,
            1,
            0,
            0,
            16,
            16,
            b"\x00" * 84,
        )
        assert len(header) == 128
        return header + all_frames

    def save(self, path: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(self.to_bytes())


def read_ase_composited(path: Path) -> tuple[int, int, list[tuple[int, Image.Image]], list[FrameTag], list[str]]:
    """Pure-Python .ase reader returning (w, h, [(duration_ms, composited_rgba)], tags, layers).

    Used as a deterministic fallback when LibreSprite CLI is not installed (e.g. Linux CI).
    """
    data = path.read_bytes()
    if len(data) < 128:
        raise ValueError(f"Invalid .ase file (too short): {path}")
    (
        _file_size,
        magic,
        n_frames,
        width,
        height,
        color_depth,
    ) = struct.unpack("<IHHHHH", data[:14])
    if magic != 0xA5E0 or color_depth != 32:
        raise ValueError(f"Unsupported .ase magic={hex(magic)} depth={color_depth} in {path}")

    pos = 128
    layers: list[str] = []
    tags: list[FrameTag] = []
    frames_out: list[tuple[int, Image.Image]] = []

    for _ in range(n_frames):
        f_size, f_magic, old_chunks, duration_ms, _, new_chunks = struct.unpack(
            "<IHHH2sI", data[pos : pos + 16]
        )
        if f_magic != 0xF1FA:
            raise ValueError(f"Invalid .ase frame magic {hex(f_magic)} in {path}")
        n_chunks = new_chunks if new_chunks != 0 else old_chunks
        c_pos = pos + 16
        cels: dict[int, tuple[int, int, int, Image.Image]] = {}

        for _ in range(n_chunks):
            c_size, c_type = struct.unpack("<IH", data[c_pos : c_pos + 6])
            payload = data[c_pos + 6 : c_pos + c_size]
            c_pos += c_size

            if c_type == 0x2004:
                name_len = struct.unpack("<H", payload[16:18])[0]
                layers.append(payload[18 : 18 + name_len].decode("utf-8"))
            elif c_type == 0x2018:
                t_count = struct.unpack("<H", payload[:2])[0]
                t_off = 10
                for _ in range(t_count):
                    frm, to, _dir, _rep, _, tr, tg, tb, _ = struct.unpack(
                        "<HHBH6sBBBB", payload[t_off : t_off + 17]
                    )
                    t_off += 17
                    n_len = struct.unpack("<H", payload[t_off : t_off + 2])[0]
                    t_off += 2
                    t_name = payload[t_off : t_off + n_len].decode("utf-8")
                    t_off += n_len
                    tags.append(FrameTag(t_name, frm, to, (tr, tg, tb)))
            elif c_type == 0x2005:
                l_idx, cx, cy, opacity, cel_type = struct.unpack("<HhhBH", payload[:9])
                if cel_type == 2:
                    cw, ch = struct.unpack("<HH", payload[16:20])
                    raw = zlib.decompress(payload[20:])
                    cel_im = Image.frombytes("RGBA", (cw, ch), raw, "raw", "RGBA")
                    cels[l_idx] = (cx, cy, opacity, cel_im)
                elif cel_type == 0:
                    cw, ch = struct.unpack("<HH", payload[16:20])
                    raw = payload[20 : 20 + cw * ch * 4]
                    cel_im = Image.frombytes("RGBA", (cw, ch), raw, "raw", "RGBA")
                    cels[l_idx] = (cx, cy, opacity, cel_im)

        comp = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        for l_idx in sorted(cels.keys()):
            cx, cy, opacity, cel_im = cels[l_idx]
            if opacity < 255:
                r, g, b, a = cel_im.split()
                a = a.point(lambda p, op=opacity: (p * op) // 255)
                cel_im = Image.merge("RGBA", (r, g, b, a))
            layer_canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
            layer_canvas.paste(cel_im, (cx, cy))
            comp.alpha_composite(layer_canvas)

        frames_out.append((duration_ms, comp))
        pos += f_size

    return width, height, frames_out, tags, layers


def export_gpl_palette(entries: list[PaletteEntry], title: str, out_path: Path) -> None:
    """Write a GIMP / LibreSprite .gpl palette file."""
    lines = [
        "GIMP Palette",
        f"Name: {title}",
        "Columns: 8",
        "# Curated pixel-art palette for TaskTasker Sapo Mascot",
    ]
    for e in entries:
        if e.rgba[3] == 0:
            continue
        r, g, b, _ = e.rgba
        lines.append(f"{r:3d} {g:3d} {b:3d}\t{e.name}")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def export_json_palette(entries: list[PaletteEntry], title: str, out_path: Path) -> None:
    """Write portable JSON palette metadata including 16-bit RGB565 values for ESP32-S3/LVGL."""
    payload = {
        "name": title,
        "colorCount": len(entries),
        "esp32Rgb565Compatible": True,
        "colors": [
            {
                "index": idx,
                "name": e.name,
                "role": e.role,
                "rgba": list(e.rgba),
                "hex": e.hex_rgb if e.rgba[3] == 255 else e.hex_rgba,
                "rgb565": e.rgb565_hex,
            }
            for idx, e in enumerate(entries)
        ],
    }
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")


def _ase_str(s: str) -> bytes:
    b = s.encode("utf-8")
    return struct.pack("<H", len(b)) + b


def _chunk(chunk_type: int, payload: bytes) -> bytes:
    return struct.pack("<IH", 6 + len(payload), chunk_type) + payload
