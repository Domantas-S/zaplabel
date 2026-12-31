# Zaplabel

A fast, keyboard-driven tool for labelling text, images, audio and video. It runs on your own computer, and your data stays there.

> [!WARNING]
> Zaplabel is at an early stage and can't label a real dataset yet. What runs today is a set of test screens for the riskiest parts. [PLAN.md](PLAN.md) shows what is done and what comes next.

## What it will do

- Label text, images, audio and video in one screen, without touching the mouse.
- Show the next item at once, and save in the background.
- Keep every label in `labels.jsonl`, a plain text file that is only ever added to.
- Export to JSONL, CSV and COCO.

The first version is for one person working locally, with no accounts.

## Try the test screens

You need Linux, or macOS on Apple Silicon (not tested yet), and:

- [Blood](https://github.com/anomalyco/blood) 0.0.29
- Clang 16 or newer
- `wasm-ld`, which is part of LLVM (on Ubuntu, install `lld`)
- `ffmpeg`, to make the sample video, image and audio

Then run:

```sh
fixtures/make-risk-media.sh target/risk
blood build zap.wasm.bw_call -o target/app.wasm --emit cdylib --target wasm32-unknown-unknown --opt z --lto full
blood build zap.server.main -o target/zaplabel
./target/zaplabel
```

Open one of these pages:

| Page | Try |
|---|---|
| <http://127.0.0.1:8545/risk/keys> | Press `1`-`9`, `J`, `K` or `?` |
| <http://127.0.0.1:8545/risk/box> | Drag on the image to draw a box |
| <http://127.0.0.1:8545/risk/spans> | Move with the arrow keys, hold `Shift` to select, press `1` to label |
| <http://127.0.0.1:8545/risk/seek> | Seek in a large video |
| <http://127.0.0.1:8545/risk/video> | Step with the arrow keys, play with `Space` |
| <http://127.0.0.1:8545/risk/audio> | The same, with sound only |
| <http://127.0.0.1:8545/risk/save> | Press `Enter` to save a label to `target/risk/labels.jsonl` |

Zaplabel only accepts connections from your own computer. Don't put it on the internet: Blood is pre-alpha, and there is no login.

## Development

Zaplabel is written in Blood, including the browser UI, which compiles to WebAssembly.

| Folder | Contents |
|---|---|
| `core/` | Label data, `labels.jsonl` parsing and text offsets |
| `ui/` | The screens |
| `wasm/` | Browser entry point |
| `server/` | Web server, media files and saving |
| `dev/` | Dev server with hot reload |

Before committing, run:

```sh
blood check
blood lint
blood test
```

See [PLAN.md](PLAN.md) for the design decisions and how to use hot reload.
