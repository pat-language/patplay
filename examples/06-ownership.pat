"""Ownership: a value has one owner; `move` hands it over, `.clone()`
copies it. Uncomment the last line: the compiler refuses it."""

def total(xs: list[int]) -> int:
    """A sum (a shared borrow of the list).

    xs: the numbers.
    returns: their sum.
    """
    var s = 0
    for x in xs:
        s += x
    return s

def main():
    """Borrow, copy, move."""
    var a = [1, 2, 3]
    print(total(a))
    var b = a.clone()
    b.append(4)
    var c = move a
    print(b, c)
    # print(a)   # error: use of moved value `a`
