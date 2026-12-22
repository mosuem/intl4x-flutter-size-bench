# intl4x Flutter size benchmarks

Two example Flutter apps at three migration stages - `before`, `during`, and `after` - used to measure Android arm64 and Web release size impact when moving from `package:intl` to `package:intl4x`.

The `during` and `after` variants are the optimized configurations that include `record_use` tree-shaking and the three size PRs:

- [unicode-org/icu4x#8890](https://github.com/unicode-org/icu4x/pull/8890) - size-opt staticlib build flags and `--strip-all` linking
- [unicode-org/icu4x#8892](https://github.com/unicode-org/icu4x/pull/8892) - 116-locale Flutter baked data subset
- [dart-lang/i18n#1164](https://github.com/dart-lang/i18n/pull/1164) - Gregorian-only `DateTimeFormat` default

## Example apps

Each app reads runtime `State` values and renders the formatted strings into `Text` widgets so the compiler does not constant-fold or tree-shake the calls away.

- `small_before`, `small_during`, `small_after`: a habit journal using `flutter gen-l10n`, `timeago`, and `flutter_local_notifications` with `timezone` and `flutter_timezone`.
- `large_before`, `large_during`, `large_after`: a consumer app using `easy_localization`, `table_calendar`, `timeago`, and the same notification stack, plus `flutter_localized_locales`, `l10n_countries`, `diacritic`, and `humanizer` before migration. Those four packages are replaced by `intl4x` `DisplayNames`, `Collation`, `ListFormat`, and ordinal `PluralRules` in `during` and `after`.

In both `after` apps, `package:intl` is absent from `pubspec.lock`.

## Measured deltas vs before

All numbers use binary units, 1 KiB = 1,024 B and 1 MiB = 1,048,576 B. Android builds are `android-arm64` release APKs and Web builds are gzipped `main.dart.js` and `main.dart.wasm` at level 6.

| Variant | Δ Android APK | Δ Android gz | Δ Web gz, JS / Wasm |
| :--- | ---: | ---: | ---: |
| Small app, during | +126.0 KiB | +71.0 KiB | +1.2 / +0.4 KiB |
| Small app, after | +102.3 KiB | +16.8 KiB | -46.9 / -64.0 KiB |
| Large app, during | -2.07 MiB | -2.63 MiB | -390.1 / -482.0 KiB |
| Large app, after | -2.20 MiB | -2.74 MiB | -467.7 / -563.7 KiB |

Android APK is the on-disk install size with uncompressed native libraries and deflated assets, Android gz sums gzipped ZIP entries as a download proxy, and Web gz excludes lazy-loaded per-locale JSON files - around 5 KiB gz per locale for `flutter_localized_locales`. Without `flutter_localized_locales`, the large app ends at +806.5 KiB APK and +270.1 KiB gz.

Because `dart-lang/i18n#1164` branched before `formatRange` landed in `intl4x 1.1.0`, `during` and `after` also omit the eager `rangeFormatter` initialization added in `1.1.0`. On native, `NumberFormat.currency` and `NumberFormat.compact` still route through `DecimalFormatter` until `icu4x 2.5.0`.

## Reproducing the builds

This repository omits vendored third-party packages and the compiled 21 MiB `libicu4x.a` staticlib. The small unified diffs used for the `dependency_overrides` live under `patches/`:

- `patches/timeago-3.7.1.patch` - switches `my_messages.dart` from `package:intl` to `package:intl4x`
- `patches/table_calendar-3.3.0.patch` - switches 4 `DateFormat` calls to `package:intl4x`
- `patches/easy_localization-3.0.8.patch` - swaps `NumberFormat` and `findSystemLocale` to `package:intl4x`
- `patches/flutter-localizations-gregorian-default.patch` - drops `resolution: workspace` and the 5 `.withCalendar(Calendar.gregorian)` calls from [flutter/flutter#198125](https://github.com/flutter/flutter/pull/198125)
- `patches/intl4x-remove-locale-with-calendar.patch` - removes `Locale.withCalendar` on `intl4x 1.1.0` when paired with `lib/src/datetime_format/` from `dart-lang/i18n#1164`
- `patches/icu4x-local-staticlib-hook.patch` - lets `buildMode: local` with a `.a` path route through `ToLinkHook` so all four builds share one compiled `libicu4x.a` while still running `record_use` tree-shaking

### 1. Prepare `pkgs/`

Using the Flutter SDK at commit `d1e6e5d796a` from [flutter/flutter#198125](https://github.com/flutter/flutter/pull/198125) and its parent `a717f29fdc1`:

- Extract `packages/flutter_localizations` at `a717f29fdc1` into `pkgs/flutter_localizations` and remove the `resolution: workspace` line.
- Copy `packages/flutter_localizations` at `d1e6e5d796a` into `pkgs/flutter_localizations_post_greg` and apply `patches/flutter-localizations-gregorian-default.patch`.
- Copy `timeago 3.7.1`, `table_calendar 3.3.0`, and `easy_localization 3.0.8` from your pub cache into `pkgs/timeago`, `pkgs/table_calendar`, and `pkgs/easy_localization`, and apply their patches from `patches/`.
- Copy `intl4x 1.1.0` into `pkgs/intl4x_greg`, replace `lib/src/datetime_format/` with the one from `dart-lang/i18n#1164` commit `f2c1cfef`, and apply `patches/intl4x-remove-locale-with-calendar.patch`.
- Copy `ffi/dart` from `unicode-org/icu4x#8890` commit `cb556b0057` into `pkgs/icu4x_opt` and apply `patches/icu4x-local-staticlib-hook.patch`.

### 2. Build the 116-locale `libicu4x.a`

From an `icu4x` checkout with `unicode-org/icu4x#8890` commit `cb556b0057` and `ffi/dart/flutter_locales.txt` from `unicode-org/icu4x#8892` commit `86a6335c8f`, both based on `34b6fc3825`:

```bash
LOCALES=$(grep -vE '^[[:space:]]*(#|$)' flutter_locales.txt | sed 's/^/^/' | tr '\n' ' ')
cargo run --release -p icu4x-datagen --features unstable -- \
  --format baked \
  --markers all \
  --locales $LOCALES \
  --overwrite \
  --out /path/to/repo/ffi-flutter-baked-data

ICU4X_DATA_DIR=/path/to/repo/ffi-flutter-baked-data \
FEATURES=default_components,experimental,unstable,buffer_provider,compiled_data \
TARGET=aarch64-linux-android \
TYPE=static \
OUT=/path/to/repo/icu4x_out/libicu4x.a \
bash ffi/capi/build.sh
```

### 3. Build and measure

With the `flutter/flutter#198125` `flutter` binary on `PATH` and Android SDK 37 plus NDK `28.2.13676358` installed:

```bash
for app in small_before small_during small_after large_before large_during large_after; do
  (cd "$app" && FLUTTER_RECORD_USE=true flutter build apk --release --target-platform android-arm64)
  (cd "$app" && FLUTTER_RECORD_USE=true flutter build web --release --no-wasm-dry-run --output=build/web_js)
  (cd "$app" && FLUTTER_RECORD_USE=true flutter build web --wasm --release --output=build/web_wasm)
done

python3 measure.py
```

Note that `flutter_local_notifications 23.2.0` requires `compileSdk = 37` and `coreLibraryDesugaring`, which are already set in each app's `android/app/build.gradle.kts`.
