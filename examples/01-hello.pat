"""Hello: a program is a module with a `main`."""

def greet(name: str) -> str:
    """A greeting.

    name: who is greeted.
    returns: the greeting.
    """
    return f"hello, {name}"

def main():
    """Print a few greetings."""
    for name in ["world", "pat"]:
        print(greet(name))
