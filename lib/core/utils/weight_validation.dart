BigInt? _gramsInThousandths(String value) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,3}))?$').firstMatch(value.trim());
  if (match == null) return null;

  final wholeGrams = BigInt.tryParse(match.group(1)!);
  final fractionalGrams = BigInt.tryParse(
    (match.group(2) ?? '').padRight(3, '0'),
  );
  if (wholeGrams == null || fractionalGrams == null) return null;

  return wholeGrams * BigInt.from(1000) + fractionalGrams;
}

bool netWeightExceedsGross(String grossWeightG, String netWeightG) {
  if (grossWeightG.trim().isEmpty) return false;

  final gross = _gramsInThousandths(grossWeightG);
  final net = _gramsInThousandths(netWeightG);
  return gross != null && net != null && net > gross;
}
