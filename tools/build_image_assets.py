from pathlib import Path

from PIL import Image, ImageDraw, ImageOps


ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "assets" / "images"
RUNTIME_DIR = ROOT / "runtime"


def screenshot_dir() -> Path:
    for child in ROOT.iterdir():
        if child.is_dir() and child.name not in {".git", "assets", "runtime"}:
            if any(child.glob("*.png")):
                return child
    raise FileNotFoundError("No screenshot directory with PNG files was found.")


def pick(directory: Path, *, name: str | None = None, prefix: str | None = None, contains: str | None = None) -> Path:
    for path in directory.glob("*.png"):
        if name and path.name == name:
            return path
        if prefix and path.name.startswith(prefix):
            return path
        if contains and contains in path.name:
            return path
    raise FileNotFoundError(f"Missing screenshot: name={name}, prefix={prefix}, contains={contains}")


def build_contact_sheet(thumbs: list[tuple[str, Image.Image]]) -> None:
    RUNTIME_DIR.mkdir(parents=True, exist_ok=True)
    padding = 16
    label_h = 24
    width = max(image.width for _, image in thumbs) + padding * 2
    height = sum(image.height + label_h + padding for _, image in thumbs) + padding
    sheet = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(sheet)

    y = padding
    for name, image in thumbs:
        draw.text((padding, y), name, fill=(0, 0, 0))
        y += label_h
        framed = ImageOps.expand(image.convert("RGB"), border=1, fill="black")
        sheet.paste(framed, (padding, y))
        y += image.height + padding

    sheet.save(RUNTIME_DIR / "asset_contact_sheet.png")


def main() -> None:
    source_dir = screenshot_dir()
    IMAGE_DIR.mkdir(parents=True, exist_ok=True)

    crops = [
        ("wechat_search_box.png", pick(source_dir, name="2.png"), (12, 27, 154, 56)),
        ("jufeng_club_entry.png", pick(source_dir, name="3.png"), (16, 386, 179, 449)),
        ("new_user_popup_claim.png", pick(source_dir, prefix="4"), (69, 496, 345, 559)),
        ("new_user_popup_close.png", pick(source_dir, prefix="5"), (190, 648, 225, 682)),
        ("my_tab.png", pick(source_dir, name="6.png"), (344, 727, 399, 780)),
        ("calendar_sign_entry.png", pick(source_dir, contains="7"), (208, 553, 408, 608)),
        ("today_signed.png", pick(source_dir, name="8.png"), (30, 413, 384, 459)),
    ]

    thumbs = []
    for output_name, source, box in crops:
        crop = Image.open(source).crop(box)
        crop.save(IMAGE_DIR / output_name)
        thumbs.append((output_name, crop.copy()))
        print(f"{output_name}\t{source.name}\t{box}\t{crop.width}x{crop.height}")

    build_contact_sheet(thumbs)
    print(RUNTIME_DIR / "asset_contact_sheet.png")


if __name__ == "__main__":
    main()
