# patplay

A pat playground: an editor in the browser, the programs run by a server
written in pat (on [patapi](https://github.com/pat-language/patapi)). It serves on 127.0.0.1 by
default.

```sh
cd ui && npm install && npm run build && cd ..   # the page (CodeMirror)
pat run                                         # http://127.0.0.1:8080
PATPLAY_PAT=~/src/pat/target/release/pat pat run   # runs with another pat
PATPLAY_PATC=~/src/pat/target/release/patc pat run # builds wasm with another patc
cd tests && pat test                            # the server's tests
```

- `GET /` the page: the editor (Python's highlighting, colours for light
  and dark), the examples, Run (Ctrl-Enter), where it runs (JIT or
  interpreter on the server, or wasm in the browser), the output with
  the exit status and the time. The code and the mode are kept in the
  browser's storage between visits.
- `GET /api/examples` the programs of `examples/` (hello, fizzbuzz,
  k-mers, classes, errors, ownership, generators, formatting, parallel
  tasks).
- `POST /api/run` `{"code": ..., "interp": false}` →
  `{"stdout", "stderr", "status", "ms", "truncated"}`.
- `POST /api/compile` `{"code": ...}` → `{"wasm", "stderr", "status",
  "ms"}`: the program built by `patc --target wasm` (under the same
  limits), the module in base64. The page runs it in a Worker with pat's
  browser host (`runtime/web/pat_wasi.js` of the pat repository beside
  this one, bundled by the build), stopped after 15 s. The server runs
  only the compiler; the program runs in the visitor's browser sandbox.
  Needs the WASI toolchain on the server (spec/tooling.md, "The wasm
  target"); std.net, std.python, std.gpu and std.process are refused
  there.

## How a run is limited

The code goes on a shell's stdin, into a fresh directory (`mktemp -d`),
and runs there with `pat run main.pat` under a CPU limit (`ulimit -t`,
10 s), a wall-clock limit (perl's `alarm`, 15 s) and a memory limit
where the system enforces `ulimit -v` (Linux; macOS ignores it); the
directory is removed after, the outputs cut at 64 KB. A program that
hits a limit ends with status 124 and says so on stderr.

These limits keep a runaway program from holding the machine; they are
not a sandbox. Before the playground is public, the server runs in a
container: no network, a read-only file system but for a tmpfs, a
memory limit, an unprivileged user (the Rust and Go playgrounds work so).

## Why the compiler stays on the server

The compiler's backends (Cranelift, LLVM) do not run in a browser, and
the interpreter's coroutines (generators, tasks, async) use corosensei,
which has no wasm port. The server compiles; the wasm mode then moves
the program's run to the browser. A public deployment offering only that
mode runs no visitor's code on the server — the compiler still reads
untrusted input, so it keeps the limits and the container.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or
  <http://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or
  <http://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally
submitted for inclusion in the work by you, as defined in the Apache-2.0
license, shall be dual licensed as above, without any additional terms or
conditions.
