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
- One exception, approved by the user: a single small JavaScript file for video control (play, pause, seek, read the current time), written in step 6. Nothing else goes in it.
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
- Test UI changes in a real browser, using the keyboard.
- Commit after each working change.

## Design

Fill in after step 2: colours, type, spacing.