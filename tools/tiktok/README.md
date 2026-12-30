# TikTok lessons

Vertical videos in Daridja: voice, board, subtitles and the fennec.

- `lessons.js` + `gen.html`: the short lessons 56 to 74 (`page.html`: 55 and 59). `full.js` + `full.html`: BEM 2026 maths, the whole paper.
- Work in a copy outside the repository, with the empty folders `voice`, `look` and `part`.
- Voice: `say.py NAME VOICE MODEL` reads `NAME.txt` (free plan: 3 a minute, 10 a day). `pace.py` shortens pauses, `wh.py` writes the
  time of every word (needs faster-whisper), `align.py` turns that into the start of every sentence. The voice sometimes reads the
  instructions or the whole text twice: compare the words with the text and cut.
- `gemini-3.8-flash-lite-tts` has the same voices and its own daily limit (`MODEL=...` before `fullsay.sh`).
- Whole paper: `fullsay.sh` (texts `full_a.txt` to `full_g.txt` come from `spoken` in `full.js`), then `pace.py`, `wh.py`, `align.py`, `fulljoin.py`.
- `sound.py` mixes voice and music, `film.js` takes the pictures (`PAGE=full.html`), ffmpeg joins them (see `make.sh`).
