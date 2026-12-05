"""Classes and traits: no inheritance; an operator is a trait's method."""

class Vec2:
    """A 2-D vector.

    x: its x.
    y: its y.
    """
    x: float
    y: float

    @trait(Add)
    operator +(self, other: Vec2) -> Vec2:
        """The sum.

        other: the other vector.
        returns: the sum.
        """
        return Vec2(self.x + other.x, self.y + other.y)

    @trait(Display)
    def fmt(self) -> str:
        """The vector as text.

        returns: (x, y).
        """
        return f"({self.x:.2f}, {self.y:.2f})"

    def norm(self) -> float:
        """Its length.

        returns: the Euclidean norm.
        """
        return (self.x * self.x + self.y * self.y) ** 0.5

def main():
    """Add two vectors."""
    var v = Vec2(1.0, 2.0) + Vec2(0.5, -0.25)
    print(v, f"{v.norm():.3f}")
