# Zaplabel: project plan

A very fast, keyboard-driven tool for humans to label datasets of text, images, audio and video. It runs locally first.

Update this file whenever a decision changes, so new sessions start with the right context.

## Status

- [x] 0. Repo and Blood setup
- [x] 1. Risk test
- [x] 2. Design
- [x] 3. Classification (text and image)
- [x] 4. Text spans
- [x] 5. Image regions (boxes; polygons and keypoints are postponed)
- [x] 6. Audio and video segments (without playback speed)
- [x] 7. Export and model suggestions
- [ ] 8. Release
- [x] 9. Website: your own files, and a demo

Pinned versions: Blood `0.0.29`, `blood-web` commit `cbeb26ddccb50a23d7de113132fde259622b6a6a`. Move both together, because each `blood-web` commit is tied to one Blood version.

## Decisions

| Area | Decision | Reason |
|---|---|---|
| Language | Blood for everything: server, UI, import, export, tests | The point of the project |
| Labelling UI | Runs in the browser, written in Blood with `blood-web` and compiled to WebAssembly | The browser still decodes images and plays media for us |
| JavaScript | We write two small files. `public/video.js` is for video control only: play, pause, seek and read the current time. `public/files.js` is for the website only: it shows files that the visitor picked. `blood-web` also ships its own small runtime, which is fine | `blood-web` cannot control or read a video, so marks made during playback were 0.1 to 0.4 s off in the risk test. It also refuses the `blob:` addresses that picked files need |
| Label storage | Append-only `labels.jsonl` | Simple undo, readable without our code, survives a Blood bug |
| Deployment | Local tool bound to `127.0.0.1`. The website is plain files and keeps everything in the browser | Data stays private, no network delay |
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
server/                the program: commands, HTTP, files, labels.jsonl, export
dev/                   dev server with hot reload
e2e/                   browser tests, driving Chromium from Blood
public/                CSS, fonts, and the two JavaScript files: video control, and picked files
scripts/               building and packing, also used by GitHub Actions
.github/workflows/     tests on every push; downloads
docs/                  the screenshot in the README
site/                  the website: styles, demo examples, and where they came from
fixtures/              sample datasets, and scripts that make pictures and clips
CLAUDE.md
PLAN.md
```

This follows `examples/fullstack-todo` in the `blood-web` repo, which is the main reference for wiring the parts together.

## Build and run

```sh
scripts/build.sh                                         # add e2e for the browser tests too
./target/zaplabel serve fixtures/messages                # http://127.0.0.1:8545

# Hot reload for ui/, server/ and public/. Restart it after editing core/.
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood-web/cbeb26ddccb50a23d7de113132fde259622b6a6a/js/blood-dev.js --create-dirs -o target/js/blood-dev.js
blood build zap.dev.main -o target/zaplabel-dev --dev && ./target/zaplabel-dev
```

Browser tests, each with its own server and dataset copy:

```sh
fixtures/make-pictures.sh target/pictures                # once; for pictures, missing, boxes and suggest-boxes
fixtures/make-pictures.sh target/photos 4000:3000        # once; for photos
fixtures/make-clips.sh target/clips                      # once; for clips
fixtures/make-clips.sh target/clips-whole classify       # once; for whole
scripts/build.sh e2e
target/zaplabel-e2e --test keys --chrome PATH_TO_CHROMIUM
```

Tests: `keys`, `offline`, `closed`, `missing`, `spans`, `boxes`, `whole`, `suggest`, `suggest-boxes`, `site`, `own`, `own-media`, `clips`, `text`, `pictures`, `photos`. `site`, `own` and `own-media` need `scripts/site.sh` first. The last four measure time, so run them one at a time with nothing else running. Build the app first. Screenshots go to `target/e2e/`.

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
{"name":"support-messages","items":"items.jsonl","question":"Topic","multi":false,"labels":[{"name":"Billing"},{"name":"Delivery","key":"d"}],"keys":{"flag":"g"}}
```

- `task` is `classify` (the default) for labels on the whole item, `spans` for marks in a text, `boxes` for boxes on pictures, or `segments` for stretches of a sound or video.
- `transcribe: true` adds a text field for what is said: for each segment, or for the whole clip with `classify`. With `classify`, `labels` may then be left out.
- `items` is a JSONL or CSV file with one row per item: `id`, and `text`, `image`, `audio` or `video` (the last three are paths inside the folder). Without `items`, every image, sound, video and `.txt` file in the folder is an item, and its path is its ID.
- `suggestions` is a JSONL file with what a model proposes, see below.
- Every item needs a stable ID that does not depend on its position.
- Label keys are `1` to `9` unless given. `keys` changes the hotkeys for actions. Two uses of one key are refused.

**Labels:** each action appends one event to `labels.jsonl`:

```json
{"event_id":"c1f0...","type":"save","item_id":"doc-42","time":"2026-12-31T10:00:00Z","status":"done","flagged":false,"annotations":[{"kind":"choice","label":"Billing"}]}
```

`type` says what the user did: `draft`, `save`, `flag`, `unflag` or `undo`. `status` is `open` or `done`. A draft is a label that was chosen but not confirmed yet. Older files also have `skip` and `skipped`, which count as open. A span looks like this:

```json
{"kind":"span","label":"Person","start":0,"end":13,"quote":"Zoë Lindqvist"}
```

And a box like this. The size of the picture is there to notice a replaced file, and for export:

```json
{"kind":"box","label":"Bus","x":83,"y":120,"width":420,"height":360,"image_width":1600,"image_height":1200}
```

A segment, and the words typed for a whole clip. `text` on a segment is there only if something was typed:

```json
{"kind":"segment","label":"Speaker B","start":10.4,"end":18.9,"text":"We moved here in the spring"}
{"kind":"text","text":"We moved here in the spring"}
```

**Suggestions:** one line per item, with the same annotations as in `labels.jsonl`. `model` is optional, and so is the `quote` of a span:

```json
{"item_id":"doc-42","model":"topic-model-2","annotations":[{"kind":"choice","label":"Billing"}]}
```

Every event of an item that started from a suggestion has it under `suggested`, as `{"model":…,"annotations":[…]}`. So `labels.jsonl` alone says what was suggested and what the person made of it.

Rules:

- The latest event for an item wins, because each one holds the item's whole state. Undo and flag are events too. Never edit or delete old lines.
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
| `Enter` | Confirm what is chosen, whether no label, one or several, and go to the next item |
| `J` / `K` | Back / skip ahead, without confirming |
| Arrows | Act inside the item: move the word cursor, nudge a box, step through media |
| `Shift` + arrows | Extend the text selection, resize a box, or step by 0.04 s |
| `Z` | Undo |
| `F` | Flag for review |
| `Space` | Play or pause media |
| `Tab` | Next region or span; with `Shift`, the previous one |
| `C` | Select text by character or by word |
| `Backspace` | Delete the selected region or span |
| `+` / `-` | Zoom in / out |
| `N` | Add a box in the middle of the view, to draw without a mouse |
| `S` | Change playback speed (not built yet) |
| `L` | Loop on or off |
| `T` | Type what is said |
| `Ctrl` + `Enter` | Play or pause while typing |
| `I` / `O` | Start / end the chosen segment at the current time |
| `R` | Try again after an error |
| `Esc` | Stop typing, or close the overlay |
| `?` | Show all hotkeys |

For audio and video, a label key starts a segment and the same key ends it. On the finished screen, `1` reviews flagged items and `2` goes to unfinished ones. `Esc` stops that.

`Enter` always goes on, with two exceptions: a box without a label and a moment without an end, which would be lost. An item that was not on screen yet, or cannot be shown, stays unfinished. `J` and `K` say so when they leave labels unconfirmed.

With `auto_next`, choosing a label also confirms it and goes on. This only works with one label per item and nothing to type. `E` in a demo example asks before it forgets labels.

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

**Decision:** the user allowed one small JavaScript file for video control. Write it in step 6. Step 6 also plays sounds through it, in a `<video>` element.

### 2. Design

Use `/design` for: classification, text spans, image regions, the audio/video timeline, and the hotkey overlay. Include loading, unsaved, error and finished states.

Keep one layout for every task: item in the centre, labels with their keys in a fixed rail, progress at the top. Record the approved colours, type and spacing in `CLAUDE.md`.

**Result:** approved by the user. The values are in `CLAUDE.md`.

Not drawn: the character mode for text spans (step 4), and polygons and keypoints (step 5).

### 3. Classification

Text and image items, single and multi-label. Includes preloading, background saves, undo, flag, resume where you left off, and the hotkey overlay.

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

**Postponed by the user (December 2026):** polygons and keypoints. Drafts of both, not approved, are with the other screens on the design canvas.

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

**Result:** done, except playback speed. Everything below was tested by keyboard in headless Chromium on a 2-core Codespace, with VP8, H.264, WAV and MP3 files.

- **Marks made while playing are right to the frame.** The test video shows its own frame number. The number on screen was read just before and just after each key press. In two runs of 8 marks, none was more than 12 ms outside those two, which is less than half a frame at 30 frames a second. The risk test was 0.1 to 0.4 s off.
- `public/video.js` plays, pauses, seeks and reads the time, and nothing else. The app writes `data-play`, `data-to` and `data-jump` on the `<video>` element. The file answers through a hidden text field, once per frame while playing. An answer from before the last jump is ignored.
- **Sounds use the same player**, in a `<video>` element, not `AudioBuffer` as in the risk test. That way MP3 and the other formats the browser knows work too, with one kind of playback to maintain.
- **Playback speed is not built.** It needs one more line in `video.js`, and the user allowed only play, pause, seek and reading the time.
- The waveform is for WAV files only. The server reads 480 bars for the part on screen. In long files it samples each bar, so a very short sound can be missed. Other sounds get the timeline without a wave.
- A label key starts a segment and the same key ends it. Several labels can be open at once. `Enter`, `J` and `K` refuse to leave an open segment behind. With a chosen segment, a label key changes its label, and `Esc` unselects it.
- The mouse can move the time and choose a segment, but not drag its edges. `I` and `O` move them.
- Typed words are saved after 0.6 s without typing, and before anything else happens. Closing the tab sooner than that loses the last ones.
- Only the next clip is loaded ahead. Moving on faster than that shows "Loading".
- A recording without a length in the file, as some browsers make, counts as broken.

Not tested: Firefox, Safari, touch, long or very large files, and how far the sound itself lags behind the time shown.

### 7. Export and model suggestions

Export to JSONL, CSV and COCO (boxes, polygons and keypoints). Import model suggestions and accept them with `Enter`, keeping a record of what was suggested and what the human changed.

**Result:** done. Both directions were tested in the browser and on the command line, and Python read the exports back.

Suggestions:

- An item nobody has labelled opens with its suggestion filled in. `Enter` accepts it, and any other key changes it as usual. The label panel says where the labels came from, and a suggested label has a dashed outline. This was not part of the approved design.
- With one label per item, the key of the suggested label agrees with it instead of taking it off.
- What a person did always wins. A new suggestions file only changes items that are still untouched.
- A suggestion that does not fit is refused at startup, with its line number: an unknown label, a place outside the text, or a quote that does not match. Suggestions for items outside the dataset are ignored and counted.
- Scores are ignored, so items are not sorted by how sure the model was.

Export, with `zaplabel export FOLDER FILE`:

- The name decides the format: `.jsonl`, `.csv`, or `.json` for COCO, which is for boxes only.
- It holds finished items only. Unfinished ones are counted in the message, together with how many suggestions were accepted or changed.
- It never overwrites a file, so it cannot damage `labels.jsonl`. It can run while the app is open.
- JSONL has one line per item, with the suggestion and whether it was `changed`. CSV has one row per mark, and one without a label for a finished item that has none.
- COCO leaves out flags and suggestions. It has no polygons or keypoints, as those are postponed. Picture sizes come from the files, for PNG and JPEG only; other kinds are listed without a size.
- There is no export button in the app.

### 8. Release

One command, `zaplabel serve ./data`. GitHub Actions runs the tests and publishes macOS (Apple Silicon) and Linux binaries.

**Result:** built, but nothing is published yet.

- `zaplabel serve FOLDER` and `zaplabel export FOLDER FILE`. The program looks for `app.wasm` and `public/` next to itself, or one folder up in the repository.
- A download is a folder, not a single file, because Blood cannot put files inside a program.
- Linux needs glibc 2.34, because it is built on Ubuntu 24.04. `BLOOD_CPU=generic` makes it run on older processors too.
- `test.yml` runs on every push: check, lint, unit tests and all browser tests except speed. Those are left out, because shared machines are too uneven.
- `release.yml` builds and packs on Linux and macOS, unpacks the download elsewhere, and runs four browser tests on it. It runs when the packaging or the browser tests change, and for version tags.
- The macOS program is not signed, so macOS blocks it until the user allows it.

**To publish:** set `version` in `server/main.blood`, merge, then push a tag such as `v0.1.0`. This makes a draft release. Look at it on GitHub, then publish it there.

### 9. Website

A website for Vercel, made of plain files. The first page asks for the visitor's own files. "Try a demo" leads to six examples, for people with no data at hand. It is in this repository because it is the normal app with a setting changed.

**Result:** online at <https://zaplabel.vercel.app> since 1 January 2027.

- `scripts/site.sh` writes it to `target/site`. `zaplabel-site serve` shows it the way a web host would.

**Your own files** (`Props.own`, `ui/home.blood`, `core/own.blood`)

- Takes CSV, TSV, JSON, JSONL and text files, pictures, sounds and videos, or a dataset with its `zaplabel.json`. Nothing is sent to a server.
- One project at a time, kept in the browser's database `zaplabel`: `project`, and the labels under `log/PROJECT/VISIT/NUMBER`, in pieces of up to 64 KB. Every visit writes only its own pieces, so two open tabs cannot overwrite each other. Loading sorts all events by time.
- `blood-web` refuses `blob:` addresses, so it cannot show a picked picture. `public/files.js` does that, and keeps copies in the database `zaplabel-files`. The site's security policy allows `blob:` for pictures, sounds and videos. The program's does not.
- Limits: 12 MB of text, 5000 text files, and no waveform for sounds above 60 MB. The browser decides how much it keeps in all, and may clear it, so the page tells people to download their labels.
- Label keys cannot be `E` or `D`, which the website needs itself.
- If the browser refuses to keep anything, the page says so and works until the tab is closed. This is not covered by a browser test.
- The first page lists the files that open, with samples. Keep the list in `ui/home.blood` in step with `is_image`, `is_sound` and `is_video`.

**Checking labels** (`Review` in `core/own.blood`)

- Somebody can open a JSONL download to check its labels. They become the suggestions of a new project, so the next download says what was changed. `Project.checks` is true when `items` and `suggestions` are the same file, which works in the program too.
- For this, each exported line has the `task` and the `options`, which are all labels of the project. Without them, a checker could not choose a label that nobody had used. Files from before have neither, so the labels come from what was used.
- A flag is passed on in `suggested.flagged`. Who labelled an item is not recorded, and a model's first suggestion is replaced by the labels that are being checked.
- CSV files cannot be checked: they leave out the texts of marked spans, and the labels nobody used. The page says so.

**Examples** (`Props.demo`, in `site/`)

- `Props.demo` holds the example's folder. With it set, events are not sent, files are asked for by name, and the page shows `E` to go back to the examples. Nothing is kept: a reload starts over.
- The end screen shows the visitor's own labels in the export format.
- A plain file cannot work out a waveform for the part on screen. Each WAV has a `.wav.json` with 200 bars per second, and the app picks from those.
- File names in `site/` may only use a-z, 0-9, `-` and `.`. An example can have at most 50 items.
- `site/SOURCES.md` lists where the photos, sounds and video come from. All are CC0 or public domain.
- `vercel.json` carries the content security policy. `zaplabel-site build` stops if it differs from the one in the code.
- The examples are under `/demo/`, such as `/demo/messages/`. They used to be at `/messages/`, where browsers that had opened the first demo kept showing the old page. Web hosts must tell browsers to check pages again each time, as Vercel does and `zaplabel-site serve` does now.
- The app, scripts and styles have `?v=` and a hash of their contents behind their addresses. Without it, a browser that kept the older app showed "All 0 items are done" on the new first page.

**Deploying**

- Vercel builds the site from GitHub. `vercel.json` holds the settings, and `scripts/vercel.sh` installs Clang 20, `lld` and the pinned Blood, then builds.
- Both commands work in a container of Amazon Linux 2023, the system Vercel's build machines are based on, which is a way to try changes to them.

**Checked on the live site:** the security headers, range requests (for jumping to a place in the video), and `app.wasm` sent compressed (280 KB). The `site`, `own` and `own-media` browser tests pass there, in Chromium only.

## Open problems

- A jump in a video sometimes does not finish, so playing does not start. The `clips` test then fails with "the segment did not repeat": the time shown is 3.00 s, but the picture is still from about 10 s, more than three seconds later. This happened once on GitHub, and here in 2 of about 30 runs, both while other tests were running. It did not happen in 48 runs with Chrome's logging on (`--log-net-log`), so the cause is unknown. The browser test only covers the program's own server, not the website. Look at the range requests for `film.webm` first.

## Not in v1

Accounts, multiple annotators, agreement scores, and a server that stores data for others. If a team needs it later, run it behind Caddy, which handles HTTPS and login.