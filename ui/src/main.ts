// patplay's page: a CodeMirror editor (Python's highlighting suits pat),
// the examples from /api/examples, Run posting to /api/run — or, in the
// wasm mode, to /api/compile, the module then run in a Worker here.
import { EditorView, keymap, lineNumbers, highlightActiveLine } from "@codemirror/view";
import { EditorState } from "@codemirror/state";
import { defaultKeymap, history, historyKeymap, indentWithTab } from "@codemirror/commands";
import { python } from "@codemirror/lang-python";
import { syntaxHighlighting, HighlightStyle, indentUnit } from "@codemirror/language";
import { tags as t } from "@lezer/highlight";

// colours from the page's CSS variables: right in light and dark modes
const highlight = HighlightStyle.define([
  { tag: [t.keyword, t.controlKeyword, t.definitionKeyword, t.operatorKeyword], color: "var(--kw)" },
  { tag: [t.string, t.special(t.string)], color: "var(--str)" },
  { tag: [t.number, t.bool, t.null], color: "var(--num)" },
  { tag: [t.comment, t.lineComment], color: "var(--muted)", fontStyle: "italic" },
  { tag: [t.function(t.definition(t.variableName)), t.definition(t.className)], color: "var(--def)" },
  { tag: [t.className, t.typeName], color: "var(--type)" },
]);
const theme = EditorView.theme({
  "&": { color: "var(--fg)", backgroundColor: "var(--bg)" },
  ".cm-gutters": { backgroundColor: "var(--panel)", color: "var(--muted)", border: "none" },
  ".cm-activeLine": { backgroundColor: "var(--active)" },
  ".cm-content": { caretColor: "var(--fg)" },
  "&.cm-focused .cm-selectionBackground, .cm-selectionBackground": { backgroundColor: "var(--sel)" },
});

type Example = { name: string; code: string };
type RunResult = { stdout: string; stderr: string; status: number; ms: number; truncated: boolean };
type CompileResult = { wasm: string; stderr: string; status: number; ms: number };

const $ = (id: string) => document.getElementById(id)!;
const out = $("out");
const status = $("status");
const runButton = $("run") as HTMLButtonElement;
const select = $("examples") as HTMLSelectElement;
const mode = $("mode") as HTMLSelectElement;
try { mode.value = localStorage.getItem("patplay.mode") ?? "jit"; } catch { /* storage off */ }
mode.onchange = () => { try { localStorage.setItem("patplay.mode", mode.value); } catch { /* storage off */ } };

const view = new EditorView({
  parent: $("editor"),
  state: EditorState.create({
    doc: "",
    extensions: [
      lineNumbers(),
      highlightActiveLine(),
      history(),
      indentUnit.of("    "),
      python(),
      syntaxHighlighting(highlight),
      theme,
      keymap.of([{ key: "Mod-Enter", run: () => { run(); return true; } }, indentWithTab, ...defaultKeymap, ...historyKeymap]),
    ],
  }),
});

function setCode(code: string) {
  view.dispatch({ changes: { from: 0, to: view.state.doc.length, insert: code } });
  window.history.replaceState(null, "", "#" + encodeURIComponent(code));
}

function add(text: string, cls?: string) {
  const span = document.createElement("span");
  if (cls) span.className = cls;
  span.textContent = text;
  out.appendChild(span);
}

function show(r: RunResult) {
  out.textContent = "";
  if (r.stdout) add(r.stdout);
  if (r.stderr) add((r.stdout && !r.stdout.endsWith("\n") ? "\n" : "") + r.stderr, "err");
  add(`\n[exit ${r.status}, ${(r.ms / 1000).toFixed(2)} s${r.truncated ? ", output cut" : ""}]`, "meta");
}

// wasm mode: the server compiles, this browser runs the module in a Worker
// (stopped by Run again or after WALL_MS)
const WALL_MS = 15000;
let worker: Worker | null = null;

function runWasm(c: CompileResult): Promise<void> {
  out.textContent = "";
  if (c.status !== 0) {
    add(c.stderr, "err");
    add(`\n[build failed: exit ${c.status}, ${(c.ms / 1000).toFixed(2)} s]`, "meta");
    return Promise.resolve();
  }
  if (c.stderr) add(c.stderr, "err");
  const bytes = Uint8Array.from(atob(c.wasm), ch => ch.charCodeAt(0));
  if (worker) worker.terminate();
  const w = new Worker("/static/worker.js");
  worker = w;
  const t0 = performance.now();
  let lastNl = true;
  return new Promise(resolve => {
    const finish = (text: string) => {
      clearTimeout(timer);
      w.terminate();
      if (worker === w) worker = null;
      add(`${lastNl ? "" : "\n"}[${text}, built in ${(c.ms / 1000).toFixed(2)} s, ran in ${((performance.now() - t0) / 1000).toFixed(2)} s]`, "meta");
      resolve();
    };
    const timer = setTimeout(() => finish(`stopped after ${WALL_MS / 1000} s`), WALL_MS);
    w.onerror = e => finish(`the runner failed: ${e.message}`);
    w.onmessage = (ev: MessageEvent) => {
      const d = ev.data;
      if (!d.done) { add(d.text, d.fd === 2 ? "err" : undefined); lastNl = d.text.endsWith("\n"); return; }
      finish(d.error ? `trapped: ${d.error}` : `exit ${d.code}`);
    };
    w.postMessage({ wasm: bytes.buffer }, [bytes.buffer]);
  });
}

async function run() {
  runButton.disabled = true;
  status.textContent = "running…";
  try {
    const wasm = mode.value === "wasm";
    if (wasm) status.textContent = "building…";
    const resp = await fetch(wasm ? "/api/compile" : "/api/run", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(wasm ? { code: view.state.doc.toString() }
                                : { code: view.state.doc.toString(), interp: mode.value === "interp" }),
    });
    if (!resp.ok) {
      out.textContent = `error ${resp.status}: ${await resp.text()}`;
    } else if (wasm) {
      status.textContent = "running in this browser…";
      await runWasm(await resp.json());
    } else {
      show(await resp.json());
    }
    status.textContent = "";
  } catch (e) {
    status.textContent = `the server did not answer (${e})`;
  } finally {
    runButton.disabled = false;
  }
}

async function loadExamples() {
  const resp = await fetch("/api/examples");
  const examples: Example[] = await resp.json();
  for (const [i, ex] of examples.entries()) {
    const o = document.createElement("option");
    o.value = String(i);
    o.textContent = ex.name;
    select.appendChild(o);
  }
  select.onchange = () => setCode(examples[Number(select.value)].code);
  const saved = (() => { try { return localStorage.getItem("patplay.code"); } catch { return null; } })();
  const h = window.location.hash;
  const fromHash = h.length > 1 ? decodeURIComponent(h.slice(1)) : null;
  setCode(fromHash ?? saved ?? examples[0]?.code ?? "");
}

view.dom.addEventListener("input", () => {
  try { localStorage.setItem("patplay.code", view.state.doc.toString()); } catch { /* storage off */ }
});
runButton.onclick = run;
loadExamples();
