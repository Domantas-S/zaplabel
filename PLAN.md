# Zaplabel: project plan

A very fast, keyboard-driven tool for humans to label datasets of text, images, audio and video. It runs locally first.

Update this file whenever a decision changes, so new sessions start with the right context.

## Status

- [x] 0. Repo and Blood setup
- [x] 1. Risk test
- [x] 2. Design
- [x] 3. Classification (text and image)
- [x] 4. Text spans
- [ ] 5. Image regions (boxes done; polygons and keypoints next)
- [ ] 6. Audio and video segments
- [ ] 7. Export and model suggestions
- [ ] 8. Release

Pinned versions: Blood `0.0.29`, `blood-web` commit `cbeb26ddccb50a23d7de113132fde259622b6a6a`. Move both together, because each `blood-web` commit is tied to one Blood version.

## Decisions

| Area | Decision | Reason |
|---|---|---|
| Language | Blood for everything: server, UI, import, export, tests | The point of the project |
| Labelling UI | Runs in the browser, written in Blood with `blood-web` and compiled to WebAssembly | The browser still decodes images and plays media for us |
| JavaScript | We write one small file, for video control only: play, pause, seek and read the current time. `blood-web` also ships its own small runtime, which is fine | `blood-web` cannot control or read a video, so marks made during playback were 0.1 to 0.4 s off in the risk test |
| Label storage | Append-only `labels.jsonl` | Simple undo, readable without our code, survives a Blood bug |
| Deployment | Local tool bound to `127.0.0.1` | Data stays private, no network delay |
| Users in v1 | One annotator, no login | Keeps the first version small |

Blood is early pre-alpha, with no compatibility promise before 1.0. Its TLS and cryptography are unaudited, so it must never face the internet directly. `blood-web` is also experimental and could change or disappear, so keep the label logic separate from the UI code.

## Repo layout

```text
.claude/
  settings.json        registers the hook
  hooks/check.sh       runs `blood check` after .blood edits
  skills/blood/        Blood's skill, from the pinned version
workspace.blood        members, version pin, access grants
core/                  data types, label state, undo, offsets (pure, no UI or I/O)
ui/                    labelling screen, using blood-web
wasm/                  browser entry point
server/                HTTP, files, labels.jsonl, import, export
dev/                   dev server with hot reload
e2e/                   browser tests, driving Chromium from Blood
public/                CSS and fonts
fixtures/              sample datasets, and a script that makes pictures
CLAUDE.md
PLAN.md
```

This follows `examples/fullstack-todo` in the `blood-web` repo, which is the main reference for wiring the parts together.

## Build and run

```sh
blood build zap.wasm.bw_call -o target/app.wasm --emit cdylib --target wasm32-unknown-unknown --opt z --lto full
blood build zap.server.main -o target/zaplabel && ./target/zaplabel          # http://127.0.0.1:8545

# Hot reload for ui/, server/ and public/. Restart it after editing core/.
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood-web/cbeb26ddccb50a23d7de113132fde259622b6a6a/js/blood-dev.js --create-dirs -o target/js/blood-dev.js
blood build zap.dev.main -o target/zaplabel-dev --dev && ./target/zaplabel-dev
```

Browser tests, each with its own server and dataset copy:

```sh
fixtures/make-pictures.sh target/pictures                # once; for pictures, missing and boxes
fixtures/make-pictures.sh target/photos 4000:3000        # once; for photos
blood build zap.e2e.main -o target/zaplabel-e2e
target/zaplabel-e2e --test keys --chrome PATH_TO_CHROMIUM
```

Tests: `keys`, `offline`, `closed`, `missing`, `spans`, `boxes`, `text`, `pictures`, `photos`. The last three measure speed, so run them one at a time with nothing else running. Build the app first. Screenshots go to `target/e2e/`.

Needs `wasm-ld` on the PATH (Ubuntu: `lld-18`, linked as `wasm-ld`). In a Codespace, Blood may refuse `/tmp/blood-locks-<uid>` because of an inherited ACL. Fix: `sudo apt-get install acl && setfacl -b -k /tmp/blood-locks-$(id -u)`.

## Tasks are built from five primitives

One labelling screen, five primitives. Do not build a separate screen per task.

| Primitive | Covers |
|---|---|
| Choice | Single or multi-label classification, ratings, A/B preference |
| Span | Entities in text, time ranges in audio and video |
| Region | Boxes, polygons, keypoints |
| Text | Transcription, captions, corrections |
| Relation | Links between spans or regions |

A project config lists the primitives in use, their labels, and the hotkey for each label.

## Data

**Input:** a folder with a `zaplabel.json`:

```json
{"name":"support-messages","items":"items.jsonl","question":"Topic","multi":false,"labels":[{"name":"Billing"},{"name":"Delivery","key":"d"}],"keys":{"skip":"s"}}
```

- `task` is `classify` (the default) for labels on the whole item, `spans` for marks in a text, or `boxes` for boxes on pictures.
- `items` is a JSONL or CSV file with one row per item: `id`, and `text` or `image` (a path inside the folder). Without `items`, every image and `.txt` file in the folder is an item, and its path is its ID.
- Every item needs a stable ID that does not depend on its position.
- Label keys are `1` to `9` unless given. `keys` changes the hotkeys for actions. Two uses of one key are refused.

**Labels:** each action appends one event to `labels.jsonl`:

```json
{"event_id":"c1f0...","type":"save","item_id":"doc-42","time":"2026-12-31T10:00:00Z","status":"done","flagged":false,"annotations":[{"kind":"choice","label":"Billing"}]}
```

`type` says what the user did: `draft`, `save`, `skip`, `flag`, `unflag` or `undo`. `status` is `open`, `done` or `skipped`. A draft is a label that was chosen but not accepted yet. A span looks like this:

```json
{"kind":"span","label":"Person","start":0,"end":13,"quote":"Zoë Lindqvist"}
```

And a box like this. The size of the picture is there to notice a replaced file, and for export:

```json
{"kind":"box","label":"Bus","x":83,"y":120,"width":420,"height":360,"image_width":1600,"image_height":1200}
```

Rules:

- The latest event for an item wins, because each one holds the item's whole state. Undo, skip and flag are events too. Never edit or delete old lines.
- The browser creates `event_id`. The server ignores an ID it has already stored, so a retry is safe.
- On startup, rebuild state from the file. If the last line is incomplete after a crash, report it and carry on without it.
- Text offsets are Unicode code points, start inclusive and end exclusive, stored with the quoted text. Blood strings are UTF-8 bytes, so convert in one place in `core/` and test with emoji and accented text.
- Region coordinates are pixels in the original image, not the scaled one on screen. A photo with a rotation mark counts as turned upright, the way it is shown. OpenCV reads it the same way, but Pillow needs `ImageOps.exif_transpose`.
- Time ranges are seconds from the start of the media.

## Speed

- Preload the next 5 to 10 items. Images can be preloaded by rendering the coming ones hidden.
- On submit, show the next item immediately and save in the background.
- Queue failed saves, retry them, and show an unsaved count. Never lose a label silently.
- Target: next preloaded item visible within 50 ms of the keypress at the 95th percentile. Measure it in the app and show it in a dev-only overlay.

## Default hotkeys

| Key | Action |
|---|---|
| `1`-`9` | Apply or arm a label |
| `Enter` | Accept and go to next |
| `J` / `K` | Next / previous item |
| Arrows | Act inside the item: move the word cursor, nudge a box, step through media |
| `Shift` + arrows | Extend the text selection, or resize a box |
| `Z` | Undo |
| `X` | Skip |
| `F` | Flag for review |
| `Space` | Play or pause media |
| `Tab` | Next region or span; with `Shift`, the previous one |
| `C` | Select text by character or by word |
| `Backspace` | Delete the selected region or span |
| `+` / `-` | Zoom in / out |
| `N` | Add a box in the middle of the view, to draw without a mouse |
| `S` | Change playback speed |
| `L` | Loop on or off |
| `R` | Try again after an error |
| `Esc` | Stop typing, or close the overlay |
| `?` | Show all hotkeys |

For audio and video, a label key starts a segment and the same key ends it. On the finished screen, `1` reviews flagged items, `2` goes to skipped ones and `3` to unfinished ones. `Esc` stops that.

Single-key hotkeys are off while a text field has focus. Users can remap keys in the project config.

## Steps

### 0. Repo and Blood setup

Set up Blood from https://github.com/anomalyco/blood and read its skill.

1. Show the install script to the user before running it. WebAssembly builds also need `wasm-ld`, which is part of LLVM.
2. Pin Blood with `toolchain: "0.0.29"` in `workspace.blood`.
3. Copy `skills/blood/` from the matching version of the Blood repo to `.claude/skills/blood/`. Show it to the user before committing.
4. Read the `blood-web` README and `examples/fullstack-todo` at the pinned commit.
5. Create the workspace with the layout above. Add `blood-web` packages as Git dependencies at the pinned commit, for example:

```sh
blood pkg add github:anomalyco/blood-web@cbeb26ddccb50a23d7de113132fde259622b6a6a --path pkg/web
```

6. Get a counter button working in the browser, served by our own Blood server.
7. Create `.claude/hooks/check.sh` and make it executable:

```bash
#!/bin/bash
# Runs `blood check` after a .blood file is edited. Exit 2 sends errors to Claude.
f=$(jq -r '.tool_input.file_path // ""')
[[ "$f" == *.blood ]] || exit 0
cd "$CLAUDE_PROJECT_DIR" && [[ -f workspace.blood ]] || exit 0
out=$(blood check 2>&1) || { echo "$out" >&2; exit 2; }
```

8. Create `.claude/settings.json`:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/check.sh"
          }
        ]
      }
    ]
  }
}
```

The hook needs `jq`, and `blood` must be on the PATH.

### 1. Risk test

Prove the risky parts with throwaway-quality code before building anything else. Everything must be Blood.

**Expected to work, from reading the source:**

- [x] Hotkeys through `Subs.shortcut`, including held keys and keys pressed very quickly.
- [x] Drawing a box on an image with pointer events and pointer capture.
- [x] Seeking in a large video with the browser's own controls. `serve_file` in the `http` package supports byte ranges.
- [x] A label is appended to `labels.jsonl`, flushed to disk before the server confirms it, and still there after the server is killed and restarted.

**Uncertain, because `blood-web` has no API for it:**

- [x] **Text spans.** It cannot read the browser's text selection. Render each word as its own element, and select words with the arrow keys or by dragging across them. Test with a 5,000-word document.
- [ ] **Video time.** It cannot play, pause, seek or read the current time of a video. Try keeping the time in Blood and setting the video's address to `clip.mp4#t=12.5` to show that moment. Check how accurate and smooth it is.
- [x] **Audio time.** Try having the server send a short WAV slice from the chosen start, playing it through `AudioBuffer`, and working out the position from the clock.

**Results** (Chromium in a 2-core Codespace, software video decoding, 45 MB VP8 clip):

| Part | Result |
|---|---|
| Hotkeys | Work. 300 keys sent with no gap arrived in order. |
| Boxes | Work. Exact to the pixel, also when the drag ends outside the image. |
| Large video | Works, but not with `http.serve_file`: it refuses ranges over 16 MB, and browsers ask for `bytes=0-`. `server/media.blood` answers with at most 2 MB. The framework's security header also blocks media, so we send our own. |
| Saving | Works. No confirmed label was lost in 5 rounds of `kill -9`. A half-written last line is skipped, reported and left in place. |
| Text spans | Work with 5,000 words. Key to painted: 21 ms at p95, or 30 ms while extending a 2,000-word selection. Needs `View.memo` per paragraph. |
| Audio time | Works. Playback starts on the exact sample. The position on screen was within 42 ms of what was played, plus the sound device's own delay, which we cannot read. |
| Video, paused | Right frame every time. About 0.3 s per step, close to the browser's own seeking here. The picture blanks during each step unless two videos are swapped, and then a step takes 0.4 s. Holding a key does not scrub smoothly. |
| Video, playing | The time on screen runs 0.1 to 0.4 s ahead of the picture, because we cannot tell when playback really starts. Pausing jumps to the time on screen, so marks are only safe while paused. |

Not tested: Firefox, Safari, touch, MP4 files, hardware video decoding.

**Decision:** the user allowed one small JavaScript file for video control. Write it in step 6. Audio stays in Blood.

### 2. Design

Use `/design` for: classification, text spans, image regions, the audio/video timeline, and the hotkey overlay. Include loading, unsaved, error and finished states.

Keep one layout for every task: item in the centre, labels with their keys in a fixed rail, progress at the top. Record the approved colours, type and spacing in `CLAUDE.md`.

**Result:** approved by the user. The screens are at [Zaplabel labelling screens](https://claude.ai/artifact/6Hgmxi5wZ5fyy5MjN8LESZ), in light and dark, and the values are in `CLAUDE.md`.

Not drawn: the character mode for text spans (step 4), and polygons and keypoints (step 5).

### 3. Classification

Text and image items, single and multi-label. Includes preloading, background saves, undo, skip, flag, resume where you left off, and the hotkey overlay.

**Done when:** 100 fixture items can be labelled without touching the mouse, and the speed target is met.

**Result:** done, except for very large photos. 100 texts and 100 pictures were labelled by keyboard, and every label was correct. Time from key press to the next item being drawn, for 100 moves in headless Chromium on a 2-core Codespace:

| Items | p50 | p95 | Longest |
|---|---|---|---|
| Text | 5 ms | 9 ms | 22 ms |
| Pictures, 1600×1200 | 9 ms | 15 ms | 31 ms |
| Photos, 4000×3000, 0.7 s each | 9 ms | **139 ms** | 196 ms |

This leaves out the monitor's own delay of up to one refresh. The app's overlay (`--dev`) counts whole frames, and says 17, 17 and 100 ms at p95.

- **Known limit:** 12 of 100 moves between 12-megapixel photos missed the target. Unpacking one takes the browser 120 to 150 ms here. We draw one picture ahead, out of sight, and drawing two was worse, because each photo was then unpacked twice. A faster computer may be enough. Otherwise, the server could send smaller copies, which needs an image library.
- A saved label survives a killed server, and an unsaved one survives a closed tab, in the browser's storage.
- `blood-web` has no load or error event for images. We ask the server whether the file is there, and watch the image's size. A damaged file is reported after 8 s.
- The status line says "Saving" only when a save takes over 300 ms, so that it does not flicker.
- Label keys and `Enter` do nothing until the item is visible, so nobody labels a picture they have not seen.
- The strip groups items when there are more than 200.

Not tested: Firefox, Safari, touch, a screen reader, CSV files in the browser (only the parser), datasets mixing text and images.

The step 1 test screens are gone. Their code for word selection, boxes, audio slices and large videos is in git at `0105e09`, for steps 4 to 6.

### 4. Text spans

Words are separate elements. Move the word cursor with the arrow keys, extend with `Shift`, then press a label key. Dragging across words also works. Allow overlapping spans, and delete or relabel by keyboard. Add a character mode for partial words and for languages without spaces.

**Done when:** offsets round-trip correctly for emoji, accents and right-to-left text.

**Result:** done. The browser test marks English, Arabic, Hebrew and Chinese text, a family emoji and a two-part accent. Python cut every saved span out of the text at its offsets and got the stored quote.

- Punctuation at the edge of a word is left out, so "Oslo," gives "Oslo". This also turns "U.S." into "U.S"; character mode can add the last dot.
- Character mode moves by what a reader sees as one character, so an emoji family is never cut in two.
- In a right-to-left line, `←` moves forwards. The first letter of a line decides its direction.
- A new mark stays chosen, so another label key corrects it. To put two labels on the same words, select them again first.
- A mark's edges cannot be moved. Delete it and mark the text again.
- `Up` and `Down` scroll the page. They cannot move the cursor by a line, because `blood-web` does not say where lines break.
- If the text was edited after it was marked, the mark is not drawn. It stays in the list with a warning.
- Overlapping marks get up to three lines under the text. More than that share the lowest one.

Not tested: touch, Firefox, Safari.

### 5. Image regions

Boxes first: draw, move, resize, nudge with arrow keys, zoom and pan. Then polygons and keypoints.

**Done when:** coordinates stay correct at every zoom level.

**Result for boxes:** done. The browser test draws around coloured squares whose places are known. Zoomed in to 759%, a box is exact to the pixel. At 100% it is within one screen pixel. It also holds for a photo stored on its side.

- `blood-web` cannot read an image's real size. We lay the picture out at full size once, out of sight, and measure it.
- A drag inside the chosen box moves it, and anywhere else draws a new one. A click chooses the smallest box there. `Esc` unselects, to draw inside a chosen box.
- An arrow key moves by one pixel, and speeds up while held. All moves in one go are saved, and undone, as one change.
- Without a chosen box, the arrow keys move the view. The middle mouse button does too.
- `Enter`, `J` and `K` refuse to leave a box without a label behind.
- With only one label, a new box gets it at once.

Not tested: touch, Firefox, Safari. There is no zoom with the mouse wheel yet.

### 6. Audio and video segments

Whole-clip labels and transcription first. Then add the JavaScript file for video control and check that marks made during playback are accurate. Then: a waveform or timeline, marking start and end by keyboard, playback speed, and looping a segment.

### 7. Export and model suggestions

Export to JSONL, CSV and COCO (boxes, polygons and keypoints). Import model suggestions and accept them with `Enter`, keeping a record of what was suggested and what the human changed.

### 8. Release

One command, `zaplabel serve ./data`. GitHub Actions runs the tests and publishes macOS (Apple Silicon) and Linux binaries.

## Not in v1

Accounts, multiple annotators, agreement scores and cloud hosting. If a team needs it later, run it behind Caddy, which handles HTTPS and login.