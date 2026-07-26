from pathlib import Path

from fontTools.ttLib import TTCollection, TTFont


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "GoogleSansFlex-ColorOS16" / "common" / "PingFangSC-Regular.ttf"
OUTPUT = ROOT / "GoogleSansFlex-ColorOS16" / "common" / "PingFangSC-AndroidCompat.ttc"


def main() -> None:
    collection = TTCollection()
    # Android's stock NotoSansCJK collection is addressed by index:
    # 0=Japanese, 1=Korean, 2=Simplified Chinese, 3=Traditional Chinese.
    # Supplying all four entries keeps every configured index valid; index 2
    # is the Simplified-Chinese face requested by zh-Hans.
    collection.fonts = [TTFont(SOURCE, recalcTimestamp=False) for _ in range(4)]
    collection.save(OUTPUT, shareTables=True)

    check = TTCollection(OUTPUT, lazy=False)
    if len(check.fonts) != 4:
        raise RuntimeError("Android compatibility TTC must contain four faces")
    for index, font in enumerate(check.fonts):
        if len(font.getBestCmap() or {}) < 20_000:
            raise RuntimeError(f"TTC face {index} has insufficient CJK coverage")

    print(f"Built {OUTPUT} ({OUTPUT.stat().st_size} bytes, {len(check.fonts)} faces)")


if __name__ == "__main__":
    main()
