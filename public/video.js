// Video control for Zaplabel: play, pause, seek and read the time. Nothing else belongs in here.
// The app writes what it wants on the current <video>: data-play is "1" or "0", and each new data-jump asks
// to seek to data-to. The answers go into <input id="clip-time"> as "TIME LENGTH WORD JUMP".
let last, jump, frame;

const current = () => document.querySelector("video[data-play]");

function say(word) {
  const v = current(), box = document.getElementById("clip-time");
  if (!v || !box) return;
  if (v.error) word = "error";
  box.value = [v.currentTime, v.readyState > 1 ? v.duration : 0, word, v.dataset.jump].join(" ");
  box.dispatchEvent(new Event("input", { bubbles: true }));
}

function tick() {
  frame = 0;
  if (!current() || current().paused) return;
  say("-");
  frame ||= requestAnimationFrame(tick);
}

function obey() {
  for (const other of document.querySelectorAll("video:not([data-play])")) other.pause();
  const v = current(), isNew = v !== last;
  last = v;
  if (!v) return;
  if (isNew || v.dataset.jump !== jump) {
    jump = v.dataset.jump;
    v.currentTime = Number(v.dataset.to);
  }
  if (v.dataset.play === "0") v.pause();
  else if (v.paused) v.play().catch(() => say(v.paused ? "pause" : "play"));
  if (isNew) say("-");
}

for (const type of ["loadeddata", "durationchange", "seeked", "play", "pause", "error"]) {
  document.addEventListener(type, (e) => {
    if (e.target !== current()) return;
    say(type === "play" || type === "pause" ? (e.target.paused ? "pause" : "play") : "-");
    if (type === "play") frame ||= requestAnimationFrame(tick);
  }, true); // These events do not bubble.
}

new MutationObserver(obey).observe(document, { subtree: true, childList: true, attributeFilter: ["data-play", "data-jump"] });
obey();
