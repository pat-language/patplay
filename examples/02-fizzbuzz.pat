"""FizzBuzz, with a `match` on a tuple."""

def fizz(n: int) -> str:
    """FizzBuzz's word for n.

    n: the number.
    returns: Fizz, Buzz, FizzBuzz or n.
    """
    match (n % 3, n % 5):
        case (0, 0):
            return "FizzBuzz"
        case (0, _):
            return "Fizz"
        case (_, 0):
            return "Buzz"
        case _:
            return str(n)

def main():
    """The first 20."""
    print(" ".join([fizz(n) for n in range(1, 21)]))
