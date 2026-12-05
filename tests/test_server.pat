"""patplay's server: the examples, a run, an empty program, a compile
error (through patapi's TestClient; the runs use $PATPLAY_PAT or the
`pat` on the PATH)."""

from patapi.testing import TestClient
from patplay.server import app

def test_examples():
    """The examples are listed in order, with their sources."""
    var c = TestClient(app)
    var r = c.get("/api/examples")
    assert r.status == 200
    assert r.body.starts_with("[{\"name\":\"hello\"")
    assert "fizzbuzz" in r.body

def test_run():
    """A program's output and status come back."""
    var c = TestClient(app)
    var r = c.post("/api/run", "{\"code\": \"\\\"\\\"\\\"T.\\\"\\\"\\\"\\n\\ndef main():\\n    \\\"\\\"\\\"Run.\\\"\\\"\\\"\\n    print(6 * 7)\\n\"}")
    assert r.status == 200, r.body
    assert "\"stdout\":\"42\\n\"" in r.body, r.body
    assert "\"status\":0" in r.body

def test_errors():
    """An empty program is refused; a compile error is the run's stderr."""
    var c = TestClient(app)
    assert c.post("/api/run", "{\"code\": \"  \"}").status == 400
    var r = c.post("/api/run", "{\"code\": \"\\\"\\\"\\\"T.\\\"\\\"\\\"\\n\\ndef main():\\n    \\\"\\\"\\\"Run.\\\"\\\"\\\"\\n    print(nope)\\n\", \"interp\": true}")
    assert r.status == 200
    assert "undefined name `nope`" in r.body, r.body
    assert "\"status\":1" in r.body

def test_compile():
    """A program builds to a wasm module in base64 (its first bytes `\0asm`
    are `AGFzbQ`); a compile error comes back as the build's stderr."""
    var c = TestClient(app)
    var r = c.post("/api/compile", "{\"code\": \"\\\"\\\"\\\"T.\\\"\\\"\\\"\\n\\ndef main():\\n    \\\"\\\"\\\"Run.\\\"\\\"\\\"\\n    print(6 * 7)\\n\"}")
    assert r.status == 200, r.body
    assert "\"wasm\":\"AGFzbQ" in r.body, r.body
    assert "\"status\":0" in r.body
    var bad = c.post("/api/compile", "{\"code\": \"\\\"\\\"\\\"T.\\\"\\\"\\\"\\n\\ndef main():\\n    \\\"\\\"\\\"Run.\\\"\\\"\\\"\\n    print(nope)\\n\"}")
    assert bad.status == 200
    assert "undefined name `nope`" in bad.body, bad.body
    assert "\"wasm\":\"\"" in bad.body
    assert c.post("/api/compile", "{\"code\": \"\"}").status == 400
