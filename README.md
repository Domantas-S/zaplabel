# Zaplabel

A fast, keyboard-driven tool for labelling text, images, audio and video.

**[Open Zaplabel](https://zaplabel.vercel.app)** to label your own files, or **[try a demo](https://zaplabel.vercel.app/demo/)** with example data. There is nothing to install and no account. Your files and labels stay in your browser.

![Marking names in a text: "Zoë Lindqvist" is marked as a person, and the labels are on the right with their keys](docs/screenshot.png)

You can also [run it on your own computer](#run-it-on-your-computer), for larger datasets and labels that are saved as files.

> [!WARNING]
> Zaplabel is at an early stage, and only Chrome and Chromium have been tested. Polygons and playback speed are not built yet. Sometimes a jump in a video does not finish and it will not play, for a reason we have not found yet.

## What it does

- Label texts, images, sounds and videos with one or several labels, without touching the mouse.
- Mark names, places or anything else inside a text, in any script.
- Draw boxes on images, and zoom in to place them to the pixel.
- Mark when something happens in a sound or video, while it plays, and type what is said.
- Show the next item at once, and save in the background.
- Start from a model's suggestions, and accept or correct them.
- Let a second person check the labels, and see what they changed.
- Export to JSONL, CSV or COCO.
- Pick up where you left off. If saving fails, your labels are kept and sent later.

One person labels at a time. There are no accounts and no shared projects.

## Files you can open

| Data | Files |
|---|---|
| Texts | CSV or TSV with one text per row and column names in the first row, JSONL, a JSON list of objects, or one `.txt` file per text |
| Images | JPG, PNG, GIF, WebP, AVIF, BMP |
| Audio | MP3, WAV, M4A, AAC, OGG, Opus, FLAC |
| Video | MP4, WebM, M4V, MOV, OGV |

On the website, the columns can have any name, and you choose the one with the texts. Texts must be UTF-8 and can be 12 MB in all. Excel files do not open, so save them as "CSV UTF-8" first.

Your browser plays the sounds and videos, so it has to know the format. MP4 (H.264), WebM, MP3 and WAV work in Chrome. Only WAV files get a waveform.

## Have somebody check the labels

1. On the website, press `D` and download your labels as JSONL. With the program, use [`export`](#export).
2. Send the file to the other person, along with any images, sounds or videos it is about.
3. They open it all together on [the website](https://zaplabel.vercel.app). Each item opens with its labels. `Enter` confirms them, or they change them first.
4. They download the result. In the JSONL file, `annotations` has their labels, `suggested` has yours, and `changed` says whether they differ.

Flags are passed on too. Only finished items are in the file, and CSV files cannot be checked this way.

To check labels with the program instead, put the file in a new folder and name it under both `items` and `suggestions` in [`zaplabel.json`](#label-your-own-data).

## Run it on your computer

Zaplabel runs on Linux (x86-64, with glibc 2.34 or newer, such as Ubuntu 22.04) and on macOS 15 or newer with Apple silicon. You also need a browser.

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

This is for the program. The website asks for the labels itself, but can open such a folder too.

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

Then run `./zaplabel serve path/to/folder`. Your labels are written to `labels.jsonl` in the same folder, a plain text file that is only ever added to. `start` and `end` of a mark count Unicode code points, so in Python `text[start:end]` gives the marked text. Boxes are in pixels of the original image, from its top left corner. Segments are in seconds from the start.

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

The website is a folder of plain files. To build and try it:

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

The browser tests are written in Blood too. They need `ffmpeg` for the sample files, and Chrome or Chromium:

```sh
fixtures/make-pictures.sh target/pictures
fixtures/make-clips.sh target/clips
fixtures/make-clips.sh target/clips-whole classify
scripts/build.sh e2e && scripts/site.sh
target/zaplabel-e2e --test keys --chrome PATH_TO_CHROME
```

[test.yml](.github/workflows/test.yml) has the names of the other tests. Screenshots go to `target/e2e/`.

## Put the website on Vercel

In Vercel, choose **Add New > Project**, import this repository and press **Deploy**. Leave the settings alone: they are in [vercel.json](vercel.json). The first build takes a few minutes, because it installs Blood and Clang first. After that, every push to `main` updates the site, and other branches get a preview address.

## Licence

Zaplabel is under the [MIT licence](LICENSE). These parts come from others:

- `blood-web`, which the app is built with, and the Blood guide in `.claude/skills/blood/` are under the [MIT licence](.claude/skills/blood/LICENSE), © Anomaly.
- The IBM Plex fonts in `public/fonts/` are under the [SIL Open Font License](public/fonts/LICENSE.txt).
- The demo's photos, sounds and video are CC0 or public domain. [site/SOURCES.md](site/SOURCES.md) lists where they come from.
