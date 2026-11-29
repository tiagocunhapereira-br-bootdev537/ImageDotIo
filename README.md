# ImageDotIo

**An open-source, standalone Image-to-Tank converter for [Havre.io](https://havre.io), written in AutoHotkey v2.**

No gatekeeping, no paid tools, no closed-source binaries—just drop in any image and generate a ready-to-import Havre.io custom tank `.json` file in seconds.

---

## Features

* **Zero Dependencies:** Uses Windows' built-in `gdiplus.dll` directly via AutoHotkey v2—no Python, Node.js, or external libraries required.
* **Smart Scrunch Downsampling:** Merge `scrunch × scrunch` pixel blocks to compress large images into playable tank sizes while automatically scaling `radiusFactor` and grid offsets (`6.5` base gap ratio) so pixels sit seamlessly with zero gaps.
* **Auto-Fit `≤ 255` Layers:** One-click button that automatically calculates the exact minimum Scrunch level needed to stay under Havre.io's 255-layer limit.
* **Sharp Pixel Art Mode:** Samples exact block centers so flags, logos, and pixel sprites stay razor-sharp without blurry color blending.
* **Transparency Support:** Automatically skips transparent pixels (`Alpha < 128`) so non-square sprites keep a clean silhouette.
* **Center-Outward 4-Way Expansion:** Builds `renderingLayers` radiating outward from `(0, 0)` along Forwards Offset (`+FO`/`-FO`) and Sideways Offset (`+SO`/`-SO`).

---

## How to Use

1. Install **[AutoHotkey v2.0](https://autohotkey.com)** (or run the compiled `.exe` from Releases).
2. Run `ImageDotIo.ahk` or `ImageDotIo.exe`.
3. Click **Browse...** and select any `.png`, `.jpg`, `.bmp`, or `.gif` image.
4. Set your **Speed Level / Scrunch** (`1` = 1:1 full resolution, `2+` = merge `scrunch²` pixels), or click **Auto-Fit `<= 255` Layers** to fit large images automatically.
5. Click **OK**—your tank `.json` will be saved right next to the original image with the same filename.
6. Import the generated `.json` into Havre.io's tank editor and play!

---

## Configuration (Optional)

At the top of `ImageDotIo.ahk`, you can tweak two constants if you want custom proportions:

```autohotkey
TARGET_SCALE := 2.0    ; Overall tank size on screen (higher = bigger tank)
BASE_GAP_RATIO := 65   ; Offset-to-radius ratio (65 = 6.5 base gap for seamless squares)
```

---

## License

This project is free software licensed under the **GNU General Public License v3.0 (GPL-3.0)**—see the [LICENSE](LICENSE) file for details. Anyone is free to use, modify, and share it, provided any derivative works remain open-source under the same license.


## Bloopers

Using barrels instead of layers:
<img width="192" height="157" alt="image" src="https://github.com/user-attachments/assets/3917b38d-b837-47dc-8d1b-3833b1583075" />
