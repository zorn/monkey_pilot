# Visual language

Every screen of the agreed wireframes, drawn in MonkeyPilot's visual language: 16-bit pixel art, with the monkey flying a yellow racer. Open [`index.html`](index.html) in a browser to see them all. No server is needed.

The screens click through like the wireframes and keep their words. All data is made up. Links marked "prototype only" stand in for waiting.

**This is a reference, not app code.** Take the look from here, and build it in the app as components.

## What is here

| File | What it holds |
|---|---|
| `*.html` | One screen each, with its markup and its made-up data. `AppIcon.html` shows the app icon instead |
| `look.css` | The whole look. Its colors are named by their job |
| `runtime.js` | Clicks, status marks, the colored editor, and focus |
| `flight.js` | The plane: takeoff, flight, and landing |
| `art/` | Pixel art and background textures |
| `shots/` | Screenshots of the apps under test |
| `fonts/` | The fonts, with their licenses |

## Rules that are easy to miss

- **Dark only.** There is no light version yet.
- **Selected and focused differ.** Every column keeps its selection in gray-blue corner brackets. Only the column with the keyboard focus turns yellow.
- **Yellow marks the main action.** Red marks a button that stops or erases something.
- **A status is always written out.** Its mark and color only repeat the words.
- **A lit lighthouse means a finished step,** not that its expected results were met.
- **The plane celebrates a finished run, whatever the report says.** It lands once, when a report opens straight from a live run. A stopped run lands without confetti.
- **With reduced motion, nothing moves.**

## The app icon

[`AppIcon.html`](AppIcon.html) shows the app icon at several sizes. It has two drawings:

- **`art/app-icon.svg`** is for 32 pixels and up. The tile fills 26 of every 32 pixels, close to Apple's icon template, and the drawing is a grid of 26 by 26 squares. Export it at 32, 64, 128, 256, 512, or 1024 pixels, where every square lands on whole pixels. At any other size above 16, scale down the 1024-pixel export. The edges soften slightly.
- **`art/app-icon-16.svg`** is for 16 pixels only. Do not shrink the larger drawing to 16, because its details blur.

Leave the plain 32-pixel image (`icon_32x32.png`) out of `tauri/icons/icon.icns`. On a non-Retina screen, macOS 27 shrinks that image onto a gray plate. Without it, macOS uses the Retina 16-point image (`icon_16x16@2x.png`), which has the same pixels and gets no plate. The plain 16-pixel image gets the plate too, but it stays in, because without it macOS shrinks the larger drawing.

## Where the screenshots come from

The Flick screenshots are from a real copy of [Flick](https://github.com/zorn/flick), cropped to fit. Remember the Bananas does not exist yet, so its screenshots are drawings of it.

## Licenses

[Jersey 20](https://fonts.google.com/specimen/Jersey+20) and [B612](https://fonts.google.com/specimen/B612) are under the SIL Open Font License 1.1. Their license files are in `fonts/`. The art is original.
