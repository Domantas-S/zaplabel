# Zaplabel

A fast, keyboard-driven tool for labelling text, images, audio and video. It runs on your own computer, and your data stays there.

> [!WARNING]
> Zaplabel is at an early stage. You can classify text and images, mark parts of a text, and draw boxes on images. Polygons, audio, video and export are not built yet. [PLAN.md](PLAN.md) shows what comes next.

## What it does

- Label texts and images with one or several labels, without touching the mouse.
- Mark names, places or anything else inside a text, in any script.
- Draw boxes on images, and zoom in to place them to the pixel.
- Show the next item at once, and save in the background.
- Keep every label in `labels.jsonl`, a plain text file that is only ever added to.
- Pick up where you left off. If saving fails, your labels are kept and sent later.

It is for one person working locally, with no accounts.

## Start

You need Linux, or macOS on Apple Silicon (not tested yet), and:

- [Blood](https://github.com/anomalyco/blood) 0.0.29
- Clang 16 or newer
- `wasm-ld`, which is part of LLVM (on Ubuntu, install `lld`)

Build it, then open the sample messages:

```sh
blood build zap.wasm.bw_call -o target/app.wasm --emit cdylib --target wasm32-unknown-unknown --opt z --lto full
blood build zap.server.main -o target/zaplabel
./target/zaplabel --data fixtures/messages
```

Go to <http://127.0.0.1:8545>. Press a number to choose a label and `Enter` to go on. `?` shows every key.

To try marking text, use `--data fixtures/interviews`. Move with `←` and `→`, hold `Shift` to select more, and press a number to mark it. `C` switches to single characters, for languages without spaces.

To try boxes, make some sample pictures with `ffmpeg`, then drag to draw and press a number:

```sh
fixtures/make-pictures.sh target/boxes 1600:1200 boxes
./target/zaplabel --data target/boxes
```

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
| `task` | Leave it out to label whole items. Use `"spans"` to mark parts of a text, or `"boxes"` to draw boxes on images. |
| `multi` | `true` if an item can have several labels |
| `question` | Heading above the labels |
| `items` | A JSONL or CSV file listing the items. Leave it out to label every image and `.txt` file in the folder. |
| `keys` | Other hotkeys: `accept`, `next`, `previous`, `undo`, `skip`, `flag`, `retry`, `next_mark`, `delete`, `characters`, `new_box`, `zoom_in`, `zoom_out`, `help`, `close` |

Each row of an `items` file has an `id`, and either a `text` or an `image` path inside the folder:

```json
{"id": "msg-001", "text": "Where is my parcel?"}
```

Then run `./target/zaplabel --data path/to/folder`. Your labels are written to `labels.jsonl` in the same folder. `start` and `end` of a mark count Unicode code points, so in Python `text[start:end]` gives the marked text. Boxes are in pixels of the original image, from its top left corner.

## Development

Zaplabel is written in Blood, including the browser UI, which compiles to WebAssembly.

| Folder | Contents |
|---|---|
| `core/` | Items, labels, hotkeys, undo and `labels.jsonl` |
| `ui/` | The screens |
| `wasm/` | Browser entry point |
| `server/` | Web server, datasets and saving |
| `dev/` | Dev server with hot reload |
| `e2e/` | Browser tests |

Before committing, run:

```sh
blood check
blood lint
blood test
```

See [PLAN.md](PLAN.md) for the design decisions, hot reload and the browser tests.

The IBM Plex fonts in `public/fonts/` are under the [SIL Open Font License](public/fonts/LICENSE.txt).
