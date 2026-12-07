/// Conversions for display. Storage is always metric.
library;

const _kgPerLb = 0.45359237;
const _cmPerIn = 2.54;

double lbToKg(double lb) => lb * _kgPerLb;
double kgToLb(double kg) => kg / _kgPerLb;

double feetInchesToCm(int feet, double inches) =>
    (feet * 12 + inches) * _cmPerIn;

/// (feet, inches) rounded to the nearest inch.
(int, int) cmToFeetInches(double cm) {
  final total = (cm / _cmPerIn).round();
  return (total ~/ 12, total % 12);
}
