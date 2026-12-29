import 'dart:math';
import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';

abstract final class AppFormats {
  /// [minorDigits] comes from the API contract. intl digits are for display and differ from ISO 4217 for currencies such as IQD.
  static String money(
    int minor, {
    required String currency,
    required int minorDigits,
    required Locale locale,
  }) => NumberFormat.currency(
    locale: locale.toString(),
    name: currency,
    decimalDigits: minorDigits,
  ).format(minor / pow(10, minorDigits));
}
