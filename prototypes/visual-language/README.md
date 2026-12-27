# Visual language prototype

This is the source for the drawings on the [MonkeyPilot visual language canvas](https://claude.ai/artifact/8e1mXQQY3VxgC7pcPaCfAp). It is a throwaway prototype and not app code. The canvas holds the output, and these scripts make it. The decisions behind the drawings live in [Chart the way to a visual language](https://github.com/zorn/monkey_pilot/issues/44).

## Rebuild the canvas files

Run these from `gen/`. They need only Python 3.

```sh
python3 build.py    # the first two rounds
python3 round9.py   # the current screens, art sheets, flight, forms, editor, and textures
python3 canvas.py   # the canvas index
```

The output goes to `canvas/project/`. Add `--local` to the first two commands to write plain HTML to `local/` instead, which opens in any browser.

A rebuild redraws the older type-style screens (`Sky*`, `Focus*`, and `CompareSkyC`) with the newer scarf. The saved copies in `canvas/project/` match the canvas as it was on December 26, 2026.

## Where things are

- `gen/art.py`: the pixel monkey, the plane, the scarf, and the first scenes.
- `gen/racer.py`: the yellow racer variations, six of the places, and the side-view pilot.
- `gen/sheets.py`: the pilots, the other planes, and the first six places.
- `gen/flight.js`: the takeoff, a lighthouse for each finished step, and the landing. `gen/flight.py` packs the art for it.
- `gen/build3.py`: the current screens, the buttons, and the selection styles.
- `gen/round7.py`: the forms and the three editors. `gen/forms.js` makes them work.
- `gen/round4.py`, `gen/round5.py`, and `gen/round6.py`: earlier changes. Each one builds on the one before it, and `round9.py` runs them all.
- `gen/textures.py`: the six background textures. `gen/round8.py` puts them on the screens, and redraws the editor with the chosen margin.
- `gen/round9.py`: the lighter cards, the landing in the corner of a report, and the report of a stopped run.
- `gen/icons.py`: the four app icon options from [issue 47](https://github.com/zorn/monkey_pilot/issues/47). Option A was chosen. Run `python3 icons.py <folder>` for the SVGs, or `python3 iconcanvas.py <folder>` for the boards on the [app icon canvas](https://claude.ai/artifact/WS1cmUQB42jLTXzsRsiUq9).
- `shots/`: screenshots of Flick. The canvas serves its own uploaded copies of them.
- `tools/`: checks for contrast and overflow, and scripts that take screenshots. Run `npm ci` first. They expect Playwright's headless Chromium in its default macOS cache. `rt.js` and `rt2.js` also need a copy of the canvas's own runtime, which is not included.

## The saved screens in docs/visual-language

`gen/land.sh <wireframe frames> <output> <fonts>` builds them from the `zorn/wireframes` branch. Run `round9.py --local` first. In `tools/`, `bananas.js` draws the demo app's screenshots, `vl.js` checks and shoots each screen, `parity.js` compares every click with the wireframes, and `walk.js` runs the flight. Once the screens are on `main`, edit them there.
