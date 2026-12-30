# Study DZ

An Android app (Flutter) for Algerian pupils and students, in Arabic, French and English. Its documents are the PDFs of
this repository: the app reads `files/index.txt` (the list) and `files/catalog.txt` (topic, year, school, solution) from
the branch `main`. A document pushed to `main` is in the app of every user a few minutes later, without a new version.

## Links to libraries

The owner sends links to pages with exams, tests, lessons, summaries and books. That is a standing request: check the
documents and add the good ones for all users on `main`, without asking again. Follow `tools/library/README.md`. Say
afterwards how many were added for which level and subject, and what was refused and why.

This is for documents only. Changes to the app or to the workflows go to a branch, and to `main` when the owner agrees.

## Documents

- Never rename, move or delete a PDF: favourites and downloads in the phones point to its name. A wrong level, subject,
  stream, term or kind is corrected in `tools/catalog/fixes.txt`, a title in `tools/catalog/titles.txt`.
- `[skip ci]` in the message of every commit with PDFs, otherwise the importer and the build start.
- The PDFs take 31 GB: work with a sparse copy, and never search through `files/` or the whole history.

## App

- `README.md` says how the code is organised and how to build it. Tests: `flutter analyze` and `flutter test`.
- The biggest text of an official paper is subject, stream and year. "BAC 2026" alone says nothing to a student.
- Ads: all numbers are in `lib/ads/ads_config.dart`. When and how often they appear is the owner's decision.
- `tools/store` draws the pictures, the video and holds the texts for Google Play (see `README.md`). The paragraphs about
  the ministry at the end of `texts/full.txt` stay word for word.
- Subjects that a student may leave out (art, sport, Tamazight) stay visible in the calculator with a switch.
