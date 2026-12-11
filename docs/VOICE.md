# Voice: dictation and a robot voice in Pi

Voice is optional and off by default. The wizard's voice screen has two boxes:
- **Dictation:** talk to the assistant in Pi.
- **Spoken replies:** it reads its answers aloud in a classic speech-synthesizer voice.

Tick either or both, then pick the voices to install and the default one. With neither ticked, Pi has no voice
extension and no voice keys.
- With only Spoken replies, whisper.cpp is not built, and alt+v says that dictation is not installed.
- With only Dictation, replies stay silent until `/voice on`.

Everything runs on the CPU, so the GPU stays free for the model server. The voice follows Pi's message stream, not
the model, so it works the same with every model in the `/model` picker (`tests/voice_models_live.sh` checks this).

| Part | Tool | Where |
|---|---|---|
| Speech recognition | whisper.cpp `whisper-cli`, a static CPU build, with an English q8_0 model (`tiny`, `base` or `small`) and the Silero VAD model, which skips silence and noise instead of turning them into words | `~/.local/opt/whisper.cpp-<tag>`, `~/.local/share/llm-models/whisper/` |
| Speech recognition (alternative) | Superwhisper's `superwhisper transcribe FILE`, when chosen in the wizard or with `VOICE_STT=superwhisper` | system |
| Voice | espeak-ng, plus sox effects for some presets | system packages (`manifests/voice-packages.tsv`) |
| Recording | sox `rec`, split at pauses; `pw-record` or `arecord` when sox is missing (these record until alt+v) | system |
| Engine | `bin/ency-voice` | `~/.local/bin` |
| Pi extension | `pi-agent/extensions/voice/` | `~/.pi/agent/extensions/voice/` |

## Using it in Pi
- **alt+v** starts dictation and plays a rising beep. Press it again to finish, or let it end by itself (see
  [What ends dictation](#what-ends-dictation)). The words are added to the prompt box, so you can check them
  before sending.
  - End with "send it" to send straight away.
  - End with "stop listening" to stop at once; the words before it stay in the prompt box.
  - Say "scratch that" to take the last dictation back out of the prompt box.
- **alt+s** (or `/voice stop`) stops the voice, cancels a recording and ends conversation mode. The rest of that
  run stays silent even if the model is still writing.
- The status bar shows the keys that apply: `● REC 3.2s  alt+v finish · alt+s cancel` while recording, and
  `🔊 robot  alt+s stop` while speaking.
- **Esc** stops the voice along with the model.
- **Typing a new prompt** while it talks stops the voice. The rest of the reply that was streaming stays silent,
  and the answer to the new prompt is spoken.
- Replies are spoken sentence by sentence while they stream:
  - Thinking and tool output are never spoken. That includes `<think>…</think>` text from a model whose chat
    template leaves it in the answer.
  - A tool that runs longer than 4 s gets a short phrase, such as "Checking the library."
  - Code blocks are described ("Code block, 12 lines of C.") and tables are counted ("Table with 5 rows.").
  - Markdown symbols are dropped, and links are read as their text.
  - Units, symbols and hex are read out: "10 kΩ" becomes "10 kilohms", "±5%" becomes "plus or minus 5 percent",
    and "0x3FF4" becomes "hex 3 F F 4".

`/voice` on its own shows what is on, each with the command that changes it. Tab completion lists every
subcommand with a line on what it does. Settings marked saved last across sessions.

| Command | Effect |
|---|---|
| `/voice on` / `/voice off` | speak replies, or stop speaking them (saved) |
| `/voice stop` | stop speaking now and cancel dictation, like alt+s |
| `/voice mute` / `/voice unmute` | silence for this session only; dictation still works |
| `/voice preset NAME` | change the voice; `/voice preset` alone lists them and marks the current one (saved) |
| `/voice speed WPM` | words per minute, 80 to 450; `/voice speed` alone shows it, `/voice speed default` returns to the preset's (saved) |
| `/voice brief` | toggle: speak only the first paragraph, then "Plus 3 more parts; see the screen." `on` or `off` sets it (saved) |
| `/voice autosend` | toggle: send dictation straight away instead of putting it in the prompt box (saved) |
| `/voice until pause` | what ends dictation: `pause` (default), `phrase` or `key`; see below (saved) |
| `/voice converse` | toggle hands-free mode: listen, send, speak the reply, listen again. Ends with "stop listening", alt+s, Esc, or 20 s with nothing said. The microphone is off while the voice speaks |
| `/voice test` | hear the current voice |
| `/voice check` | speak a sentence and recognize it, which checks the whole voice setup |
| `/say TEXT` | say anything in the current voice |

### What ends dictation
The recorder splits speech at every pause of 0.8 s (`VOICE_SEGMENT`) and transcribes each finished part while you
go on talking. When the recording ends, only the last short part is left to transcribe, so the text arrives
about a second later, however long you spoke. `/voice until` decides what ends the recording:

| `/voice until` | Ends when |
|---|---|
| `pause` (default) | you have said something and then pause for 2 s (`VOICE_PAUSE`), or a part ends with a stop phrase |
| `phrase` | a part ends with a stop phrase: "send it", "send that", "stop listening", "stop conversation", "goodbye", "scratch that". Pauses for thought do not end it |
| `key` | only alt+v |

alt+v, alt+s and Esc work with every setting. For every program that uses `ency-voice`, set it with `VOICE_STOP`
in `~/.config/encyclopidia/env`. A noisy room keeps the recording open; raise
`VOICE_LEVEL` (default 1%) so that the noise counts as quiet.

To speak replies only for one session, start Pi with `pi-local --voice`. `/voice on` and `/voice off` are saved in
`~/.config/encyclopidia/voice.json`. Until either is used, `VOICE_DEFAULT` in `~/.config/encyclopidia/env` decides:
the installer sets it to `on` when Spoken replies is ticked.

## Presets
The presets are defined in `manifests/voices.tsv`, with the columns `name espeak_voice speed pitch sox_fx
description`. Add a line to make a new voice. `espeak-ng --voices=variant` lists the espeak variants, and
`ency-voice presets --check` renders every preset to confirm it works.

The variants and effects were chosen by passing each candidate through whisper. A robot voice that whisper can
follow is one a listener can follow too. Some espeak variants, such as the plain `robosoft`, were garbled, and
stronger effects made words disappear.

| Preset | Sound |
|---|---|
| `robot` | classic speech synthesizer (default) |
| `klatt` | 1980s formant synthesizer, DECtalk style |
| `unirobot` | flat-pitched sci-fi robot |
| `droid` | high and wobbly (sox flanger) |
| `hal` | slow and calm, lowered and with reverb |
| `dalek` | harsh and ring-modulated (sox overdrive and a 30 Hz modulator at half depth) |
| `c64` | lo-fi 8-bit (sox resampled to 8 kHz) |

Presets with sox effects fall back to the plain espeak voice when sox is missing.

## From the shell
```bash
ency-voice say "Hello from the shell"          # or: echo text | ency-voice say --preset dalek
ency-voice listen                              # prints what you said
ency-voice transcribe recording.wav
ency-voice status
ency-voice log                                 # the last things it said
ency-voice selftest                            # espeak speaks a sentence, whisper must hear 80% of the words
```

`ency-voice` reads these settings from `~/.config/encyclopidia/env` (the installer writes the first three):

| Setting | Meaning |
|---|---|
| `VOICE_STT` | `auto` (whisper.cpp when installed, else Superwhisper), `whisper` or `superwhisper` |
| `VOICE_WHISPER_DIR` | folder that holds `whisper-cli` |
| `VOICE_MODEL` | the ggml model file |
| `VOICE_VAD` | the Silero VAD model (written by the installer; without it, whisper may hear words in silence) |
| `VOICE_PRESET` | default voice |
| `VOICE_SPEED` | words per minute; overrides the preset |
| `VOICE_EARCONS=0` | no beeps |
| `VOICE_STOP` | what ends dictation: `pause`, `phrase` or `key` (`/voice until` in Pi) |
| `VOICE_PAUSE` | seconds of quiet after speech that end a recording with the `pause` trigger (default 2) |
| `VOICE_SEGMENT` | the pause that closes a part, which is then transcribed (default 0.8) |
| `VOICE_AUDIO_CTX` | whisper's audio window: `auto` fits it to each part, several times faster on short parts; `0` = always 30 s |
| `VOICE_AUDIO_PAD` | margin of a fitted window in frames of 20 ms (default 128); on `base`, 768 is 1.4× slower and cuts word errors from 20% to 17.5% |
| `VOICE_DOMAINS` | subjects whose terms fill the prompt when the conversation gives no hint |
| `VOICE_CONTEXT` | the conversation file the prompt is built from (Pi writes it) |
| `VOICE_PROMPT` | a fixed prompt instead of the built one; `none` for no prompt |
| `VOICE_THREADS` | threads for speech recognition (default: half the cores) |
| `VOICE_LEVEL` | what counts as quiet (default `1%`); raise it if a noisy microphone never stops recording |

## Dictation accuracy: the vocabulary
Whisper spells a technical word correctly much more often when the word is in its prompt. The prompt only holds
about 224 tokens, so `ency-voice` builds a new one for each recording.
- **The vocabulary:** about 1,500 terms in `manifests/voice-vocab/`, one file per subject: astronomy, biology,
  chemistry, computing, earth, electronics, embedded, maths, medicine and physics. Each file starts with a
  `# name: description` line; the terms are comma-separated, most useful first.
- **The conversation:** before each recording, Pi writes the recent messages and the prompt box to
  `~/.local/state/ency-voice/context.txt`. Subjects whose terms appear there share the prompt, in proportion to how
  many of their terms appear. The terms that appear themselves come last, where whisper weighs them most.
- **Your subjects:** with no hint from the conversation, the subjects ticked in the wizard share the prompt
  (`VOICE_DOMAINS`, by default `electronics embedded computing`).

`ency-voice prompt` prints the prompt the next recording would use.

To add words, put them in one of the files, or in a new `manifests/voice-vocab/NAME.txt` added to `VOICE_DOMAINS`.
Then re-run the installer, which copies the folder to `~/.local/share/ency-voice/vocab`.

`tests/dictation_bench.sh` measures the effect on `tests/data/dictation.tsv`: 48 sentences, each dense with
scientific terms. For each model and prompt it reports the word error rate, the share of terms spelled exactly,
and the seconds per sentence. By default espeak-ng reads the sentences. With `--record`, you read them, which
measures dictation with your voice and microphone.

## Turning voice on or off later
1. Re-run the wizard, or edit `~/.config/encyclopidia/answers.env`:
   - To turn voice on, set `VOICE=yes`, `VOICE_DICTATION=yes|no`, `VOICE_SPEAK=yes|no`, `VOICE_PRESETS="robot hal"`
     (empty = all), `VOICE_PRESET=robot`, `VOICE_MODEL=base` and `VOICE_STT=auto`.
   - To turn it off, set `VOICE=no`.
2. Run `./install.sh --config ~/.config/encyclopidia/answers.env`.

The steps involved record `VOICE`, so they run again by themselves when you change it; nothing in the state file
needs deleting.
- **Voice on:** the `packages` step installs espeak-ng and sox when they are missing (with sudo), `files` installs
  the extension and `ency-voice`, and `voice` installs the presets and vocabulary and builds whisper.cpp if it is
  missing.
- **Voice off:** the extension and `ency-voice` are removed, and the `VOICE_*` lines leave `env`. The whisper
  build and models stay, ready for a later yes.

## When something goes wrong
- `/voice` shows the recognizer in use and says when espeak-ng is missing; `ency-voice status` also lists sox.
- `/voice check` in Pi, or `ency-voice selftest`, checks recognition and every preset without a microphone.
- `ency-voice log` shows what was said.
- A microphone that cannot be opened is reported as "recording failed …, check the microphone", not as silence.
- Missing audio output is reported once, as "playback failed".
- If a voice is stuck, `ency-voice stop` ends it. Pi's stop keys do the same.

## Limits
- Terminals report no key release, so push-to-talk is press-to-start and press-to-stop rather than hold-to-talk.
- Dictation and the models are English only.
- An always-listening wake word, or a voice-only device with no terminal, would need a separate program that
  drives Pi through `pi --mode rpc` and uses `ency-voice` for audio.
