# Adding documents from a library

From a link (a website, a list, a PDF, a zip, a public Google Drive folder) to the phones of all students:

| Step | Command | Result |
| --- | --- | --- |
| Download | `python3 tools/library/collect.py FOLDER LINK...` | `0001.pdf`…, `found.tsv`, `log.txt` |
| Check | `python3 tools/library/check.py FOLDER` | `plan.tsv`, `sheet_1.png`… |
| Decide | look at every sheet, correct `plan.tsv` | |
| Add | `python3 tools/library/add.py FOLDER` | the PDFs with their names, `files/index.txt` |
| Describe | the commands `add.py` prints | `files/catalog.txt`, `prints.txt` |

FOLDER stands outside the repository. Install once: `sudo apt-get install tesseract-ocr tesseract-ocr-ara tesseract-ocr-fra`
and `pip install -r tools/library/requirements.txt`.

## A copy of `main` without the 31 GB of PDFs

```
git fetch --depth=1 origin main
git worktree add --no-checkout --detach ../add FETCH_HEAD
cd ../add
git sparse-checkout set --no-cone '/tools/' '/files/index.txt' '/files/catalog.txt'
git checkout
```

Run check, add and describe there, then `git push origin HEAD:main`, and remove it with `git worktree remove --force ../add`.
If the push is refused because `main` has moved: `git fetch --depth=1 origin main && git reset --hard FETCH_HEAD`
in this copy, then `add.py` and its commands once more.

- `[skip ci]` stays in the message of every commit with PDFs. Otherwise the importer and the build start.
- The app reads `files/index.txt` and `files/catalog.txt` from `main`. The new documents are in it a few minutes later.
- Nothing is renamed or deleted: the favourites and downloads in the phones point to the file names.

## Collecting

It asks for one page a second, leaves out what a site closes to programs, and goes on where it stopped when it is run
again. Start from the page that is nearest to the documents: the list of a subject is better than the front page. Of a
large site take one subject after the other (`--most 200`).

`log.txt` names a site that the network settings do not allow. Only the owner of the settings can open it.

## Deciding

`check.py` refuses by itself what the library has already, also when another website saved it with its own watermark. It
says `add` only when website and paper agree. For every `look` the column `why` names the doubt. Right means:

- **level, subject, stream, term, kind** as on the paper. When website and paper disagree, the paper is right.
- **Refuse**: unreadable or incomplete scans, advertisements, documents for teachers (lesson notes, yearly plans),
  universities and other countries, books and other works that are sold or whose author does not allow sharing.
  Schoolbooks of the ministry are added when the library does not have that edition.
- **looks like X**: add it only when it is more complete than X, for example with the solution.
- **title**: lessons, summaries and books need one, the way a student would say it. No name of the website.
- `0012+0013` joins a paper and its solution, the paper first.

## Official papers

They have fixed names: `bac_2027_math_se_merged`, `bem_2027_math_merged`, `5eme_2021_math_merged`. The PDF has the paper
first, then the solution. In `plan.tsv` write for example number `0001+0002`, name `bac_2027_hisgeo_se+mt+tm_merged`.
Which streams share one paper in the BAC:

| Subject | One paper for |
| --- | --- |
| Arabic, French, English | se mt tm ge, then lp, then le |
| History and geography | se mt tm, then ge, then lp, then le |
| Philosophy | se mt, then tm ge, then lp, then le |
| Physics | mt tm, then se |
| Mathematics | lp le, all others their own |
| Islamic studies, Tamazight | all six |

## Files

- `prints.txt`: a fingerprint of the first two pages of every document. `python3 tools/library/prints.py` adds the new ones.
- `identify.py`: the words that make a level, a subject, a stream, a term.
- `test_library.py`: `python3 -m unittest discover -s tools/library`
