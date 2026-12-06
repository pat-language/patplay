// Runs one wasm module built by /api/compile, in the visitor's browser,
// with pat's browser host (pat's runtime/web/pat_wasi.js, bundled here).
// In: { wasm: ArrayBuffer, args?: string[], env?: Record<string, string> }
// (args is the full argv, argv[0] included; it defaults to ["main"]).
// Out: { fd, text } per write, then
// { done: true, code } or { done: true, error }.
// @ts-ignore: a plain JavaScript module from the pat repository
import { runPat } from "../../../pat/runtime/web/pat_wasi.js";

self.onmessage = async (ev: MessageEvent) => {
  try {
    const { code } = await runPat(ev.data.wasm, {
      args: ev.data.args ?? ["main"],
      env: ev.data.env ?? {},
      stdout: (text: string) => text && self.postMessage({ fd: 1, text }),
      stderr: (text: string) => text && self.postMessage({ fd: 2, text }),
    });
    self.postMessage({ done: true, code });
  } catch (e) {
    self.postMessage({ done: true, error: String((e as Error)?.message ?? e) });
  }
};
