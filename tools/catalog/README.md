# The catalogue of documents

`files/catalog.txt` tells the app what is inside each PDF: pages, size, school year, school, topics, whether a
solution is included, mock exams, streams. The app joins it with `files/index.txt`. Without a line in the catalogue a
PDF still appears in the app, but only with the information of its file name.

## After adding PDFs

On GitHub: **Actions → describe-new-documents → Run workflow**. Or on a computer:

```
sudo apt-get install tesseract-ocr tesseract-ocr-ara tesseract-ocr-fra
pip install -r tools/catalog/requirements.txt
python3 tools/catalog/update.py
```

Only new PDFs are read, about 3 seconds each.

## Correcting something

- `fixes.txt`: a PDF filed under the wrong subject, level, term or kind, a damaged PDF to hide.
- `titles.txt`: the title of a lesson, a summary or a book.
- `topics_*.txt`: the words that make a topic, for each subject and level.

Then run `python3 tools/catalog/update.py NAME` with the file names (without folder and `.pdf`) to read again.
PDFs never have to be renamed.

## A line of the catalogue

Columns are separated by tabs: name, pages, size in KB, first year of the school year, flags, school, topic, and only
when the file name is wrong, the real name. Flags: `s` solution, `m` mock exam, `x` hidden, then the streams named in the
paper: `S` sciences, `M` maths, `T` technical maths, `G` management, `P` philosophy, `L` languages, and in the first
year `A` sciences, `B` humanities. The copy of another PDF is `name`, `=name of the first one`.

Tests: `python3 -m unittest discover -s tools/catalog`
