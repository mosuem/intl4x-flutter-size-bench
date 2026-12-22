import 'package:intl4x/datetime_format.dart' as intl_datetime;
import 'package:intl4x/locale.dart' as intl_locale;
import 'package:intl4x/number_format.dart' as intl_number;
import 'package:intl4x/plural_rules.dart' as intl_plural;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  late final intl_locale.Locale _intlLocale = intl_locale.Locale.parse(
    localeName,
  );

  @override
  String get appTitle => 'Diario de hábitos';

  @override
  String streak(int count) {
    final intl_number.NumberFormat countNumberFormat = intl_number.NumberFormat(
      locale: this._intlLocale,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl_plural.PluralRules(locale: this._intlLocale).select(
      count,
      other: 'Racha de $countString días',
      one: 'Racha de 1 día',
      zero: 'Sin racha',
      exact: <num, String>{0: 'Sin racha', 1: 'Racha de 1 día'},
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

    return 'Actualizado el $dateString';
  }
}
