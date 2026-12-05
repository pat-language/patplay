"""Parallel work: `par_map` runs a function over a list on every core (no
global lock)."""

def collatz(n: int) -> int:
    """The number of Collatz steps from n to 1.

    n: the start.
    returns: the steps.
    """
    var steps = 0
    var x = n
    while x != 1:
        if x % 2 == 0:
            x = x / 2
        else:
            x = 3 * x + 1
        steps += 1
    return steps

def main():
    """The longest chains below 100 000."""
    var ns = list(range(1, 100000))
    var steps = par_map(ns, collatz)
    var best = max([(steps[i], ns[i]) for i in range(len(ns))])
    print(f"{best[1]} takes {best[0]} steps")
