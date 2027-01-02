# BEM papers as videos: the list and the recipe

The owner wants all 189 BEM papers 2026 to 2008 (10 subjects), voices Fola and Leda, one voice per video.
Order: maths 2024 to 2008, physics, science, history-geography, civics, islamic, then the languages.

## State

| Paper | State | Voice |
|---|---|---|
| maths 2026 | sent | Fola |
| maths 2025 | sent | Fola, `gemini-3.8-flash-lite-tts` |
| maths 2024 | sent | Leda, `gemini-3.1-flash-tts-preview` |
| maths 2023 | sent | Leda, `gemini-3.1-flash-tts-preview` |
| maths 2022 | sent | Leda, `gemini-3.1-flash-tts-preview` |
| maths 2021 | sent | Fola, `gemini-3.8-flash-tts` |
| science 2026 | sent | voice 8 (OmniVoice, invented, seed 14 "female, young adult, low pitch") |
| science 2025 | sent | voice 8 |
| science 2024; physics 2026, 2025, 2024; history-geography 2026, 2025, 2024; civics 2026, 2025, 2024; islamic 2026, 2025, 2024; arabic 2026, 2025, 2024; french 2026, 2025, 2024; english 2026, 2025, 2024 | sent | voice 8 |
| revision plan for the second term (`plan27t2`) | sent | Leda (it advertises the app, voice 8 may not) |
| science, physics, history-geography, civics, islamic, arabic, french, english 2023 | sent | voice 8 |
| science, physics, civics, islamic, history-geography, arabic, french, english 2022 | sent | voice 8 |
| science, physics, civics, islamic, history-geography, arabic, french, english 2021 | sent | voice 8 |
| science, physics, civics, islamic, history-geography, arabic, french, english, maths 2020 | sent | voice 8 |
| lessons: bemhow1m (integration problem in 4 steps), bemhow2m (which lesson does a question need) | sent, then again with the new main voice | Aoede |
| tamazight 2023, 2022, 2021 | no video: the files have no official correction | |
| tamazight 2020 | has an official correction, but voice 8 has no Tamazight: not started | |
| tamazight 2026, 2025, 2024 | no video: the files have no official correction to compare with | |

Voice 8 is approved. First all papers of 2026, 2025, 2024 (paper letters: m maths, s science, p physics, h history-geography,
c civics, i islamic, a arabic, f french, e english), then maths 2020 and the older years.
Quran verses and hadiths are never spoken by the computer voice: they are shown exactly as in the official paper (`img/`).

The owner heard Kokoro (open, no Arabic) and did not like it.

## Recipe for one paper (`ID` such as `bem2022m`)

1. `pages.sh PDF NAME`, read every page, solve it, compare with the official correction. Not equal or not readable: no video, tell the owner.
2. `papers_js/ID.js`: copy the form of `bem2023m.js` (everything inside one `{ }` block). Four recordings `a` to `d`, at most about 750 letters each.
   Arabic with maths in one line: `txt('… '+m(…))`, never `eq('عربي …')`.
3. `node texts.js ID`, `VOICE=Leda MODEL=gemini-3.1-flash-tts-preview bash fullsay.sh ID` (background), `bash fsheet.sh ID` and look at every board.
4. `pace.py`, `wh.py`, `align.py` for each part. Compare every number with the script: Leda once said 13 instead of 3. Listen to doubtful places again slower; cut or record again.
5. `fulljoin.py ID`, `finish.sh ID OUT.mp4` (3 minutes), look at pictures from the film, about -14 LUFS, send with post text and first comment.

If the lite model reads the style instruction aloud, record that part again with `PLAIN=1` (only the text is sent).
A pair such as (20 ; 10) in an Arabic caption turns round: always `m('(20 ; 10)')+' …'`.

Free limits: 10 recordings a day for each model, new at 08:00 UTC. A paper needs 4.

## KasbahTTS (`kasbah.py`), tested, the owner has not chosen it yet

`Voice213/KasbahTTS-V0` on Hugging Face, MIT, F5-TTS trained on Algerian Daridja, no limit. Clear words, ع and ح included.
It copies the voice of a short recording and needs the exact words of that recording. Use only the owner's own voice (with a yes)
for videos: the sample voices of the model page belong to unknown people. Never put the owner's recording in this public repository.
Numbers as words, Arabic letters only. About 12 seconds of computing for one second of speech on 4 cores; play at 0.88 speed.
Install: conda-forge `pytorch=2.*=cpu_generic*`, torchaudio; pip `habibi-tts f5-tts --no-deps`, then what is missing; vocos in `m/vocos`.

## OmniVoice (`omnivoice_say.py`), the engine of VoiceStudio, tested, waiting for the owner's choice

Algerian Arabic (`arq`), invented voices (`instruct`), nobody's voice is copied, no limit. The words of the test were clear.
About 2 seconds of computing for one second of speech, only with `dtype=torch.bfloat16` on a processor with AMX
(the GGUF version of VoiceStudio is about 20 times slower here). The same trick should make KasbahTTS faster: not tried.
The weights are CC-BY-NC (non-commercial): educational videos only.
Same seed and same `instruct` for a voice; for more than one part, use the first recording as `ref_audio` to keep the voice.
Install: `pip install --no-deps omnivoice` in the KasbahTTS environment; weights `drbaph/OmniVoice-bf16`, the rest `k2-fsa/OmniVoice`.

### A whole paper with voice 8

`omnivoice_paper.py` records every sentence alone in the voice of `ref8.wav` (3 to 10 s of the test with seed 14); `omnivoice_check.py`
compares what is heard with the text; bad sentences again with other words or another seed; `joinlines.py ID DIR counts` joins them and
writes the exact times (no `align.py`); then `finish.sh`. Numbers and Study DZ in Arabic letters ("ستادي ديزاد"). The checker writes
2026 as 2021 or 2020: it is said right. Only invented voices.

Many papers: `paper()` in `full.js` builds boards and sentences from one short list (see `papers_js/bem2026h.js`);
`node sents.js ID…` writes the sentences; `omnivoice_serve.py` records all papers of `queue.txt` with one loaded model
(`ID 3,7 21` = sentences 3 and 7 again with seed 21); `omnivoice_auto.py` listens to every finished paper, has doubtful sentences recorded again and keeps the clearer one. In French and English papers a sentence is
wholly Daridja (Arabic letters) or wholly French or English (Latin letters); the language is chosen from the letters.

Lone words are said badly ("Afin de.", "Saw.", "ثجاجا"): always put them in a short sentence ("On peut écrire: afin de."). Words of the
Quran stay on the board, the voice says only the meaning. `refix.sh ID n,n OUTNAME` waits for new takes of single sentences, keeps the
clearer one and clears the old film. Background programs stop after two hours: start them again, nothing is lost.

Boards before the recording: `sheets.sh ID…` guesses the times (`guess.js`) and puts all boards of a paper in `look/ID.boards.png`;
afterwards delete `papers_js/ID.times.js`, the real times come from the recording.
The official correction of history 2023 gives the Tafna treaty as 1937: a misprint, the video says 30 May 1837.
Helpers: `see.sh ID` (what was heard), `heard.sh ID n,n v w` (compare new takes), `redo.sh ID NAME takes…` (film again with them),
`again.sh` (record on after the time limit). Names of people, years and the words of a pronunciation question: listen twice, record again when unclear.

## Another voice (voice 8 says some words unclearly)

Compared on the same six sentences (one reading each, heard by the checker, 1 = every letter): Google Aoede 0.87, KasbahTTS with the
invented voice 8 0.86, Google Sulafat 0.85, KasbahTTS with the invented voice 3 0.85, Google Kore 0.82. The owner chooses by ear.
Google voices sometimes read the whole text twice: look at the length and cut. `kasbah_lines.py` reads the sentences from `nv.txt`;
the model fits in `/dev/shm` when the disk is full. Without AMX about 35 seconds of computing for one second of speech, two at a time.

**Decision of the owner: voices A (Google Aoede, main) and B (Google Sulafat). Not KasbahTTS, no more voice 8.**
Next: the exam videos again, maths first. The OmniVoice weights were deleted, they can be downloaded again.

Recipe with a Google voice for a paper written with `paper()`: `node sents.js ID`; `google.py split ID 2` (parts of about 700 letters);
`CLEAR=1 say.py g_ID_a Aoede gemini-3.8-flash-tts` (calm and clear: better than the lively style; sometimes the instruction is read aloud
or a sentence is invented at the start: cut it); `google.py cut ID`; `omnivoice_check.py`; unclear lines together in one recording
(`google_retake.py LIST.json NAME`); `CPS=12.5 joinlines.py ID ../ov/g_ID "$(cat ../ov/ID.n)"`; `finish.sh`; `film_hear.py FILM`.
Look at the cuts: each must be at a real pause, otherwise the end of a word falls into the next sentence.
Use one model for a whole video: the same voice sounds different on `gemini-3.1-flash-tts-preview`. No vowel marks needed.

### Exam videos again in voice A (Aoede): state

| Paper | State | Model |
|---|---|---|
| maths 2020, 2024 | sent | `gemini-3.8-flash-tts` |
| maths 2023, 2022 | sent | `gemini-3.8-flash-lite-tts` (same voice, its own 10 recordings a day) |

Next: maths 2026 (old form, in `full.js`), 2025, 2021; then the other subjects, newest first. 63 exam videos in all.

Faster than `google.py cut`: `gcut.py ID a b c …` hears every piece between two pauses and assigns the pieces to the sentences; it leaves
out the instruction that is read aloud. Parts of about 600 letters. Look at every line under 0.9, at sentences that are missing
(the lite model sometimes leaves one out) and at stray words at the end of a line. Unclear lines of a paper: one more recording as a small
paper of its own (`re….json`), so a maths paper needs 5 recordings: about 4 papers a day with both models.
Film name: `study-dz-bem-YEAR-SUBJECT-A.mp4`.
