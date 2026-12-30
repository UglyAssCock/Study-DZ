# Study DZ

The Android app and the documents for Algerian students, from 1AP to the BAC.

## Where to change things

| To change | Edit |
| --- | --- |
| Coefficients of the calculator and the plan | `lib/data/coefficients.dart` |
| BAC, BEM, term exam and holiday dates | `assets/calendar.json` (phones read the new version from GitHub, no app update needed) |
| How often ads appear, ad-free time, ad unit ids | `lib/ads/ads_config.dart` |
| Facebook, TikTok and other links | `lib/core/app_info.dart` |
| Privacy text, "about" text | `lib/features/info_pages.dart` |
| Name, colour and symbol of a subject | `lib/data/curriculum.dart` |
| Colours of the app | `lib/ui/theme.dart` |
| A wrong title, topic, subject or level of a document | `tools/catalog/fixes.txt` and `titles.txt`, see [tools/catalog/README.md](tools/catalog/README.md) |

Each screen has its own file in `lib/features`.

## Adding documents

From a link to a library: [tools/library/README.md](tools/library/README.md). It downloads the documents, compares them
with everything that is there already, and gives them the right names.

PDFs put into `files` by hand or by the importer (**Actions → master-5-sites-harvester**, field `extra_url`) appear in the
app too. **Actions → describe-new-documents → Run workflow** then reads their topic, year, school and solution.

## Releasing a new version

1. Raise the version in `pubspec.yaml` and in `lib/core/app_info.dart` (a test checks that they are equal). The number
   after `+` must be higher than the one on Google Play.
2. Push to `main`, or **Actions → build-apk → Run workflow**. The code is checked and tested first.
3. Download the results of the run:
   - `StudyDZ-test-APK`: for your own phone. It shows Google's test ads, so tapping them is safe. Never upload it.
   - `StudyDZ-PlayStore-AAB`: signed, for Google Play.
4. Write the release notes in `tools/store/texts/news.txt` and paste them into the Play Console.

## Pictures, video and texts on Google Play

`tools/store` makes them from the app itself, so they can be made again after every change of the design:

```
flutter test tools/store/pictures_test.dart --dart-define=OUT=/some/folder --dart-define=PAPER=/folder/with/pages
tools/store/film.sh /some/folder
```

- The first line draws the 8 phone pictures, the 4 tablet pictures and the feature graphic. `PAPER` holds the pages of
  the paper in the reader: `pdftoppm -scale-to-x 900 -scale-to-y -1 -png files/bac/bac_2023_math_se_merged.pdf PAPER/p`.
- The second line films the app for 30 seconds: wide for YouTube and Google Play, tall for TikTok and Facebook. The music
  is computed by `music.py`, so nobody else has rights to it.
- `texts` holds the descriptions, the release notes and the YouTube text. Google's limits: short description 80
  characters, full description 4,000, release notes 500, YouTube title 100.

## Working on a computer

Flutter 3.24.5 and Java 17.

```
flutter pub get
flutter analyze
flutter test
flutter run
```

- `flutter run --dart-define=BRANCH=some-branch` reads the documents of that branch instead of `main`.
- `flutter run` always shows Google's test ads. `flutter build apk --dart-define=TEST_ADS=true` does the same for an APK:
  never tap real ads yourself.
- `flutter test test/screens_test.dart --dart-define=SHOTS=/some/folder` saves a picture of every screen.

`test/data/eddirasa.txt` holds marks and the averages that the calculators of eddirasa.com gave for them: when a
coefficient really changes, these lines have to change too.
