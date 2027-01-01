# Zaplabel

A fast, keyboard-driven tool for labelling text, images, audio and video. Everything is written in Blood. The UI uses `blood-web` and runs in the browser as WebAssembly.

Read `PLAN.md` before starting work. It holds the decisions, data format and current step. Tick off steps and update it when a decision changes.

## Blood

- Blood was released in December 2026 and is probably newer than your training data. Never guess syntax, and do not assume that Rust syntax works.
- Use the `blood` skill, `blood guide <topic>` and `blood show --docs <symbol>`.
- Ignore results about other languages named Blood. Ours is `anomalyco/blood`.
- Loop: edit, then `blood test`. Before finishing: `blood check`, `blood lint` and `blood build`.
- `blood test` runs only selected tests and may not cover `main()`, so also run the app.
- Do not upgrade Blood unless asked.
- If something looks like a compiler bug, reduce it to a small example and report it. Do not hide it with a workaround.

## Blood only

- Do not write JavaScript or TypeScript, including inline scripts, test scripts and build scripts. Do not add npm, Bun or Vite.
- CSS is fine. So is the JavaScript runtime that `blood-web` ships, but do not edit it.
- Two exceptions, approved by the user. Nothing else goes in either file:
  - `public/video.js`, a small file for video control (play, pause, seek, read the current time).
  - `public/files.js`, a small file for the website that shows pictures, sounds and videos the visitor picked. It sends nothing to a server.
- If something seems impossible without JavaScript, stop and ask. Do not add it yourself.

## blood-web

- It is experimental and changes daily. Trust the source at the pinned commit over articles or memory.
- Main reference: `examples/fullstack-todo` in the `blood-web` repo.
- Blood and `blood-web` are pinned together. Never update one alone.
- It has no API for reading text selection or controlling video. See the risk test in `PLAN.md`.
- Keep label logic in `core/`, free of UI and I/O, so it can be tested without a browser.

## Rules

- `labels.jsonl` is append-only. Never rewrite or delete lines in it.
- Never lose a label silently. Failed saves are retried and shown to the user.
- The next item must appear without waiting on the network.
- Every action has a hotkey, and every hotkey appears in the `?` overlay.
- Convert text offsets between UTF-8 bytes and code points in one place only.
- Bind to `127.0.0.1`. Never serve files from outside the dataset folder.
- Ask before adding a dependency.

## Working style

- Work on one step of `PLAN.md` at a time, then stop and report what works and what does not.
- Test UI changes in a real browser, using the keyboard. The browser tests are in `e2e/`, written in Blood. `PLAN.md` says how to run them.
- Measure speed only on key presses that bring up the next item, one test at a time.
- Commit after each working change.

## Design

Approved in step 2: [Zaplabel labelling screens](https://claude.ai/artifact/6Hgmxi5wZ5fyy5MjN8LESZ) (private to the project owner). Follow the system light or dark setting.

**Layout.** Same for every task: progress strip across the top, item in the centre, labels with their keys in a rail on the right (264 px, 1 px left border). The item must not move when a message appears or a status changes. A video fills all the room that its timeline leaves.

| Colour | Light | Dark | Use |
|---|---|---|---|
| ground | `#EEF0F0` | `#131516` | page |
| surface | `#FFFFFF` | `#1D2022` | chosen label, keycaps, dialogs |
| ink | `#16191A` | `#ECEFEF` | text, outline of the chosen label |
| muted | `#555C5F` | `#A0A8AB` | secondary text |
| line | `#D2D7D8` | `#34393C` | borders |
| cell | `#C3C9CB` | `#454C50` | items still to do, lower edge of keycaps |
| key | `#FFC61A` | `#FFC61A` | active key, text selection, box handles, playhead, flagged; text on it is `#16191A` |
| bad | `#B3261E` on `#FBE4E1` | `#FF9A8C` on `#43201C` | errors and unsaved labels |
| blue | `#2F62C9` / `#D3E1FF` | `#8DB2FF` / `#22396A` | label colour: line / fill |
| orange | `#A85200` / `#FFDFC2` | `#FFB273` / `#5A3512` | label colour: line / fill |
| teal | `#0B6F66` / `#C6ECE6` | `#6FD6C9` / `#114843` | label colour: line / fill |
| plum | `#7D3A93` / `#ECD6F3` | `#DCA6EE` / `#4C2A59` | label colour: line / fill |

- Keep yellow for the uses above, never as a label colour. Boxes on pictures use the light line colours in both themes, with a white outer edge.
- Labels take the four colours in turn: the fifth is blue again.
- Never rely on colour alone: every span, box and segment also shows or is listed with its label name.
- **Type:** IBM Plex Sans, plus IBM Plex Sans Arabic. IBM Plex Mono for keys, times, counts, coordinates and file names. Serve the fonts from `public/`, never from Google, so the tool works offline.
- **Sizes:** 30/1.5 text to classify (23 for longer texts, 16 for very long ones), 23/2.15 text with spans, 20 transcript, 16 labels, 14 everything else, 13 rail headings, 12 small keycaps. Weights 400, 500, 600.
- **Spacing:** steps of 4 px. 24 px page edge, 16 px rail edge, 8 px between rail rows. Label rows 48 px high, other targets at least 44 px.
- **Corners:** 10 px buttons and label rows, 6 px keycaps and segments, 4 px pictures, 14 px dialogs.
- **Suggestions (added in step 7, not in the approved screens):** a line above the labels says where they came from. A label that is suggested but not accepted has a dashed outline.
- **Website (added in step 9, not in the approved screens):** the first page is for the visitor's own files, with "Try a demo" second, and a list of the files that open below. Both first pages link to the code on GitHub. The demo page has one card per example. Styles are in `site/start.css`. With own files, `E Your data` and `D Download` sit next to `? Keys`. In an example, the status says that labels stay in the tab, and `E Examples` sits next to `? Keys`.
- **Progress strip:** one cell per item. Current is tall ink, done is muted, to do is a low cell, flagged is yellow with an ink edge, unsaved is red.