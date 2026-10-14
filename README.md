# Flutter WebParagraph Demo

Interactive showcase comparing Flutter Web's experimental **WebParagraph** text layout engine against the standard **CanvasKit (SkParagraph)** pipeline.

## Overview

`WebParagraph` delegates text shaping and grapheme cluster measurement to Chrome's experimental Canvas 2D [`TextCluster` API](https://developer.chrome.com/blog/canvas-text-metrics) (`ctx.measureText()` / `getTextClusters()` / `fillTextCluster()`) while performing line-breaking and layout in Dart. This eliminates the need to bundle `SkParagraph`, `HarfBuzz`, and `FreeType` into `canvaskit.wasm` (~31% smaller WASM binary) and unlocks zero-byte native OS font fallback across scripts and emojis.

### Sections

1. **Polyglot Text**: Live multilingual editor across 17 scripts demonstrating zero-network-fetch OS font fallback vs. Google Fonts Noto subset downloads.
2. **Native Emojis**: Interactive ZWJ emoji composer and particle canvas rendered directly with the host OS color emoji font (`Apple Color Emoji`, `Segoe UI Emoji`, `Noto Color Emoji`).
3. **Custom Fonts**: Demonstrates mixing bundled Flutter font assets (`HomemadeApple`), system generic families (`monospace`), and OS emoji fallbacks within a single paragraph.
4. **Text Metrics**: Live `Canvas2D` HUD inspecting `TextCluster` bounding boxes, ascent/descent/baseline guides, and Unicode codepoint breakdowns.
5. **Under the Hood**: Architectural pipeline and capability comparison between `SkParagraph` (CanvasKit WASM) and `WebParagraph`.

## Browser Requirements

`WebParagraph` requires Chrome's experimental Canvas 2D `TextCluster` API:

1. Open `chrome://flags/#enable-experimental-web-platform-features` in Google Chrome.
2. Set **Experimental Web Platform features** to **Enabled** and relaunch Chrome.

## Running Locally

```bash
# Run in Chrome:
flutter run -d chrome

# Toggle engines at runtime via URL query parameters:
#   ?wp       -> WebParagraph mode (default)
#   ?ck       -> Normal CanvasKit (SkParagraph) mode
#   ?sbs      -> Side-by-side synchronized iframe comparison (also /compare.html)
```
