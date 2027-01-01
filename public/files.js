// Lets the website show files that somebody picked, without sending them anywhere. Nothing else belongs in here.
// <input id="pick"> takes the files. Texts go on to <input id="texts">, which the app reads itself. Of the others,
// <input id="media"> gets the names, and the browser's database a copy for the next visit.
// Any element with data-file then gets that file: a file input as a file, everything else as its source.
const picked = new Map(), given = new WeakMap();
const base = new Promise((done, fail) => {
  const r = indexedDB.open("zaplabel-files", 1);
  r.onupgradeneeded = () => r.result.createObjectStore("kv");
  r.onsuccess = () => done(r.result);
  r.onerror = () => fail(r.error);
});
base.catch(() => {});

function put(input, files) {
  const t = new DataTransfer();
  for (const f of files) t.items.add(f);
  input.files = t.files;
  input.dispatchEvent(new Event("change", { bubbles: true }));
}

async function keep(files, fresh) {
  const all = (await base).transaction("kv", "readwrite").objectStore("kv");
  if (fresh) all.clear();
  for (const f of files) all.put(f, f.name);
}

async function find(name) {
  if (picked.has(name)) return picked.get(name);
  const r = (await base).transaction("kv").objectStore("kv").get(name);
  return new Promise((done) => { r.onsuccess = () => done(r.result); r.onerror = () => done(); });
}

async function give(el) {
  const name = el.dataset.file;
  if (given.get(el) === name) return;
  given.set(el, name);
  const f = await find(name).catch(() => {});
  if (el.dataset.file !== name) return;
  if (el.type !== "file") el.src = f ? URL.createObjectURL(f) : "data:,";
  else if (f) put(el, [f]);
}

document.addEventListener("change", (e) => {
  if (e.target.id !== "pick" || !e.target.files.length) return;
  const all = [...e.target.files], isText = (f) => /\.(csv|tsv|jsonl?|txt)$/i.test(f.name);
  const media = all.filter((f) => !isText(f)), names = document.getElementById("media");
  for (const f of media) picked.set(f.name, f);
  keep(media, "fresh" in e.target.dataset).catch(() => {});
  names.value = JSON.stringify(media.map((f) => f.name));
  names.dispatchEvent(new Event("input", { bubbles: true }));
  put(document.getElementById("texts"), all.filter(isText));
  e.target.value = "";
});

const look = () => document.querySelectorAll("[data-file]").forEach(give);
new MutationObserver(look).observe(document, { subtree: true, childList: true, attributeFilter: ["data-file"] });
look();
