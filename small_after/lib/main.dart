import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl4x/datetime_format.dart' as i4x_dt;
import 'package:intl4x/locale.dart' as i4x;
import 'package:intl4x/number_format.dart' as i4x_nf;
import 'package:timeago/timeago.dart' as timeago;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  timeago.setLocaleMessages('de', timeago.DeMessages());
  timeago.setLocaleMessages('es', timeago.EsMessages());
  runApp(const SmallApp());
}

class SmallApp extends StatelessWidget {
  const SmallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: HomePage(),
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
  int _streak = 5;
  DateTime _now = DateTime.now();
  String _tzName = 'Etc/UTC';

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
      setState(() => _tzName = info.identifier);
    } catch (e) {
      debugPrint('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final loc = Localizations.localeOf(context);
    final i4xLoc = i4x.Locale.parse(loc.toLanguageTag());
    final timeStr = i4x_dt.DateTimeFormat.time(locale: i4xLoc).format(_now);
    final totalStr = i4x_nf.NumberFormat(locale: i4xLoc).format(_streak * 42);
    final agoStr = timeago.format(
      _now.subtract(Duration(hours: _streak)),
      locale: loc.languageCode,
    );
    final location =
        tz.timeZoneDatabase.locations[_tzName] ?? tz.getLocation('Etc/UTC');
    final zoned = tz.TZDateTime.now(location);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Column(
        children: [
          Text(l10n.streak(_streak)),
          Text(l10n.lastUpdated(_now)),
          Text('Time: $timeStr | Total: $totalStr'),
          Text('Ago: $agoStr | TZ: ${zoned.toIso8601String()}'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() {
          _streak++;
          _now = DateTime.now();
        }),
        child: const Icon(Icons.add),
      ),
    );
  }
}
