# Verity

**"Is this message real, and what do I do?"** A phone app for the scheme and scam messages that reach people on WhatsApp and SMS in India, in 23 languages. Param 2 Embedding is the only AI model inside it.

Built for the BharatGen Embeddathon 2026.

## What it does and who it is for

Millions of people get forwards like *"PM Kisan: pay ₹200 to get ₹12,000, click this link"*. They cannot tell a real scheme from a scam, the official sources are in another language, and when real money is stuck they do not know who to call.

You paste (or, if you turn it on, speak) a message. Verity answers with one of five outcomes, in your language, with the official link or helpline:

| Outcome | Meaning | Example |
|---|---|---|
| **Verified** | A real scheme, nothing suspicious | "How much does a farmer get under PM Kisan?" → the scheme card: who gets it, what you get, documents, what it **never** asks you to pay |
| **Distorted** | A real scheme with a wrong amount | "PM Kisan now pays ₹24,000 a year" → official amount is ₹6,000 |
| **Scam-like** | Fee, OTP, APK, unofficial link, money-doubling, matches a fact-checked fake | "Pay ₹200 registration for PM Kisan: pmkisan-apply.in" → reasons listed, cyber-crime helpline |
| **Can't verify** | Invented, vague, or harmless | "Is the PM Free Scooty Scheme real?" → says so, never guesses |
| **Grievance** | Real scheme, payment stuck, or money already lost | "My PM Kisan instalment has not come" → the right helpline |

**Scheme finder.** On the Schemes screen, describe a need in your own words ("I am a widow with two children", "mujhe dukaan ke liye loan chahiye") and Param 2 lists the schemes that fit, even when the scheme text is in another language.

For India: 123 central and state scheme records, 96 fact-checked fakes (from Newschecker, Factly, Fact Crescendo), 29 helplines, 412 recent scam news reports on a map. Everything shown was written by a person. Nothing is generated.

## How a check works

1. `claims.dart`: no model. Reads digits in any Indian script, amounts, links, phone numbers, and flags (fee ask, OTP or code ask, APK, prize, "pay or it is cut", job or loan fee bait). "Never share your OTP" is not flagged; "no fee" is not a fee ask.
2. `corpus.dart`: the message is embedded by **Param 2** (through our proxy). Mean-centred cosine search against the schemes, 172 scam exemplars, 63 genuine exemplars, fact-checked fakes and helplines. Scheme names are also matched directly, in English and in 10 Indian scripts.
3. `verdict.dart`: rules over the two. Fixed thresholds, all in one class. A claim that contradicts the matched scheme's amount is never "verified".
4. `l10n/`: every sentence is a template written by a person. The English line is always shown beside the native one.
5. No internet or proxy down: the app still answers from step 1 and the name match, and says "limited check". In that mode it only calls a plain question verified.

There is no LLM, no re-ranker, no second embedding model, and no text is generated.

## Every call the product makes to a model

| # | Where | What is sent | Model | When | Logged |
|---|---|---|---|---|---|
| 1 | `src/server/proxy.py`, `POST /embed` | One user message (max 2000 chars) with the fixed instruction *"Represent this message for finding the matching government scheme, fraud pattern or help channel."*, 2048 dims, first 512 kept | **Param 2 Embedding** | Once per check; identical messages are answered from a cache | `src/data/model_calls.jsonl`: time, purpose, count, tokens. **Never the message** |
| 2 | `src/tools/embed_corpus.py` | Our own reference texts (schemes, scam exemplars, genuine exemplars, fakes, helplines, news) with no instruction | **Param 2 Embedding** | At build time only, never from the app | same file, `purpose: corpus:*` |
| 3 | `src/tools/build_query_cache.py` | The evaluation messages in `evaluation/sets/` | **Param 2 Embedding** | At evaluation time only | same file, `purpose: query` |
| 4 | App, **voice input (optional)** | The microphone audio, handled by the phone's own speech recogniser (Android `SpeechRecognizer`) | **Not Param 2.** The phone's speech service, which may send audio to Google | **Off by default.** Only if the user turns on *Settings → Voice input* and taps the mic. Verity never records or stores audio and receives only the text | Not logged by us |

Row 4 is the one thing in the product that is not Param 2. It is off by default, labelled in the app, and can be removed completely: the `novoice` build has no microphone permission and no voice setting. **The submitted build should be `--flavor novoice` unless the organisers confirm that on-device speech recognition is allowed.**

The Param 2 key lives only on the proxy. The app never sees it. Totals so far in the log: 771 query calls, 21 corpus batches (892 texts), 3 probes.

## Run it

Needs: Python 3.10+, Flutter 3.41, and the Param 2 URL, key and model name from the event email.

```bash
cp .env.example src/server/.env          # fill in the three values; .env is git-ignored
cd src/server && VERITY_ENV_FILE=.env python3 proxy.py     # listens on :8787, key stays here

cd src/app
flutter pub get
flutter run -d chrome --dart-define=PROXY_URL=http://127.0.0.1:8787     # on Android add: --flavor voice
# Android phone on the same Wi-Fi:  --dart-define=PROXY_URL=http://<your computer's IP>:8787
# two flavors: voice (voice input available, off until switched on in Settings) and novoice (no microphone permission at all)
flutter build apk --release --flavor novoice --dart-define=PROXY_URL=http://<ip>:8787 --dart-define=VOICE=false
flutter build apk --release --flavor voice   --dart-define=PROXY_URL=http://<ip>:8787
```

Tests and evaluation (no network needed, vectors are cached in `src/app/assets/data/query_cache.json`):

```bash
cd src/app && flutter test                       # 19 tests, including the regression gate; also rewrites evaluation/results/
python3 evaluation/report.py                     # rebuilds evaluation/RESULTS.md
```

Rebuild data after editing the registry: `python3 src/tools/extend_corpus.py`, then `VERITY_ENV_FILE=… python3 src/tools/embed_corpus.py`, then `python3 src/tools/pack_vectors.py`. Embed new evaluation messages: `python3 src/tools/build_query_cache.py`.

A Docker image for the proxy is in `src/server/Dockerfile`.

## Results

Full report: [evaluation/RESULTS.md](evaluation/RESULTS.md). Every message and what the product returned: `evaluation/results/outputs/*.csv`.

**On messages it had not seen, Verity was right 509 of 588 times: 86.6%.** Those are first runs on four sets we wrote (133, 145, 171 and 139 messages, 23 languages plus Hinglish). On those first runs 5 of 260 fake or distorted claims were wrongly called "verified"; each was fixed and is now a regression test. After the fixes, every one of 588 + 91 messages gets a correct "not verified" for fakes.

| | Param 2 + rules (the product) | Rules only (offline) | Keyword search |
|---|---|---|---|
| First run, unseen (588 messages) | **86.6%** | n/a | n/a |
| After fixes, same sets (tuned, so optimistic) | 94 to 100% | 75 to 90% | about 40% |
| Fakes wrongly called verified | 0 of 303 | 0 of 303 | 140 of 303 |

**Scheme finder (describe a need, get schemes):** on 38 fresh queries in 13 languages a correct scheme was first for 82%, in the top 3 for 97% and in the top 5 for 100%; a keyword filter gets 8% first place (see the report).

We did not reach 98 to 99% and we do not claim it. The messages are ours, not real users', and the rarer languages were not checked by native speakers. See the report for the weak spots.

## Languages tested

All 22 scheduled languages plus English and Hinglish: Assamese, Bengali, Bodo, Dogri, Gujarati, Hindi, Kannada, Kashmiri, Konkani, Maithili, Malayalam, Manipuri, Marathi, Nepali, Odia, Punjabi, Sanskrit, Santali, Sindhi, Tamil, Telugu, Urdu. **What is translated.** The app screens and the result sentences exist in 19 languages: English, Hindi, Bengali, Tamil, Telugu, Marathi, Gujarati, Kannada, Malayalam, Punjabi, Urdu, Nepali, Odia, Assamese, Maithili, Konkani, Sanskrit, Sindhi and Dogri. Kashmiri, Bodo, Manipuri and Santali are mostly still English in the interface. A message in any of the 23 languages is checked, whatever language the screen is in. Result sentences for Odia, Assamese, Maithili, Konkani, Sanskrit, Sindhi and Dogri were written by us and have not been reviewed by native speakers.

Tested in depth (20 or more messages): English, Hindi, Hinglish, Tamil, Telugu, Bengali, Marathi, Gujarati, Kannada, Malayalam, Punjabi, Odia, Urdu. Tested lightly (a few messages each, ours, unreviewed): Assamese, Nepali, Maithili, Konkani, Sanskrit, Sindhi, Dogri, Bodo, Kashmiri, Manipuri, Santali. 
## Limits

- Grievance wording is open-ended, so that class is the weakest.
- A scheme described without its name can match a real scheme by similarity. A genuine bill or bank notice with a company link can be called scam-like.
- Scheme amounts come from public pages and are noisy for some schemes, so the wrong-amount check is cautious.
- The live demo needs the proxy (and so the event key). The key may stop working after the event; the app then falls back to the limited check.
- The APK in the demo is debug-signed and talks to a proxy on the developer's network.

## Repo layout

```
README.md        this file
.env.example     variable names only
.gitignore       lists .env
requirements.txt Python needs only the standard library
src/app          the Flutter app (screens, engine, 23-language strings, tests)
src/server       the embedding proxy (+ Dockerfile)
src/tools        data and embedding scripts
src/data         registry (JSON), vectors, model-call log
evaluation       test sets, results, report
extra            screenshots, planning notes, checklists
```

## Credits

- **Param 2 Embedding**, BharatGen (BharatGen Technology Foundation, IIT Bombay): the only AI model.
- **Scheme records**: myScheme, Government of India (myscheme.gov.in) and the official scheme portals linked from each record.
- **Fact-checks**: Newschecker, Factly and Fact Crescendo (title, excerpt and link only; the full articles stay on their sites).
- **News on the map**: headlines and links from Google News RSS, with each publisher named (headline and link only).
- **Helplines**: nationally published numbers and portals of the relevant departments.
- **Scam and genuine exemplars, the evaluation sets, all result sentences**: written by us.
- **Libraries**: Flutter and Dart, `provider`, `shared_preferences`, `url_launcher`, `http`, `google_fonts`, `speech_to_text` (all permissive open-source licences).
- **Fonts**: Noto Sans family and DM Sans, SIL Open Font License, via Google Fonts.
- Code was written with an AI coding assistant. None runs inside the product.
