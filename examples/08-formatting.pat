"""Format specs, as Python's: width, alignment, precision, grouping."""

def main():
    """A small table."""
    var rows = [("E. coli", 4641652, 0.508), ("S. aureus", 2821361, 0.329), ("B. subtilis", 4215606, 0.435)]
    print(f"{'species':<12} {'length':>11} {'GC':>6}")
    for r in rows:
        print(f"{r[0]:<12} {r[1]:>11,} {r[2]:>6.1%}")
    print(format(255, "#x"), format(3.14159, ".3e"), format("pat", "*^9"))
