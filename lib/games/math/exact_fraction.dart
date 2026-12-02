/// A reduced rational value with a strictly positive denominator.
final class ExactFraction {
  factory ExactFraction(int numerator, [int denominator = 1]) =>
      ExactFraction._reduce(BigInt.from(numerator), BigInt.from(denominator));

  const ExactFraction._(this.numerator, this.denominator);

  factory ExactFraction._reduce(BigInt numerator, BigInt denominator) {
    if (denominator == BigInt.zero) {
      throw ArgumentError.value(denominator, 'denominator', 'Must be nonzero.');
    }
    final gcd = numerator.gcd(denominator);
    final sign = denominator.isNegative ? -gcd : gcd;
    return ExactFraction._(numerator ~/ sign, denominator ~/ sign);
  }

  final BigInt numerator;
  final BigInt denominator;

  ExactFraction operator +(ExactFraction other) => ExactFraction._reduce(
    numerator * other.denominator + denominator * other.numerator,
    denominator * other.denominator,
  );

  ExactFraction operator -(ExactFraction other) => ExactFraction._reduce(
    numerator * other.denominator - denominator * other.numerator,
    denominator * other.denominator,
  );

  ExactFraction operator *(ExactFraction other) => ExactFraction._reduce(
    numerator * other.numerator,
    denominator * other.denominator,
  );

  ExactFraction operator /(ExactFraction other) => ExactFraction._reduce(
    numerator * other.denominator,
    denominator * other.numerator,
  );

  @override
  bool operator ==(Object other) =>
      other is ExactFraction &&
      numerator == other.numerator &&
      denominator == other.denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() => denominator == BigInt.one
      ? numerator.toString()
      : '$numerator/$denominator';
}
