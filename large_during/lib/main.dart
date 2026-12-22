import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl4x/collation.dart' as i4x_col;
import 'package:intl4x/datetime_format.dart' as i4x_dt;
import 'package:intl4x/display_names.dart' as i4x_dn;
import 'package:intl4x/list_format.dart' as i4x_lf;
import 'package:intl4x/locale.dart' as i4x;
import 'package:intl4x/number_format.dart' as i4x_nf;
import 'package:intl4x/plural_rules.dart' as i4x_pr;
import 'package:table_calendar/table_calendar.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

const _supported = [
  Locale('en', 'US'),
  Locale('de', 'DE'),
  Locale('fr', 'FR'),
  Locale('es', 'ES'),
  Locale('ja', 'JP'),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await initializeDateFormatting();
  tz.initializeTimeZones();
  timeago.setLocaleMessages('de', timeago.DeMessages());
  timeago.setLocaleMessages('fr', timeago.FrMessages());
  timeago.setLocaleMessages('es', timeago.EsMessages());
  timeago.setLocaleMessages('ja', timeago.JaMessages());

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('en'),
        Locale('de'),
        Locale('fr'),
        Locale('es'),
        Locale('ja'),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const LargeApp(),
    ),
  );
}

class LargeApp extends StatelessWidget {
  const LargeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _notifications = FlutterLocalNotificationsPlugin();
  int _count = 3;
  DateTime _focused = DateTime.now();
  String _tzName = 'Etc/UTC';
  String _regionCode = 'DE';
  final List<String> _words = ['Äpfel', 'Apfel', 'Öl', 'Zebra', 'über'];
  final List<String> _people = ['Alice', 'Bob', 'Carol'];

  @override
  void initState() {
    super.initState();
    _initPlatform();
  }

  Future<void> _initPlatform() async {
    try {
      await _notifications.initialize(
        settings: const InitializationSettings(
          linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        ),
      );
      final info = await FlutterTimezone.getLocalTimezone();
      if (!mounted) return;
      setState(() {
        _tzName = info.identifier;
      });
    } catch (e) {
      debugPrint('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.locale;
    final tag = loc.toString();
    final lang = loc.languageCode;
    final i4xLoc = i4x.Locale.parse(loc.toLanguageTag());

    // Migrated to intl4x: DisplayNames, Collation, ListFormat, ordinal PluralRules, time, decimal
    final dn = i4x_dn.DisplayNames(locale: i4xLoc);
    final displayLocale = dn.ofLocale(i4xLoc);
    final countryLabel = dn.ofRegion(_regionCode);

    final collator = i4x_col.Collation(locale: i4xLoc);
    final sorted = [..._words]..sort(collator.compare);

    final ordinalSuffix = i4x_pr.PluralRules(
      locale: i4xLoc,
      type: i4x_pr.PluralType.ordinal,
    ).select(_count, one: 'st', two: 'nd', few: 'rd', other: 'th');
    final ordinal = '$_count$ordinalSuffix';

    final joined = i4x_lf.ListFormat(locale: i4xLoc)
        .format(_people.take((_count % _people.length) + 1).toList());

    final timeStr = i4x_dt.DateTimeFormat.time(locale: i4xLoc).format(_focused);
    final decStr = i4x_nf.NumberFormat(locale: i4xLoc).format(_count * 1234.56);

    // Still on intl during incremental migration
    final dateStr = DateFormat.yMMMd(tag).format(_focused);
    final compactStr = NumberFormat.compact(locale: tag).format(_count * 15000);
    final currencyStr =
        NumberFormat.currency(locale: tag, name: 'EUR').format(_count * 19.99);
    final pluralStr = Intl.plural(
      _count,
      zero: 'none',
      one: '$_count msg',
      other: '$_count msgs',
      locale: tag,
    );
    final agoStr = timeago.format(
      _focused.subtract(Duration(minutes: _count * 7)),
      locale: lang,
    );
    final location =
        tz.timeZoneDatabase.locations[_tzName] ?? tz.getLocation('Etc/UTC');
    final zoned = tz.TZDateTime.now(location);

    return Scaffold(
      appBar: AppBar(title: Text('title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('hello'.tr(args: [_people.first])),
          Text('items'.plural(_count, format: NumberFormat.decimalPattern(tag))),
          Text('Locale: $displayLocale | Country: $countryLabel'),
          Text('Sorted: ${sorted.join(" / ")}'),
          Text('Ordinal: $ordinal | List: $joined'),
          Text('Date: $dateStr | Time: $timeStr'),
          Text('Dec: $decStr | Compact: $compactStr | Curr: $currencyStr'),
          Text('Plural: $pluralStr | Ago: $agoStr'),
          Text('TZ: $_tzName -> ${zoned.toIso8601String()}'),
          Text('Supported: ${_supported.length}'),
          TableCalendar<void>(
            locale: tag,
            firstDay: DateTime.utc(2020),
            lastDay: DateTime.utc(2030),
            focusedDay: _focused,
            onPageChanged: (d) => setState(() => _focused = d),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() {
          _count++;
          _regionCode = _count.isEven ? 'FR' : 'DE';
          _words.add('item $_count');
        }),
        child: const Icon(Icons.add),
      ),
    );
  }
}
