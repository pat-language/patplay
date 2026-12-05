"""patplay's server: the page, the examples, and POST /api/run, which runs
a program with `pat run` under limits and answers its output.

    pat run                          # http://127.0.0.1:8080
    PATPLAY_PAT=/path/to/pat pat run # another pat binary

Each run: the code on a shell's stdin, written to a fresh directory
(`mktemp -d`), run there by `pat run main.pat` (or `--interp`) with a CPU
limit (`ulimit -t`), a wall-clock limit (perl's `alarm`) and, where the
system enforces it, a memory limit; the directory is removed after. The
limits keep a runaway program from holding the machine; they are not a
sandbox: a public deployment runs this server in a container without
network or a persistent file system.
"""

from std.fs import read_file, exists
from std.process import run_process, env_var
from std.time import perf_counter
from patapi.app import App, HTTPException, StaticFiles

# the limits of one run
CPU_SECONDS = 10
WALL_SECONDS = 15
MEMORY_KB = 2000000
OUTPUT_BYTES = 65536

@clone
class RunRequest:
    """A program to run (POST /api/run's body).

    code: the program's source.
    interp: run it with the interpreter (`pat run --interp`).
    """
    code: str
    interp: bool = false

@clone
class RunResult:
    """What a run gave.

    stdout: its standard output (cut at OUTPUT_BYTES).
    stderr: its standard error, the compiler's messages included.
    status: its exit status (124 when a limit stopped it).
    ms: the run's wall-clock time, compiling included.
    truncated: whether an output was cut.
    """
    stdout: str
    stderr: str
    status: int
    ms: int
    truncated: bool

@clone
class CompileRequest:
    """A program to build for the browser (POST /api/compile's body).

    code: the program's source.
    """
    code: str

@clone
class CompileResult:
    """What a build for the browser gave.

    wasm: the module in base64 ("" when the build failed).
    stderr: the compiler's messages.
    status: the compiler's exit status (124 when a limit stopped it).
    ms: the build's wall-clock time.
    """
    wasm: str
    stderr: str
    status: int
    ms: int

@clone
class Example:
    """An example program.

    name: its name (its file's, without .pat).
    code: its source.
    """
    name: str
    code: str

def here(rel: str) -> str:
    """A file of the repository, from its root or from tests/.

    rel: its path from the root.
    returns: a path that exists from here (rel when neither does).
    """
    if not exists(rel) and exists("../" + rel):
        return "../" + rel
    return rel

def pat_binary() -> str:
    """The pat binary runs use.

    returns: $PATPLAY_PAT, else `pat` on the PATH.
    """
    return env_var("PATPLAY_PAT").unwrap_or("pat")

def patc_binary() -> str:
    """The patc binary builds for the browser use.

    returns: $PATPLAY_PATC, else `patc` on the PATH.
    """
    return env_var("PATPLAY_PATC").unwrap_or("patc")

def cut(s: str) -> (str, bool):
    """An output cut at OUTPUT_BYTES.

    s: the output.
    returns: the text kept and whether it was cut.
    """
    if len(s) <= OUTPUT_BYTES:
        return (s, false)
    return (s.slice(0, OUTPUT_BYTES) + "\n[output cut]", true)

def run_code(req: RunRequest) -> RunResult throws HTTPException:
    """Run a program under the limits.

    req: the program and the mode.
    returns: its outputs, status and time.
    throws HTTPException: 400 for an empty program, 500 when no shell starts.
    """
    if req.code.trim() == "":
        raise HTTPException(400, "an empty program")
    var mode = ""
    if req.interp:
        mode = " --interp"
    var script = f"d=$(mktemp -d) || exit 125; cat > \"$d/main.pat\"; cd \"$d\"; ulimit -t {CPU_SECONDS}; ulimit -v {MEMORY_KB} 2>/dev/null; perl -e 'alarm shift; exec @ARGV' {WALL_SECONDS} \"$PATPLAY_BIN\" run{mode} main.pat; s=$?; cd /; rm -rf \"$d\"; if [ $s -ge 128 ]; then echo \"stopped: a limit was reached ({CPU_SECONDS} s of CPU, {WALL_SECONDS} s in all)\" >&2; exit 124; fi; exit $s"
    var t0 = perf_counter()
    var r = run_process(["/usr/bin/env", f"PATPLAY_BIN={pat_binary()}", "/bin/sh", "-c", script], req.code)
    var ms = int((perf_counter() - t0) * 1000.0)
    match r:
        case Ok(out):
            var o = cut(out.out)
            var e = cut(out.err)
            return RunResult(o[0], e[0], out.status, ms, o[1] or e[1])
        case Err(e):
            raise HTTPException(500, f"cannot start a shell: {e.message()}")

def compile_code(req: CompileRequest) -> CompileResult throws HTTPException:
    """Build a program to wasm (`patc --target wasm`), under the run limits,
    for the page to run in the visitor's browser: the server runs only the
    compiler, never the program.

    req: the program.
    returns: the module in base64, or the compiler's messages.
    throws HTTPException: 400 for an empty program, 500 when no shell starts.
    """
    if req.code.trim() == "":
        raise HTTPException(400, "an empty program")
    var script = f"d=$(mktemp -d) || exit 125; cat > \"$d/main.pat\"; cd \"$d\"; ulimit -t {CPU_SECONDS}; ulimit -v {MEMORY_KB} 2>/dev/null; perl -e 'alarm shift; exec @ARGV' {WALL_SECONDS} \"$PATPLAY_PATC\" main.pat -o main.wasm --target wasm > /dev/null; s=$?; if [ $s -eq 0 ]; then base64 < main.wasm | tr -d '\\n'; fi; cd /; rm -rf \"$d\"; if [ $s -ge 128 ]; then echo \"stopped: a limit was reached ({CPU_SECONDS} s of CPU, {WALL_SECONDS} s in all)\" >&2; exit 124; fi; exit $s"
    var t0 = perf_counter()
    var r = run_process(["/usr/bin/env", f"PATPLAY_PATC={patc_binary()}", "/bin/sh", "-c", script], req.code)
    var ms = int((perf_counter() - t0) * 1000.0)
    match r:
        case Ok(out):
            var e = cut(out.err)
            var wasm = ""
            if out.status == 0:
                wasm = out.out
            return CompileResult(wasm, e[0], out.status, ms)
        case Err(e):
            raise HTTPException(500, f"cannot start a shell: {e.message()}")

def list_examples() -> list[Example]:
    """The example programs, in order (examples/NN-name.pat).

    returns: their names and sources.
    """
    var out: list[Example] = []
    var names = ["hello", "fizzbuzz", "kmers", "classes", "errors", "ownership", "generators", "formatting", "tasks"]
    for i in range(len(names)):
        var path = here(f"examples/{i + 1:02}-{names[i]}.pat")
        match read_file(path):
            case Ok(code):
                out.append(Example(names[i], code))
            case Err(_):
                pass
    return out

def index() -> str:
    """The page.

    returns: ui/dist/index.html, or how to build it.
    """
    match read_file(here("ui/dist/index.html")):
        case Ok(html):
            return html
        case Err(_):
            return "<p>The page is not built: <code>cd ui && npm install && npm run build</code></p>"

var app = App("patplay", "0.1.0")
app.get("/", index, response_class = "text/html")
app.get("/api/examples", list_examples)
app.post("/api/run", run_code)
app.post("/api/compile", compile_code)
app.mount("/static", StaticFiles(here("ui/dist")))

def main() throws IoError, ValueError:
    """Serve on 127.0.0.1:8080 (a local address: the playground is not
    public).

    throws IoError: the port cannot be bound.
    throws ValueError: a route is malformed.
    """
    app.run("127.0.0.1", 8080)
