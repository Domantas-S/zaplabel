# Zaplabel

A fast, keyboard-driven tool for labelling text, images, audio and video. It runs on your own computer or in your browser, and your data stays there.

> [!WARNING]
> Zaplabel is at an early stage. You can label text, images, audio and video. Polygons and playback speed are not built yet. [PLAN.md](PLAN.md) shows what comes next.

## What it does

- Label texts, images, sounds and videos with one or several labels, without touching the mouse.
- Mark names, places or anything else inside a text, in any script.
- Draw boxes on images, and zoom in to place them to the pixel.
- Mark when something happens in a sound or video, while it plays, and type what is said.
- Show the next item at once, and save in the background.
- Start from a model's suggestions, and accept or correct them.
- Export to JSONL, CSV or COCO.
- Keep every label in `labels.jsonl`, a plain text file that is only ever added to.
- Pick up where you left off. If saving fails, your labels are kept and sent later.

It is for one person working locally, with no accounts.

## Start

Zaplabel runs on Linux (x86-64, with glibc 2.34 or newer, such as Ubuntu 22.04) and on macOS 15 or newer with Apple silicon. You also need a browser. Only Chrome and Chromium have been tested.

There is no release yet, so for now [build it yourself](#development). Once there is one, download the file for your system from [Releases](https://github.com/Domantas-S/zaplabel/releases), unpack it, and open the sample messages:

```sh
tar -xzf zaplabel-*.tar.gz
cd zaplabel-*/
./zaplabel serve samples/messages
```

On a Mac, the system blocks programs from unknown makers. If you trust this one, run `xattr -dr com.apple.quarantine .` in the folder first. Keep the files in the folder together.

Go to <http://127.0.0.1:8545>. Press a number to choose a label, and `Enter` to confirm and go on. Confirming without a label is fine too. `J` and `K` go back and ahead without confirming. `?` shows every key.

To try marking text, open `samples/interviews`. Move with `←` and `→`, hold `Shift` to select more, and press a number to mark it. `C` switches to single characters, for languages without spaces.

To try boxes, make some sample pictures with `ffmpeg` in the source code folder, then drag to draw and press a number:

```sh
fixtures/make-pictures.sh target/boxes 1600:1200 boxes
./target/zaplabel serve target/boxes
```

To try sounds and videos, make some samples. `Space` plays, a number starts a segment, and the same number ends it. `T` lets you type what is said, and `Esc` goes back to the hotkeys.

```sh
fixtures/make-clips.sh target/clips
./target/zaplabel serve target/clips
```

Two of these six samples are broken on purpose.

Zaplabel only accepts connections from your own computer. Don't put it on the internet: Blood is pre-alpha, and there is no login.

## Label your own data

Put a `zaplabel.json` in the folder with your files:

```json
{
  "name": "holiday-photos",
  "question": "What is in it?",
  "multi": true,
  "labels": [{ "name": "People" }, { "name": "Animals" }, { "name": "Food", "key": "f" }],
  "keys": { "flag": "g" }
}
```

| Setting | Meaning |
|---|---|
| `labels` | The labels. Keys are `1` to `9` unless you give one. |
| `task` | Leave it out to label whole items. Use `"spans"` to mark parts of a text, `"boxes"` to draw boxes on images, or `"segments"` to mark stretches of a sound or video. |
| `transcribe` | `true` to type what is said in each segment, or in the whole clip |
| `multi` | `true` if an item can have several labels |
| `auto_next` | `true` to confirm a label and go on as soon as you choose it. Only with one label per item and nothing to type. |
| `question` | Heading above the labels |
| `items` | A JSONL or CSV file listing the items. Leave it out to label every image, sound, video and `.txt` file in the folder. |
| `suggestions` | A JSONL file with a model's suggestions, see below |
| `keys` | Other hotkeys: `accept`, `next`, `previous`, `undo`, `flag`, `retry`, `next_mark`, `delete`, `characters`, `new_box`, `zoom_in`, `zoom_out`, `play`, `loops`, `write`, `set_start`, `set_end`, `help`, `close` |

Each row of an `items` file has an `id`, and a `text`, or the path of an `image`, `audio` or `video` file inside the folder:

```json
{"id": "msg-001", "text": "Where is my parcel?"}
```

Then run `./zaplabel serve path/to/folder`. Your labels are written to `labels.jsonl` in the same folder. `start` and `end` of a mark count Unicode code points, so in Python `text[start:end]` gives the marked text. Boxes are in pixels of the original image, from its top left corner. Segments are in seconds from the start.

Your browser plays the files, so it has to know the format. MP4 (H.264), WebM, MP3 and WAV work in Chrome. Only WAV files get a waveform.

## Use a model's suggestions

Write one line per item, and name the file under `suggestions` in `zaplabel.json`:

```json
{"item_id": "msg-001", "model": "topic-model-2", "annotations": [{"kind": "choice", "label": "Delivery"}]}
```

Each item opens with its suggestion filled in. Press `Enter` to accept it, or change it first. `labels.jsonl` keeps both the suggestion and your answer. Try it with `samples/suggestions`.

The other kinds look like this. Text positions count code points, boxes are in pixels, and segments are in seconds:

```json
{"kind": "span", "label": "Person", "start": 0, "end": 13}
{"kind": "box", "label": "Bus", "x": 83, "y": 120, "width": 420, "height": 360}
{"kind": "segment", "label": "Speaker B", "start": 10.4, "end": 18.9}
```

## Export

```sh
./zaplabel export path/to/folder finished.csv
```

The name decides the format: `.jsonl`, `.csv`, or `.json` for COCO (boxes only). Only finished items are written, and a file that already exists is never replaced.

## Development

To build it you need [Blood](https://github.com/anomalyco/blood) 0.0.29, Clang 16 or newer, and `wasm-ld`, which is part of LLVM (on Ubuntu, install `lld`).

```sh
scripts/build.sh
./target/zaplabel serve fixtures/messages
```

Zaplabel is written in Blood, including the browser UI, which compiles to WebAssembly. There are two small exceptions: `public/video.js` plays, pauses and seeks, and `public/files.js` shows files that you pick on the website.

The website lets people label their own files without installing anything, and has a demo. Files and labels stay in the browser. It is a folder of plain files. To build and try it:

```sh
scripts/build.sh && scripts/site.sh
./target/zaplabel-site serve    # http://127.0.0.1:8546
```

| Folder | Contents |
|---|---|
| `core/` | Items, labels, hotkeys, undo and `labels.jsonl` |
| `ui/` | The screens |
| `wasm/` | Browser entry point |
| `server/` | Web server, datasets and saving |
| `dev/` | Dev server with hot reload |
| `e2e/` | Browser tests |
| `site/` | The website: styles and demo examples |
| `scripts/` | Building and packing |

Before committing, run:

```sh
blood check
blood lint
blood test
```

See [PLAN.md](PLAN.md) for the design decisions, hot reload and the browser tests.

## Put the website on Netlify

Netlify's own machines cannot build Blood, so build the site yourself and upload it. You need `curl`, `jq`, `zip` and a [personal access token](https://app.netlify.com/user/applications#personal-access-tokens). Pick a free name, which becomes `https://NAME.netlify.app`:

```sh
read -rs NETLIFY_AUTH_TOKEN && export NETLIFY_AUTH_TOKEN   # paste the token, then press Enter
scripts/build.sh && scripts/site.sh
scripts/deploy.sh NAME --new
```

Leave out `--new` when you update the site later. At the end, the script checks that the live site sends what the app needs. Don't link the repository to Netlify: its build stops on purpose.

## Fonts

The IBM Plex fonts in `public/fonts/` are under the [SIL Open Font License](public/fonts/LICENSE.txt).
