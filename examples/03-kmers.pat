"""Counting k-mers: a dict, a sort by a tuple key, format specs."""

def kmers(seq: str, k: int) -> dict[str, int]:
    """The k-mers of a sequence and their counts.

    seq: the sequence.
    k: the k-mer length.
    returns: each k-mer's count.
    """
    var counts: dict[str, int] = {}
    for i in range(len(seq) - k + 1):
        var w = seq.slice(i, i + k)
        counts.set(w, counts.get(w).unwrap_or(0) + 1)
    return counts

def main():
    """The most frequent 3-mers of a short sequence."""
    var seq = "ACGTACGTTGCAACGTAGCTAGCTACGATCGA"
    var counts = kmers(seq, 3)
    var top = sorted(counts.items(), key = lambda kv: (-kv[1], kv[0]))
    var total = len(seq) - 2
    for kv in top[0:5]:
        print(f"{kv[0]}  {kv[1]:>3}  {float(kv[1]) / float(total):.1%}")
