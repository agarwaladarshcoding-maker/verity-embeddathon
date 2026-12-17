<p align="center"><img src="extra/logo/verity_1024.png" width="120" alt="Verity logo"></p>

# Verity

**"Is this message real, and what do I do?"** A phone app that checks the scheme and scam messages reaching people on WhatsApp and SMS in India, in 23 languages, and tells them what to do next. **Param 2 Embedding is the only AI model inside it.**

Built for the BharatGen Embeddathon 2026. [Download the Android APK](../../releases) · hosted embedding proxy: `https://verity-proxy-flax.vercel.app/health`

<p align="center">
<img src="extra/screenshots/02_scam.png" width="230" alt="Scam-like result in Hindi">
<img src="extra/screenshots/03_map.png" width="230" alt="India map coloured by reported scams of the same type">
<img src="extra/screenshots/06_genuine.png" width="230" alt="Genuine scheme message">
</p>
<p align="center"><sub>Left to right: a scam-like forward (Hindi, with reasons and the 1930 helpline), the same kind of scam on the India map, a genuine scheme message.</sub></p>

## The numbers at a glance

| | |
|---|---|
| Accuracy on messages the engine had **never seen** | **509 / 588 = 86.6%** (first runs on four sets we wrote, 23 languages plus Hinglish) |
| Fake or distorted claims called "verified" in the final engine | **0 of 303** (5 of 260 on first runs; each fixed, each now a regression test) |
| Same messages, keyword search | about 40% right, 140 of 303 fakes called verified |
| Offline mode (no network, rules only) | 75 to 90% right, still 0 fakes verified |
| Scheme finder, 38 fresh queries in 13 languages | top-1 **82%**, top-3 **97%**, top-5 **100%** (keyword filter: 8% top-1) |
| Test messages written | **679** in 5 sets, plus **88** finder queries |
| Automated tests | **20**, including a gate that fails the build if any fake comes back "verified" |
| Data | 123 scheme records, 96 fact-checked fakes, 172 scam and 63 genuine exemplars, 29 helplines, 412 scam news reports placed on **36 states and union territories** |
| Languages | 23 checked; interface and result sentences in 19 (unreviewed by native speakers for 7 of them) |
| Param 2 calls so far (log) | 771 query calls, 21 corpus batches (892 texts), plus hosted-proxy calls |

**We did not reach 98 to 99% on unseen data and do not claim it.** The tuned numbers on sets we used for fixes are 94 to 100%, but that only shows the fixes work. Reaching 98% honestly needs real users' messages and native-speaker review; see [evaluation/RESULTS.md](evaluation/RESULTS.md).

## What it does and who it is for

Millions of people get forwards like *"PM Kisan: pay Rs 200 to get Rs 12,000, click this link"*. They cannot tell a real scheme from a scam, the official sources are in another language, and when real money is stuck they do not know who to call.

You paste a message, share it from WhatsApp ("Share, Verity"), or, if you switch it on, speak it. Verity answers with one of five outcomes, in your language, with the official link or helpline:

| Outcome | Meaning | Example |
|---|---|---|
| **Verified** | A real scheme, nothing suspicious | "How much does a farmer get under PM Kisan?" gives the scheme card: who gets it, what you get, documents, what it **never** asks you to pay |
| **Distorted** | A real scheme with a wrong amount | "PM Kisan now pays Rs 24,000 a year" gives the official amount, Rs 6,000 |
| **Scam-like** | Fee, OTP, APK, unofficial link, money-doubling, matches a fact-checked fake | "Pay Rs 200 registration for PM Kisan: pmkisan-apply.in" lists the reasons and the cyber-crime helpline |
| **Can't verify** | Invented, vague, or harmless | "Is the PM Free Scooty Scheme real?" says so and never guesses |
| **Grievance** | Real scheme, payment stuck, or money already lost | "My PM Kisan instalment has not come" gives the right helpline |

Features:

- **India map of similar scams.** A scam-like result shows "similar scams were reported in N states". The map colours every state by how many news reports of the *same kind* of scam it has (bank/KYC/OTP, digital arrest, investment, job, loan, lottery, bill, fake scheme, other). Filter by type, see the most common ones, tap a state for its headlines. Outlines: DataMeet community maps.
- **Scheme finder.** On the Schemes screen describe a need in your own words ("I am a widow with two children", "mujhe dukaan ke liye loan chahiye") and Param 2 lists the schemes that fit, even when the scheme text is in another language.
- **Chats with names.** Checks made in one sitting form one chat, named after the first characters of the first message, saved only on the phone.
- **Voice input (optional).** Off by default; a switch in Settings turns it on or off.
- **Accessibility.** Four text sizes (default is a little smaller than before), bold text, high contrast, reduced motion. Scrolling is flat: no stretch or bounce.
- **Share sheet.** "Share, Verity" from WhatsApp or SMS checks a message without copy and paste.

<p align="center">
<img src="extra/screenshots/05_drawer.png" width="230" alt="Saved chats named by their first characters">
<img src="extra/screenshots/07_settings.png" width="230" alt="Settings: voice switch and accessibility">
<img src="extra/screenshots/04_map_state.png" width="230" alt="Tap a state to see its reports">
</p>

Everything shown was written by a person. Nothing is generated.

## How a check works

1. `claims.dart`: no model. Reads digits in any Indian script, amounts, links, phone numbers, and flags (fee ask, OTP or code ask, APK, prize, "pay or it is cut", job or loan fee bait). "Never share your OTP" is not flagged; "no fee" is not a fee ask.
2. `corpus.dart`: the message is embedded by **Param 2** (through our proxy). Mean-centred cosine search against the schemes, 172 scam exemplars, 63 genuine exemplars, fact-checked fakes and helplines. Scheme names are also matched directly, in English and in 10 Indian scripts.
3. `verdict.dart`: rules over the two. Fixed thresholds, all in one class. A claim that contradicts the matched scheme's amount is never "verified".
4. `kinds.dart`: plain keywords (no model) tag the message and each news headline with a scam type, which is how the map knows what "similar" means.
5. `l10n/`: every sentence is a template written by a person. The English line is always shown beside the native one.
6. No internet or proxy down: the app still answers from step 1 and the name match, and says "limited check". In that mode it only calls a plain question verified.

There is no LLM, no re-ranker, no second embedding model, and no text is generated.

## Every call the product makes to a model

| # | Where | What is sent | Model | When | Logged |
|---|---|---|---|---|---|
| 1 | Embedding proxy: `src/server/vercel/api/embed.py` (hosted) or `src/server/proxy.py` (local), `POST /embed` | One user message (max 2000 chars) with the fixed instruction *"Represent this message for finding the matching government scheme, fraud pattern or help channel."*, 2048 dims, first 512 kept | **Param 2 Embedding** | Once per check; identical messages are answered from a cache | Metadata only (time, purpose, count, tokens), **never the message**: `src/data/model_calls.jsonl` for the local proxy, host logs for the hosted one |
| 2 | `src/tools/embed_corpus.py` | Our own reference texts (schemes, scam exemplars, genuine exemplars, fakes, helplines, news) with no instruction | **Param 2 Embedding** | At build time only, never from the app | same file, `purpose: corpus:*` |
| 3 | `src/tools/build_query_cache.py` | The evaluation messages in `evaluation/sets/` and `evaluation/finder/` | **Param 2 Embedding** | At evaluation time only | same file, `purpose: query` |
| 4 | App, **voice input (optional)** | The microphone audio, handled by the phone's own speech recogniser (Android `SpeechRecognizer`) | **Not Param 2.** The phone's speech service, which may send audio to Google | **Off by default.** Only if the user turns on *Settings, Voice input* and taps the mic. Verity never records or stores audio and receives only the text | Not logged by us |

**Voice was allowed by the organisers.** The organisers confirmed in the participants' WhatsApp group that on-device speech input may be used. It is still disclosed above as the one step that is not Param 2, it is off by default, and a build without it (`--flavor novoice`: no microphone permission, no voice setting) is one command away.

The Param 2 key lives only on the proxy's host (environment variables). The app never sees it and it is not in this repository.

## Try it

**On a phone (easiest):** download `Verity.apk` from [Releases](../../releases), allow "install unknown apps", open it. It talks to the hosted proxy, so it works on any network. No computer is needed.

**Run it yourself:** needs Python 3.10+, Flutter 3.41, and the Param 2 URL, key and model name from the event email.

```bash
# 1. the proxy (only if you do not want to use the hosted one)
cp .env.example src/server/.env          # fill in the three values; .env is git-ignored
cd src/server && VERITY_ENV_FILE=.env python3 proxy.py     # listens on :8787, key stays here

# 2. the app
cd src/app && flutter pub get
flutter build apk --release --flavor voice                                  # uses the hosted proxy
flutter build apk --release --flavor voice --dart-define=PROXY_URL=http://<your computer's IP>:8787   # your own proxy
flutter build apk --release --flavor novoice --dart-define=VOICE=false      # no microphone permission at all
```

**Host the proxy yourself in two minutes** (Vercel, free tier): `cd src/server/vercel && vercel link`, add `PARAM2_URL`, `PARAM2_API_KEY`, `PARAM2_MODEL` with `vercel env add NAME production`, then `vercel deploy --prod`. Put the URL it prints into the app with `--dart-define=PROXY_URL=...`. A Dockerfile for the stdlib proxy is in `src/server/Dockerfile`.

Tests and evaluation (no network needed, vectors are cached in `src/app/assets/data/query_cache.json`):

```bash
cd src/app && flutter test                       # 20 tests, including the regression gate; also rewrites evaluation/results/
python3 evaluation/report.py                     # rebuilds evaluation/RESULTS.md
```

Rebuild data after editing the registry: `python3 src/tools/extend_corpus.py`, then `VERITY_ENV_FILE=... python3 src/tools/embed_corpus.py`, then `python3 src/tools/pack_vectors.py`. Embed new evaluation messages: `python3 src/tools/build_query_cache.py`. State outlines: `python3 src/tools/build_states.py <states.geojson>`.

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
- The map counts news reports, placed by the state named in the headline. It shows where a kind of scam was *reported*, not how common it is, and it cannot know where the user's message came from.
- Scam types on the map come from plain keywords, so some headlines land in "other".
- The hosted proxy uses the event's key, which may stop working after the event; the app then falls back to the limited check. Anyone with the proxy URL can call it, so it is rate-limited and capped at 2000 characters per message.
- The APK is debug-signed (fine for installing directly, not for the Play Store).
- The result sentences and the new map and accessibility strings for 7 languages were written by us and have not been reviewed by native speakers. State names are shown in English except in Hindi.

## Where it goes next

- **Circle to check**: select text in a screenshot, read it on the phone with OCR, check it ([design](extra/docs/CIRCLE_TO_CHECK.md)). On-device OCR reads Latin and Devanagari first, about 10 of the 23 languages; others need a second engine.
- **A security layer for incoming messages**: opt-in warning when a risky SMS or WhatsApp message arrives, with a local pre-filter so ordinary chat never leaves the phone ([design](extra/docs/SECURITY_LAYER.md)), and an MCP tool so AI assistants can call Verity.
- **Native-speaker review** of the rarer languages, and real users' messages for evaluation.

## Repo layout

```
README.md        this file
.env.example     variable names only
.gitignore       lists .env
requirements.txt Python needs only the standard library
src/app          the Flutter app (screens, engine, 23-language strings, tests)
src/server       the embedding proxy (local, Dockerfile, and vercel/ for hosting)
src/tools        data and embedding scripts
src/data         registry (JSON), vectors, model-call log
evaluation       test sets, results, report
extra            logo, screenshots, design notes, checklists
```

## Credits

- **Param 2 Embedding**, BharatGen (BharatGen Technology Foundation, IIT Bombay): the only AI model.
- **Scheme records**: myScheme, Government of India (myscheme.gov.in) and the official scheme portals linked from each record.
- **Fact-checks**: Newschecker, Factly and Fact Crescendo (title, excerpt and link only; the full articles stay on their sites).
- **State outlines on the map**: DataMeet community maps, states.geojson (github.com/datameet/maps), CC BY 2.5 India, simplified by us.
- **Hosting**: Vercel (free tier) runs the embedding proxy.
- **Logo and app icon**: drawn by us.
- **News on the map**: headlines and links from Google News RSS, with each publisher named (headline and link only).
- **Helplines**: nationally published numbers and portals of the relevant departments.
- **Scam and genuine exemplars, the evaluation sets, all result sentences**: written by us.
- **Libraries**: Flutter and Dart, `provider`, `shared_preferences`, `url_launcher`, `http`, `google_fonts`, `speech_to_text` (all permissive open-source licences).
- **Fonts**: Noto Sans family and DM Sans, SIL Open Font License, via Google Fonts.
- Code was written with an AI coding assistant. None runs inside the product.
