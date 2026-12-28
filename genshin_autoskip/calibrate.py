"""Calibration: window screenshot with marked checkpoints + actual colors.

Usage: bring Genshin into a dialogue scene, then:
    uv run python -m genshin_autoskip.calibrate
"""
import sys

from PIL import ImageDraw

from genshin_autoskip import config, detector
from genshin_autoskip.window import WindowFinder


def main() -> int:
    try:
        cfg = config.load()
    except config.ConfigError as err:
        print(f"Configuration error: {err}")
        return 1

    expected = {
        "playing_icon": cfg.playing_icon_color,
        "dialogue_icon_lower": detector.WHITE,
        "dialogue_icon_higher": detector.WHITE,
        "loading_screen": detector.WHITE,
        "narration_arrow": "orange",
        "narration_black_left": detector.BLACK,
        "narration_black_right": detector.BLACK,
    }

    finder = WindowFinder(grace=0.0)
    win = finder()
    if win is None:
        print("Genshin window not found. Is the game running?")
        if finder.last_error:
            print(f"Portal capture failed: {finder.last_error}")
        return 1
    print(f"Capture backend: {type(win).__name__}")

    size = win.size()
    image = win.screenshot()
    if size is None or image is None:
        print("Window found, but screenshot failed.")
        return 1

    width, height = size
    print(f"Window found: {width}x{height}")

    radius = cfg.patch_radius
    draw = ImageDraw.Draw(image)
    print(f"\n{'Checkpoint':<22} {'Coordinate':<12} {'Match':<8} Expected")
    for name, (x, y) in detector.scaled_checkpoints(width, height, cfg.checkpoints).items():
        patch = win.read_patch(x, y, radius, size)
        if patch is None:
            fraction = None
            marker = "?"
        else:
            if name == "narration_arrow":
                hits = sum(detector.is_arrow_color(p) for p in patch)
            else:
                hits = sum(
                    detector.color_matches(p, expected[name], cfg.color_tolerance) for p in patch
                )
            fraction = hits / len(patch)
            # detector requires the black corners to be fully black
            needed = 1.0 if name.startswith("narration_black") else cfg.match_fraction
            marker = "OK" if fraction >= needed else "!!"
        shown = "n/a" if fraction is None else f"{fraction:.0%}"
        print(f"{name:<22} ({x},{y})    {shown:<8} {expected[name]}  [{marker}]")
        draw.rectangle(
            (x - radius, y - radius, x + radius, y + radius), outline=(255, 0, 0), width=2
        )

    win.close()
    image.save("calibration.png")
    print("\nScreenshot with markers: calibration.png")
    print("Note: 'loading_screen' should be white ONLY on loading screens,")
    print("'playing_icon' should match only during a running dialogue, and the")
    print("dialogue_icons only while answer options are visible.")
    print("narration_* should all match only on black 'press to continue' screens.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
