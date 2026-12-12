# Lesson audio

Every Qaida lesson item (all 34 lessons, including the worked examples
in the rule lessons 14–16 and whole-ayah reading lessons 30–33) has a
bundled audio clip in
`assets/audio/lessons/`, so all lessons have sound offline on every device.
Before this, only lesson 1 spoke, through the device Arabic TTS voice, and
only when the device had one.

- `manifest.json` maps each spoken form (fully vocalised Arabic) to its file.
  File names are the form's code points in hex; `lessonAudioAsset()` in
  `lib/data/curriculum.dart` computes the same name, and
  `test/lesson_audio_test.dart` fails if any lesson item lacks a clip.
- Clips were generated on 2026-12-12 with an Arabic neural text-to-speech
  voice at reduced speed, then silence-trimmed, loudness-normalised
  (-16 LUFS) and compressed to mono 22.05 kHz / 40 kbps MP3.
  796 clips, about 7 MB total. Whole-ayah clips use a hashed file
  name (`long-<fnv1a>.mp3`) because a code-point name would exceed
  filesystem limits.
- Spoken forms differ from the written tile only where pronunciation needs
  help: letter names are fully vocalised, tanween endings are spelled with
  the noon sound (بًا is spoken بَنْ), dagger alif is spoken as long aa, and
  shadda tiles carry a hamza (أَبَّ) so the doubled letter can be heard.
- Quran recitation in the reader is unchanged: it still streams from the
  Quran Foundation audio host. Lesson clips are teaching pronunciation, not
  recitation, and no Quran text was altered to make them.
- Regenerate with `tool/generate_lesson_audio.py` after changing lesson
  items; it only renders clips that are missing. New spoken forms must be
  added to the manifest first (the test names the missing ones).

Pronunciation spot-check still wanted from the owner: heavy letters
(ص ض ط ظ), throat letters (ح ع غ خ), qalqala closers in lesson 11, ghunnah
in the lesson 14–15 examples, and the lesson 13 word list.
