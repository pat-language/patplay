"""Generators: `yield` in a function returning an Iterator."""

def fib() -> Iterator[int]:
    """The Fibonacci numbers.

    returns: them, without end.
    """
    var a = 0
    var b = 1
    while true:
        yield a
        var t = a + b
        a = b
        b = t

def main():
    """The first 15."""
    var out: list[int] = []
    for x in fib():
        if len(out) == 15:
            break
        out.append(x)
    print(out)
