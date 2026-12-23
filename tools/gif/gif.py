from sys import argv
from math import ceil
from pathlib import Path
from subprocess import run

from PIL import Image

size = 2048
folder = Path(__file__).parent


# The fewest cells that hold the frames, as close to a square as it gets
def computeGrid(count):
    grids = [(cols, ceil(count / cols)) for cols in range(1, count + 1)]
    return min(grids, key=lambda grid: (max(grid), grid[0] * grid[1]))


# Fills the square: the longer side is cut, there are no borders
def cropSquare(image):
    side = min(image.size)
    x = (image.width - side) // 2
    y = (image.height - side) // 2
    return image.crop((x, y, x + side, y + side))


def computeSpritesheet(gif):
    cols, rows = computeGrid(gif.n_frames)
    # Whole pixels, like computeAtlasUV in the shaders
    width, height = size // cols, size // rows
    # The shaders play every cell, so the frames are spread over all of them
    count = cols * rows

    duration = 0
    for i in range(gif.n_frames):
        gif.seek(i)
        duration += gif.info.get("duration") or 100

    sheet = Image.new("RGBA", (size, size), color="black")
    for i in range(count):
        gif.seek(i * gif.n_frames // count)
        frame = cropSquare(gif.convert("RGBA")).resize((width, height), Image.Resampling.LANCZOS)
        sheet.paste(frame, (i % cols * width, i // cols * height))

    print("Frames", gif.n_frames)
    print("Resolution", width, height)
    print("atlasSize", cols, rows, round(count * 1000 / duration, 2))
    return sheet


def main(name, path):
    with Image.open(path) as gif:
        sheet = computeSpritesheet(gif)

    output = folder / "output"
    output.mkdir(exist_ok=True)
    sheet.save(output / (name + ".png"))
    sheet.save(output / (name + ".dds"), pixel_format="DXT1")
    run([folder / "dds2iwi.exe", output / (name + ".dds")], check=True)


if __name__ == "__main__":
    if len(argv) < 3:
        print("Usage: gif <name> <path>")
        exit(-1)
    main(argv[1], argv[2])
