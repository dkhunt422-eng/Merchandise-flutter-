bool isPositiveMoneyAmount(String value) {
  final amount = value.trim();
  if (!RegExp(r'^[0-9]+(?:\.[0-9]{1,2})?$').hasMatch(amount)) {
    return false;
  }

  return amount.replaceAll('.', '').contains(RegExp(r'[1-9]'));
}
