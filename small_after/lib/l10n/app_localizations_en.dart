import 'package:intl4x/datetime_format.dart' as intl_datetime;
import 'package:intl4x/locale.dart' as intl_locale;
import 'package:intl4x/number_format.dart' as intl_number;
import 'package:intl4x/plural_rules.dart' as intl_plural;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  late final intl_locale.Locale _intlLocale = intl_locale.Locale.parse(
    localeName,
  );

  @override
  String get appTitle => 'Habit Journal';

  @override
  String streak(int count) {
    final intl_number.NumberFormat countNumberFormat = intl_number.NumberFormat(
      locale: this._intlLocale,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl_plural.PluralRules(locale: this._intlLocale).select(
      count,
      other: '$countString day streak',
      one: '1 day streak',
      zero: 'No streak yet',
      exact: <num, String>{0: 'No streak yet', 1: '1 day streak'},
    );
    return '$_temp0';
  }

  @override
  String lastUpdated(DateTime date) {
    final intl_datetime.DateTimeFormatter dateDateFormat =
        intl_datetime.DateTimeFormat.yearMonthDay(
          locale: this._intlLocale,
          length: intl_datetime.DateTimeLength.medium,
        );
    final String dateString = dateDateFormat.format(date);

    return 'Updated $dateString';
  }
}
