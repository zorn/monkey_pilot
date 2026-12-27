# Visual language

This is the guide to how MonkeyPilot looks: 16-bit pixel art, with the monkey flying a yellow racer. It holds the rules and the reasons, next to every screen of the agreed wireframes drawn in that look. Open [`index.html`](index.html) in a browser to see the screens. No server is needed.

The screens click through like the wireframes and keep their words. All data is made up. Links marked "prototype only" stand in for waiting.

**This is a reference, not app code.** Take the look from here, and build it in the app as components.

## What is here

| File | What it holds |
|---|---|
| `*.html` | One screen each, with its markup and its made-up data. `AppIcon.html` shows the app icon instead |
| `look.css` | The exact values: colors, sizes, borders, and spacing |
| `runtime.js` | Clicks, status marks, the colored editor, and focus |
| `flight.js` | The plane: takeoff, flight, and landing |
| `art/` | Pixel art and background textures |
| `shots/` | Screenshots of the apps under test |
| `fonts/` | The fonts, with their licenses |

## Which file wins

`look.css` wins on values, and this README wins on rules. When a rule here needs a color, it names the variable instead of repeating the value, so the two cannot drift apart. When a screen breaks a rule, the rule is right and the screen has a bug.

## Type

- **Jersey 20** is for short text that names something: titles, headings, buttons, tabs, target app names, big counts, and the caption of a live run. It is a pixel font, so it blurs together when it is small or long. Do not use it below 19 pixels or for a paragraph. It has one weight, so never make it bold. The "Test plan" entry in the plan column uses it, but the test plan names in the sidebar are smaller, so they use B612.
- **B612** is for everything people read: paragraphs, status lines, field labels, and help text. It was made for cockpit screens, and it stays clear at small sizes.
- **The code font** is for text that a computer reads too: test plans in the editor, commands, output, file and folder paths, and fields that hold a URL, a branch, or a command. Inside a sentence, a command or a file name keeps the code font, but a branch or a URL takes the sentence's font. It is the system's own, so it looks like the user's other tools.

## Color

- **Dark only.** There is no light version yet.
- **Name a color by its job,** such as `--focused` or `--problem`, never by its hue. A later theme can then change the color without making the name wrong. Some one-off colors in `look.css` have no name yet. Give each one a name when it goes into the app.
- **Text meets WCAG AA contrast,** which is 4.5:1 at body size. Check each new pair of text and background.
- **On `--card-chosen`, use `--text` or `--text-strong`.** The quiet, met, problem, and code text colors fall below 4.5:1 there.
- **The main action is a yellow button,** in `--main-button`.
- **A red button, in `--stop-button`, stops a run or confirms that something gets erased.** The button that only opens the question, such as "Delete run", is plain. "Discard" is plain too, because it drops only an unsaved edit and the saved test plan stays. "Reset and run" stays yellow, because the run is the main action.
- **A status is always written out.** Its mark and color only repeat the words, so nobody has to tell colors apart to read it.

## Selected and focused

Selected and focused look different. Every column keeps its selection in gray-blue corner brackets, `--brackets-selected`. Only the column with the keyboard focus turns yellow, with `--brackets-focus`, so the user always knows where the next key press goes.

## Shape

- **Borders are single,** in `--line`. Never draw a double border. Where two boxes meet, they share one line. There are two exceptions. An error uses `--problem` for its border. The mark that shows a click on a screenshot has two rings, so that it shows up on any app.
- **Corners are square.** Only the macOS window around the app is rounded.
- **Buttons stand up.** They have a light top edge and a dark bottom edge, and they go down when pressed.
- **Fields sink in.** They have a dark top edge inside and a light edge below. The difference shows what to press and what to fill in.

## Motion

- **Only the plane scene animates,** as `flight.js` does it. It shows the parked plane, the takeoff, one lighthouse for each finished step, and the landing.
- **The rest of the app changes instantly.** Do not add fades, slides, or other transitions. The plane is then the one thing that moves, so it is what draws the eye.
- **A wait is written out,** such as "Getting ready". Do not add a spinner or a pulse.
- **A lit lighthouse means a finished step,** not that its expected results were met.
- **With reduced motion, nothing moves.**

## Celebration

- **Celebrate a finished run, never a bug or a clean result.** A bug is a good catch but bad news for the release. Cheering a clean result would be a verdict in disguise.
- **There is no overall verdict.** A report gives its counts and its findings, and the reader decides what they mean for the release. Do not add a pass, a fail, or a score.
- **The landing is the celebration.** It plays once, when a report opens straight from a live run. Every finished run gets the same landing, whatever its report says. A stopped run lands without confetti. A failed run gets no landing, because nothing was tested.

## The monkey

The monkey is MonkeyPilot itself, and it is the only mascot. Personas get no art. A persona, such as the QA tester, appears only by name.

## The art

- **The drawn art is final for the proof of concept.** Use it as it is.
- **It is original,** and it is under the repo's [MIT license](../../LICENSE). New art must be original too. Never copy art from a real game.
- **The pilot, the plane, and the place are separate parts.** `flight.js` draws each one on its own. Keep them apart, so that a later release can swap in another plane or place.

## The app icon

[`AppIcon.html`](AppIcon.html) shows the app icon at several sizes. It has two drawings:

- **`art/app-icon.svg`** is for 32 pixels and up. The tile fills 26 of every 32 pixels, close to Apple's icon template, and the drawing is a grid of 26 by 26 squares. Export it at 32, 64, 128, 256, 512, or 1024 pixels, where every square lands on whole pixels. At any other size above 16, scale down the 1024-pixel export. The edges soften slightly.
- **`art/app-icon-16.svg`** is for 16 pixels only. Do not shrink the larger drawing to 16, because its details blur.

Leave the plain 32-pixel image (`icon_32x32.png`) out of `tauri/icons/icon.icns`. On a non-Retina screen, macOS 27 shrinks that image onto a gray plate. Without it, macOS uses the Retina 16-point image (`icon_16x16@2x.png`), which has the same pixels and gets no plate. The plain 16-pixel image gets the plate too, but it stays in, because without it macOS shrinks the larger drawing.

## Where the screenshots come from

The Flick screenshots are from a real copy of [Flick](https://github.com/zorn/flick), cropped to fit. Remember the Bananas does not exist yet, so its screenshots are drawings of it.

## Licenses

[Jersey 20](https://fonts.google.com/specimen/Jersey+20) and [B612](https://fonts.google.com/specimen/B612) are under the SIL Open Font License 1.1. Their license files are in `fonts/`. The art is under the repo's license, as [The art](#the-art) says.
