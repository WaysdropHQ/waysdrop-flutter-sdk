// Money on the multi-stop routes travels as integer minor units in a decimal
// string (`{amountMinor: '250000', currency: 'NGN'}` is NGN 2,500.00), so no
// amount ever passes through a float. These helpers convert to and from
// BigInt without losing precision.

import 'multi_stop.dart';

final _wireMinor = RegExp(r'^-?(0|[1-9][0-9]*)$');

/// The server's input rule: 0, or up to 18 digits without a leading zero.
final _inputMinor = RegExp(r'^(0|[1-9][0-9]{0,17})$');
final _currency = RegExp(r'^[A-Z]{3}$');

/// The amount of a [MoneyWire] as a [BigInt] of minor units. Throws
/// [ArgumentError] when `amountMinor` is not an integer string (`'1.5'` and
/// `'01'` are refused). O(digits).
BigInt parseMinorUnits(MoneyWire m) {
  if (!_wireMinor.hasMatch(m.amountMinor)) {
    throw ArgumentError.value(
        m.amountMinor, 'amountMinor', 'must be an integer string');
  }
  return BigInt.parse(m.amountMinor);
}

/// A [MoneyInput] from integer minor units. Throws [ArgumentError] for a
/// negative or 10^18-and-over amount and for a currency that is not three
/// upper-case letters, before anything is sent. O(digits).
MoneyInput minorUnits(BigInt amount, String currency) {
  final text = amount.toString();
  if (!_inputMinor.hasMatch(text)) {
    throw ArgumentError.value(
        text, 'amount', 'must be 0 or a positive integer of at most 18 digits');
  }
  if (!_currency.hasMatch(currency)) {
    throw ArgumentError.value(
        currency, 'currency', 'must be an ISO 4217 code such as NGN');
  }
  return MoneyInput(amountMinor: text, currency: currency);
}
