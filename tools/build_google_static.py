from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont


ROOT = Path(__file__).resolve().parents[1]
COMMON = ROOT / "GoogleSansFlex-ColorOS16" / "common"
SOURCE = COMMON / "GoogleSansFlex.ttf"
WEIGHTS = {
    100: "Thin",
    200: "ExtraLight",
    300: "Light",
    400: "Regular",
    500: "Medium",
    600: "SemiBold",
    700: "Bold",
    800: "ExtraBold",
    900: "Black",
}


def set_name(font: TTFont, name_id: int, value: str) -> None:
    name = font["name"]
    for record in name.names:
        if record.nameID == name_id:
            record.string = value.encode(record.getEncoding(), errors="replace")


def main() -> None:
    source = TTFont(SOURCE)
    axes = {axis.axisTag: axis for axis in source["fvar"].axes}
    if "wght" not in axes or axes["wght"].maxValue < 900:
        raise RuntimeError("Google Sans Flex does not provide the required weight axis")

    for weight, label in WEIGHTS.items():
        font = TTFont(SOURCE)
        instantiateVariableFont(font, {"wght": weight}, inplace=True, overlap=True)
        set_name(font, 1, "Google Sans Flex")
        set_name(font, 2, label)
        set_name(font, 4, f"Google Sans Flex {label}")
        set_name(font, 6, f"GoogleSansFlex-{label}")
        font["OS/2"].usWeightClass = weight
        font["head"].macStyle = (font["head"].macStyle | 1) if weight >= 700 else (font["head"].macStyle & ~1)
        output = COMMON / f"GoogleSansFlex-W{weight}.ttf"
        font.save(output, reorderTables=True)

        check = TTFont(output)
        if check["OS/2"].usWeightClass != weight or len(check.getBestCmap() or {}) < 300:
            raise RuntimeError(f"Static font validation failed for weight {weight}")
        print(f"Built {output.name}: {output.stat().st_size} bytes")


if __name__ == "__main__":
    main()
