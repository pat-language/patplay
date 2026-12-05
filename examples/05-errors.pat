"""Errors: a function declares what it throws, and `try` catches it. A
panic (an index out of range) is not catchable."""

def parse_age(s: str) -> int throws ValueError:
    """An age from text.

    s: the text.
    returns: the age.
    throws ValueError: not a number, or negative.
    """
    var n = 0
    match s.parse_int():
        case Some(v):
            n = v
        case None:
            raise ValueError(f"not a number: {s}")
    if n < 0:
        raise ValueError(f"a negative age: {n}")
    return n

def main():
    """Parse a few ages."""
    for s in ["42", "-3", "abc"]:
        try:
            print(s, "->", parse_age(s))
        except ValueError as e:
            print(s, "-> error:", e.message())
