"""Write a layout file to what a QMK keyboard stores for VIA: keymap, encoders, RGB matrix.

usage: via.py VENDOR:PRODUCT FILE
"""

import json
import os
import sys
from pathlib import Path

# (row, column) of each key in layout file order:
# four rows of six keys per hand, then four thumb keys per hand.
MATRIX = [
    position
    for row in range(4)
    for position in [(row, col) for col in range(6)] + [(row + 5, col) for col in reversed(range(6))]
] + [(4, 3), (4, 1), (4, 2), (4, 4), (9, 4), (9, 2), (9, 1), (9, 3)]

# QMK names without the `KC_` or `QK_` prefix. Any other key is written as its hex code.
KEYS = {
    **{chr(ord("A") + i): 0x04 + i for i in range(26)},
    **{str((i + 1) % 10): 0x1E + i for i in range(10)},
    **{f"F{i + 1}": 0x3A + i for i in range(12)},
    "NO": 0x00, "TRNS": 0x01, "ENTER": 0x28, "ESCAPE": 0x29, "BACKSPACE": 0x2A, "TAB": 0x2B,
    "SPACE": 0x2C, "MINUS": 0x2D, "EQUAL": 0x2E, "LEFT_BRACKET": 0x2F, "RIGHT_BRACKET": 0x30,
    "BACKSLASH": 0x31, "SEMICOLON": 0x33, "QUOTE": 0x34, "GRAVE": 0x35, "COMMA": 0x36,
    "DOT": 0x37, "SLASH": 0x38, "HOME": 0x4A, "PAGE_UP": 0x4B, "DELETE": 0x4C, "END": 0x4D,
    "PAGE_DOWN": 0x4E, "RIGHT": 0x4F, "LEFT": 0x50, "DOWN": 0x51, "UP": 0x52, "NUM_LOCK": 0x53,
    "AUDIO_MUTE": 0xA8, "AUDIO_VOL_UP": 0xA9, "AUDIO_VOL_DOWN": 0xAA, "MEDIA_NEXT_TRACK": 0xAB,
    "MEDIA_PREV_TRACK": 0xAC, "MEDIA_PLAY_PAUSE": 0xAE, "MOUSE_WHEEL_UP": 0xD9,
    "MOUSE_WHEEL_DOWN": 0xDA, "UNDERGLOW_TOGGLE": 0x7820, "UNDERGLOW_MODE_NEXT": 0x7821,
    "UNDERGLOW_HUE_UP": 0x7823, "UNDERGLOW_HUE_DOWN": 0x7824, "UNDERGLOW_SATURATION_UP": 0x7825,
    "UNDERGLOW_SATURATION_DOWN": 0x7826, "UNDERGLOW_VALUE_UP": 0x7827,
    "UNDERGLOW_VALUE_DOWN": 0x7828, "UNDERGLOW_SPEED_UP": 0x7829, "UNDERGLOW_SPEED_DOWN": 0x782A,
    "BOOTLOADER": 0x7C00, "CLEAR_EEPROM": 0x7C03, "CAPS_WORD_TOGGLE": 0x7C73,
}  # fmt: skip
MODS = {"CTL": 0x01, "SFT": 0x02, "ALT": 0x04, "GUI": 0x08}
RIGHT_HAND = 0x10

# VIA protocol, from QMK's `quantum/via.h`.
SET_KEY, SET_VALUE, SAVE_VALUES, SET_ENCODER = 0x05, 0x07, 0x09, 0x15
RGB_MATRIX = 3
LIGHTING = {"brightness": 1, "effect": 2, "speed": 3, "color": 4}


def code(name):
    if name in KEYS:
        return KEYS[name]
    if name.startswith("MT("):
        held, tapped = name[3:-1].split(",")
        mods = sum(MODS[mod[1:]] | (RIGHT_HAND if mod[0] == "R" else 0) for mod in held.split("+"))
        return 0x2000 | mods << 8 | code(tapped)
    if name.startswith("LT("):
        layer, tapped = name[3:-1].split(",")
        return 0x4000 | int(layer) << 8 | code(tapped)
    return int(name, 16)


def open_keyboard(usb_id):
    vendor, product = usb_id.upper().split(":")
    for hidraw in Path("/sys/class/hidraw").iterdir():
        is_keyboard = f"{vendor}:0000{product}" in (hidraw / "device/uevent").read_text()
        is_via = (hidraw / "device/report_descriptor").read_bytes().startswith(b"\x06\x60\xff")
        if is_keyboard and is_via:
            return os.open(f"/dev/{hidraw.name}", os.O_RDWR)
    sys.exit(f"no VIA keyboard with USB id {usb_id}")


def send(keyboard, *request):
    os.write(keyboard, bytes([0, *request]).ljust(33, b"\0"))
    if os.read(keyboard, 32)[0] == 0xFF:
        sys.exit(f"the keyboard rejected {request}")


if __name__ == "__main__":
    usb_id, file = sys.argv[1:]
    layout = json.loads(Path(file).read_text())
    keyboard = open_keyboard(usb_id)

    for layer, rows in enumerate(layout["layers"]):
        names = [name for row in rows for name in row]
        for position, name in zip(MATRIX, names, strict=True):
            send(keyboard, SET_KEY, layer, *position, *code(name).to_bytes(2, "big"))
    for layer, encoders in enumerate(layout["encoders"]):
        for index, directions in enumerate(encoders):
            for clockwise, name in enumerate(directions):
                send(keyboard, SET_ENCODER, layer, index, clockwise, *code(name).to_bytes(2, "big"))
    for name, value in layout["lighting"].items():
        send(keyboard, SET_VALUE, RGB_MATRIX, LIGHTING[name], *value)
    send(keyboard, SAVE_VALUES, RGB_MATRIX)
