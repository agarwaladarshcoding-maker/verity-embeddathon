<p align="center"><img src="extra/logo/verity_1024.png" width="110" alt="Verity logo: a shield with a check mark"></p>

# Verity

**Forwarded a message about a government scheme, a bank, a prize? Paste it. Verity tells you if it is real, a scam, or "we cannot tell", in your language, and who to call.**

An Android app for the scheme and scam messages that reach people on WhatsApp and SMS in India. 23 languages. **Param 2 Embedding is the only AI model inside it.** Built for the BharatGen Embeddathon 2026.

[Install the app](#install-it-on-your-phone) · [See how it works](#screens) · [The numbers, explained](#the-numbers-explained) · [How we are different](#how-we-are-different) · [Architecture](extra/docs/ARCHITECTURE.md) · [Contribute](CONTRIBUTING.md)

<p align="center">
<img src="extra/screenshots/02_scam.png" width="215" alt="A scam-like message in Hindi with reasons and the 1930 helpline">
<img src="extra/screenshots/03_map.png" width="215" alt="India map coloured by reports of the same type of scam">
<img src="extra/screenshots/06_genuine.png" width="215" alt="A genuine scheme message">
<img src="extra/screenshots/08_finder.png" width="215" alt="Scheme finder: describe a need, get schemes">
</p>

## At a glance

| | |
|---|---|
| **What** | Checks a pasted or shared message and returns one of five outcomes: *verified*, *distorted*, *scam-like*, *can't verify*, *grievance* |
| **For whom** | People in India who get scheme and money messages in regional languages and cannot easily tell real from fake: farmers, workers, women, older people, first-time smartphone users |
| **AI inside** | Param 2 Embedding only (no LLM, no re-ranker, no other embedding model, no generated text) |
| **Languages** | 23 checked; screens and result sentences in 19 |
| **Accuracy on messages it had never seen** | **91.0%** (162 of 178) on the newest unseen set, run once; about 86% on the five unseen sets before the complaint detector was added. **0 of 592** fakes wrongly called "verified" in the final engine |
| **Beats plain keyword search by** | about 91% vs about 39% right; keyword search calls 284 of 592 fakes "verified" |
| **Works offline?** | Yes, in a reduced mode (83.0% right, still 0 fakes verified) |
| **Schemes covered** | 123 schemes (107 central, 16 state), a starting set and not every scheme in India. Anything outside it is answered "can't verify", never guessed ([why](#limitations)) |
| **Install** | `Verity.apk` from [Releases](../../releases); no computer, no account, no sign-up |
| **Tests** | 47 automated, including a gate that fails the build if any fake comes back "verified" |
| **Licence** | MIT for code; data keeps its sources' terms ([details](#licensing)) |

## The problem

Every week millions of people get forwards like *"PM Kisan: pay Rs 200 to get Rs 12,000, click this link"*, *"your KYC expires today, share the OTP"*, *"double your money in 3 months"*. Real government schemes exist too, with real amounts, but the official pages are in another language and a search engine gives a hundred results.

Three things go wrong for the person holding the phone:

1. **They cannot tell real from fake.** The scam copies the name of a real scheme, so a keyword match proves nothing.
2. **They cannot read the official source.** It is in English, or a different Indian language, or a long PDF.
3. **When money is already lost or stuck they do not know who to call.** The 1930 cyber-crime helpline and the scheme's own helpline are rarely in the message.

## Our idea

Verity is not a chatbot. It is a **checker with a spine**: a small set of readable rules wrapped around **meaning-based search** (Param 2 embeddings).

- The rules read what a message *asks for*: money first, an OTP, an unofficial link, an APK, urgency, an amount that contradicts the real scheme.
- Param 2 reads what a message *means*, across 23 languages, so "पीएम किसान के 12000 मिलेंगे" and "PM Kisan will give 12000" land in the same place, and a message with no scheme name still finds the scam pattern it copies.
- Neither alone is enough. The rules never know which scheme is real; the embeddings never know that "pay a fee first" is a red flag. **Together** they decide, and when they do not agree the answer is *can't verify*, never a guess.
- Nothing the user reads is generated. Every sentence was written by a person and is shown in the user's language with the English line beside it. That is why it can be trusted with money advice.

You get one of five outcomes:

| Outcome | Meaning | Example |
|---|---|---|
| **Verified** | A real scheme, nothing suspicious | "How much does a farmer get under PM Kisan?" gives the scheme card: who gets it, what you get, documents, what it **never** asks you to pay |
| **Distorted** | A real scheme with a wrong amount | "PM Kisan now pays Rs 24,000 a year" gives the official amount, Rs 6,000 |
| **Scam-like** | Fee, OTP, APK, unofficial link, money-doubling, or matches a fact-checked fake | "Pay Rs 200 registration for PM Kisan: pmkisan-apply.in" lists the reasons and the cyber-crime helpline |
| **Can't verify** | Invented, vague, or harmless | "Is the PM Free Scooty Scheme real?" says so and never guesses |
| **Grievance** | Real scheme, payment stuck, or money already lost | "My PM Kisan instalment has not come" gives the right helpline |

## How we are different

We read the public descriptions of many entries in this space (and we did not run their code, so this is about patterns, not about any one project). Three patterns are common, and we built Verity to avoid each:

| Common pattern | The problem for a real user | What Verity does instead |
|---|---|---|
| **A thin wrapper around a hosted model API.** The "product" is one network call and a prompt | No offline mode, no controls, nothing you can test, and an answer that can change between two asks | A rules engine around Param 2 that returns the same answer every time, **works offline**, and is covered by 47 automated tests |
| **A cluster of AI prompts.** Several prompts chained, free text out | Free text can invent a scheme, an amount or a phone number. A made-up helpline number is worse than none | **No generated text.** Every sentence, amount and helpline comes from a reviewed record |
| **A demo interface.** One screen, English only, or a web page, with no thought for who holds the phone | The people who need it most cannot use it | A designed Android app: Hindi first, 19 interface languages, large text, high contrast, share from WhatsApp, saved chats, a map |
| **No measurement.** "It works on my examples" | Nobody knows how often it is wrong or how it is wrong | 1,407 test messages, a confusion matrix, first-run vs tuned numbers shown separately, a keyword baseline, and a build gate for the one error that costs money |

What makes it a **product we intend to keep developing**, not a weekend demo:

- **A real user path:** install an APK, tap Share on a WhatsApp forward, read a result.
- **Honest numbers and honest limits** (see below), because a safety tool that overclaims is itself a hazard.
- **A hosted backend** that keeps the key off the phone and out of the repo, so anyone can install and use it today.
- **A roadmap with designs written down** ([circle to check](extra/docs/CIRCLE_TO_CHECK.md), [a message security layer](extra/docs/SECURITY_LAYER.md)), a contribution guide and a licence.

## Screens

<p align="center">
<img src="extra/screenshots/01_home.png" width="190" alt="Home">
<img src="extra/screenshots/02_scam.png" width="190" alt="Scam-like result">
<img src="extra/screenshots/06_genuine.png" width="190" alt="Genuine result">
<img src="extra/screenshots/03_map.png" width="190" alt="Map">
<img src="extra/screenshots/04_map_state.png" width="190" alt="Map, a state selected">
</p>
<p align="center">
<img src="extra/screenshots/05_drawer.png" width="190" alt="Saved chats">
<img src="extra/screenshots/07_settings.png" width="190" alt="Settings">
<img src="extra/screenshots/08_finder.png" width="190" alt="Scheme finder">
<img src="extra/screenshots/09_edge_short.png" width="190" alt="Too-short input">
<img src="extra/screenshots/11_edge_offline.png" width="190" alt="Offline mode">
</p>

| Screen | What it does |
|---|---|
| **Home / check** | Paste, or share from WhatsApp or SMS. The result has the outcome, the reasons with an icon each, the official scheme or helpline, a call button, and a link to the map |
| **Result** | Every sentence in your language with the English line beside it. A long forward is folded to six lines so the verdict stays in view |
| **Map ("similar cases")** | India coloured state by state by how many news reports of the *same type* of scam each state has. Filter by type, see the most common, tap a state for its headlines and links |
| **Schemes and finder** | Browse 123 schemes by category. Typing a name finds it even with spelling mistakes, and if nothing matches the app says so. Or describe a need ("I am a widow with two children") and Param 2 finds the schemes that fit, even across languages |
| **Chats (drawer)** | Checks made in one sitting form one chat, named after the first characters of its first message, saved only on the phone |
| **Settings** | Text size, bold, high contrast, reduced motion; "How a check works"; clear saved checks |
| **Edge states** | Too short, very long, offline: each has a plain, translated message (see [edge cases](#what-people-see-when-something-is-odd)) |

## How a check works

```mermaid
flowchart LR
  U[Message] --> R[1. Rules, no model: amounts, links, OTP/fee/APK asks, urgency]
  U --> E[2. Param 2 Embedding via proxy]
  E --> S[3. Search on the phone: schemes, scam and genuine exemplars, fakes, helplines]
  R --> D[4. Verdict rules]
  S --> D
  D --> O[5. Sentences written by people, in your language]
  D --> M[6. Scam type and the map]
```

1. **Rules** (`claims.dart`, no model): digits in any Indian script, amounts with lakh/crore/hazar, links and their domains, phone numbers, and flags: fee ask, OTP or PIN ask, APK, prize, urgency, "pay or it is cut", job or loan fee bait. "Never share your OTP" is not flagged; "no fee" is not a fee ask.
2. **Embedding** (`checker.dart`): the message goes to the proxy, which adds a fixed retrieval instruction and calls Param 2 (2048 dimensions, first 512 kept).
3. **Search** (`corpus.dart`): mean-centred cosine similarity against 123 schemes, 172 scam exemplars, 63 genuine exemplars, 96 fact-checked fakes and 29 helplines, all stored in the app. Scheme names are also matched directly, in English and ten scripts.
4. **Verdict** (`verdict.dart`): rules over the two. Fixed thresholds in one class. A claim that contradicts the matched scheme's amount is never "verified".
5. **Sentences** (`l10n/`): templates written by people, in the chosen language with the English line beside it.
6. **Map** (`kinds.dart`): plain keywords tag the message and each news headline with a scam type; the map shows where that type was reported.

Full detail, file map and failure modes: [extra/docs/ARCHITECTURE.md](extra/docs/ARCHITECTURE.md).

## The numbers, explained

All numbers come from files in this repository and can be regenerated (see [Reproduce the numbers](#reproduce-the-numbers)). We separate **first-run** numbers (honest estimate for new messages) from **tuned** numbers (after fixing what a set exposed).

### What we measured

- **1,407 test messages** in 9 sets, written by us, 23 languages plus Hinglish: `dev_v1` (91) and `heldout_a` to `heldout_h` (133, 145, 171, 139, 176, 196, 178, 178). Every message has an expected label: verified (340), distorted (149), scam-like (443), can't verify (224), grievance (251).
- **88 scheme-finder queries** in 13 languages, in two sets (50 and 38).
- Each set after the first was written **after** the previous set's fixes, so a later set is a fresh test of the engine as it then stood. The first run of each set was recorded before any change made because of that set.

### Headline: how often is it right on messages it has not seen?

**On the newest set, H (178 messages, run once, before any change), Verity was right 162 times, 91.0%.** With a set this size the true figure could plausibly be anywhere from about 86% to 94%, so read it as "about 90%", not as a promise.

| Set | Messages | Right on the **first run** | Accuracy | Fakes called verified on the first run | Engine when it was first run |
|---|---|---|---|---|---|
| A | 133 | 113 | 85.0% | 1 of 61 | original |
| B | 145 | 130 | 89.7% | 1 of 64 | after A fixes |
| C | 171 | 146 | 85.4% | 1 of 76 | after A-B fixes |
| D | 139 | 120 | 86.3% | 2 of 59 | after A-C fixes |
| E | 176 | 152 | 86.4% | 3 of 73 | after A-D fixes |
| F | 196 | 170 | 86.7% | 1 of 80 | after E fixes |
| G | 178 | 152 | 85.4% | 2 of 69 | after E-F fixes |
| H | 178 | 162 | 91.0% | 1 of 67 | **with the complaint detector** |
| **A to E** | **764** | **661** | **86.5%** | **8 of 333** | original engine family |

How to read this table, honestly:

- **A to E, about 86.5%.** For the first five sets, each fix we made came from reading the misses of the set before. The next fresh set came back at the same level (F 86.7%, G 85.4%). Adding more keywords fixed the messages we had seen and did not carry over to new wording.
- **H, 91.0%.** What changed is *how* the engine recognises a complaint ("my money did not come", "someone took money from my account", "the clerk asks for a bribe"). Complaints are open-ended, so word lists keep missing new wording; they were 17 of the 26 errors in set G. Verity now also compares the message, using Param 2, with 76 hand-written complaint examples (`src/tools/grievance_exemplars.py`, none taken from a test set). One threshold was chosen on sets A to G. Set H was written afterwards and run once.
- **Fakes called verified on first runs:** 12 of 549 across all first runs, 1 of 67 on H. The final engine has 0, because every one was fixed and became a regression test. A message with a hard scam signal can no longer be "verified" at all.

### After the fixes (tuned: sets used for fixes, so optimistic)

| Set | Messages | Right | Accuracy | Fakes called verified |
|---|---|---|---|---|
| dev_v1 | 91 | 90 | 98.9% | 0 of 43 |
| heldout_a | 133 | 131 | 98.5% | 0 of 61 |
| heldout_b | 145 | 139 | 95.9% | 0 of 64 |
| heldout_c | 171 | 158 | 92.4% | 0 of 76 |
| heldout_d | 139 | 131 | 94.2% | 0 of 59 |
| heldout_e | 176 | 166 | 94.3% | 0 of 73 |
| heldout_f | 196 | 189 | 96.4% | 0 of 80 |
| heldout_g | 178 | 164 | 92.1% | 0 of 69 |
| heldout_h | 178 | 163 | 91.6% | 0 of 67 |
| **All** | **1407** | **1331** | **94.6%** | **0 of 592** |

Why these are higher: the engine was tuned on these very sets. They show the fixes work, not what a stranger's messages will score. **We did not reach 98 to 99% on unseen data and do not claim it.** The honest unseen figure is the first-run table above. Getting higher honestly needs real users' messages and native-speaker review, which we do not have yet.

### Where the remaining errors are (confusion matrix, tuned, all 1,407)

Rows are what the message should get; columns are what Verity returned.

| Expected \ returned | Verified | Distorted | Scam-like | Can't verify | Grievance | Right |
|---|---|---|---|---|---|---|
| **Verified** (340) | **319** | 2 | 0 | 16 | 3 | 93.8% |
| **Distorted** (149) | 0 | **144** | 1 | 4 | 0 | 96.6% |
| **Scam-like** (443) | 0 | 0 | **423** | 17 | 3 | 95.5% |
| **Can't verify** (224) | 1 | 0 | 6 | **208** | 9 | 92.9% |
| **Grievance** (251) | 4 | 0 | 1 | 9 | **237** | 94.4% |

| Outcome | Precision | Recall | F1 |
|---|---|---|---|
| Verified | 98.5% | 93.8% | 96.1% |
| Distorted | 98.6% | 96.6% | 97.6% |
| Scam-like | 98.1% | 95.5% | 96.8% |
| Can't verify | 81.9% | 92.9% | 87.0% |
| Grievance | 94.0% | 94.4% | 94.2% |
| **Macro average** | | | **94.4%** |

**How to read it.** *Precision*: when Verity says "scam-like", how often it is right. *Recall*: of all real scams, how many it finds. *F1*: one number balancing the two. Look at the off-diagonal cells, they are the story:

- **Zero** fake or distorted messages are called "verified" (592 tested). This is the error that can cost a person money, so it is the one with a build gate.
- Scam-like messages that were softened to "can't verify" tell the person to be careful, not that it is safe.
- A few genuine messages were not confirmed (a missed confirmation costs one more question; this is the trade we chose), and a few were wrongly flagged (a bill or notice with a company link). A plain ride or delivery hand-over OTP ("share OTP 4821 with the driver") is no longer flagged, as long as the message has no link, fee, APK or other scam sign.
- Grievance (a stuck payment or money lost) is still the hardest class, because complaint wording is open-ended.

### What each part adds

Same 1,407 messages in three modes:

| Mode | Right | Fakes called verified |
|---|---|---|
| Keyword search only (what a search box can do) | 548 / 1407 = 38.9% | 284 |
| Rules only, no embedding (offline mode) | 1168 / 1407 = 83.0% | 0 |
| **Param 2 + rules (the product)** | **1331 / 1407 = 94.6%** (91.0% on the newest unseen set) | **0** |

The rules carry the safety (0 fakes verified even offline). Param 2 adds about 11 points of accuracy, mostly by recognising a scam, a scheme or a complaint by meaning across languages without a name or a keyword.

### By language (tuned)

| Language | Messages | Right | | Language | Messages | Right |
|---|---|---|---|---|---|---|
| English | 496 | 93.8% | | Hindi | 268 | 94.4% |
| Hinglish | 231 | 93.9% | | Tamil | 61 | 93.4% |
| Bengali | 55 | 96.4% | | Telugu | 55 | 96.4% |
| Marathi | 51 | 98.0% | | Gujarati | 45 | 97.8% |
| Kannada | 38 | 97.4% | | Malayalam | 28 | 96.4% |
| Urdu | 19 | 100.0% | | Punjabi | 18 | 94.4% |
| Odia | 11 | 100.0% | | Nepali | 7 | 85.7% |

The other ten languages (Assamese, Maithili, Konkani, Sanskrit, Sindhi, Dogri, Bodo, Kashmiri, Manipuri, Santali) have only 2 to 5 test messages each, so they are a **coverage check, not an accuracy figure**. For Sindhi and Santali neither of the 2 messages was matched yet; this is a limitation we describe under [Limitations](#limitations). Full table: [evaluation/METRICS.md](evaluation/METRICS.md).

### Scheme finder

"Describe a need, get schemes." Set 2 was written after set 1's tuning and run once.

| Set | Queries | Right scheme first | In the top 3 | In the top 5 | Keyword filter, first |
|---|---|---|---|---|---|
| 1 (tuned after seeing misses) | 50 | 78% | 86% | 86% | 4% |
| **2 (unseen)** | **38** | **82%** | **97%** | **100%** | **8%** |

### Speed, size and cost

| | |
|---|---|
| Hosted proxy round trip (12 calls from the developer's Mac) | median 1.3 s, 90th percentile 1.6 s, worst 1.9 s |
| Offline fallback | starts after at most 9 seconds without a reply; instant when there is no connection |
| APK | 79.8 MB (all data and vectors inside) |
| Code | about 4,700 lines of Dart in the app, 400 lines of tests, 1,400 lines of Python tools and evaluation |
| Model calls so far | 1,574 query calls, 21 corpus batches (892 texts) in the local log, plus calls through the hosted proxy |

### What we do not claim

- Not 98 to 99% on unseen data. Not a result on real users' messages (none were used). Our best unseen figure is 91.0% on one set of 178 messages written by us.
- Not native-speaker reviewed for Odia, Assamese, Maithili, Konkani, Sanskrit, Sindhi, Dogri result sentences, nor for the map and accessibility strings in any language.
- Not a full list of government schemes: 123 (107 central, 16 state) are covered, and the data is not a live feed from the government.
- Not a legal or financial advice product. It says what a message looks like and who to call.

### Reproduce the numbers

```bash
cd src/app && flutter test              # 47 tests; re-runs every set and rewrites evaluation/results/
cd ../.. && python3 evaluation/report.py    # evaluation/RESULTS.md (headline, first run vs tuned)
python3 evaluation/metrics.py               # evaluation/METRICS.md (confusion matrix, precision/recall, languages)
```

No network is needed: the query vectors of every test message are cached in `src/app/assets/data/query_cache.json`. Per-message results: `evaluation/results/outputs/*.csv`.

## What people see when something is odd

A tool for people who may be anxious or in a hurry must not fail silently. Each case below has an automated test or was run on an Android emulator.

| Situation | What Verity does |
|---|---|
| Empty text | Nothing is sent |
| "hi", "ok", an emoji, "?!" | "Too short to check. Paste the whole message, including any link or amount." (in your language) |
| A 3,000-character forward | The bubble folds to six lines (tap to open) so the verdict stays visible. The first 1,400 and last 500 characters are embedded, the rules read all of it |
| 100,000 digits, a million spaces, hidden characters, nested brackets | No crash or hang (19 hostile inputs in `test/edge_test.dart`, each under 3 seconds); absurd numbers are ignored as amounts |
| No internet or airplane mode | Within 9 seconds: "Offline: limited check", still finds OTP/fee/link red flags, the helpline and the map card |
| Server busy or restarting | One quick retry, then the offline answer |
| Server key expired or missing | The same offline answer |
| Language with no translated screens | English text; the message is still checked correctly |
| Voice not available, or microphone refused | A plain message telling the person to type or paste |
| Huge text size or high contrast | The layout reflows (Settings, Accessibility) |

<p align="center">
<img src="extra/screenshots/09_edge_short.png" width="200" alt="Too short">
<img src="extra/screenshots/10_edge_long.png" width="200" alt="A very long forward, folded, with the verdict in view">
<img src="extra/screenshots/11_edge_offline.png" width="200" alt="Offline, limited check">
</p>

## Every call the product makes to a model

| # | Where | What is sent | Model | When | Logged |
|---|---|---|---|---|---|
| 1 | Embedding proxy: `src/server/vercel/api/embed.py` (hosted) or `src/server/proxy.py` (local), `POST /embed` | One user message (max 2000 chars) with the fixed instruction *"Represent this message for finding the matching government scheme, fraud pattern or help channel."*, 2048 dims, first 512 kept | **Param 2 Embedding** | Once per check; the scheme finder embeds what you typed; identical messages are answered from a cache | Metadata only (time, purpose, count, tokens), **never the message**: `src/data/model_calls.jsonl` for the local proxy, host logs for the hosted one |
| 2 | `src/tools/embed_corpus.py` | Our own reference texts (schemes, scam and genuine exemplars, fakes, helplines, news), no instruction | **Param 2 Embedding** | At build time only, never from the app | same file, `purpose: corpus:*` |
| 3 | `src/tools/build_query_cache.py`, `src/tools/build_grievance.py` | The evaluation messages, finder queries and 76 hand-written complaint examples | **Param 2 Embedding** | At evaluation time only | same file, `purpose: query` |
| 4 | App, **voice input (optional, not in the released APK)** | Microphone audio, handled by the phone's own speech recogniser (Android `SpeechRecognizer`) | **Not Param 2.** The phone's speech service, which may send audio to Google | **The released `Verity.apk` is built without voice, so this step does not exist in it and the app has no microphone permission.** In a build made with the `voice` flavor it is off by default, and only if the user turns on *Settings, Voice input* and taps the mic. Verity never records or stores audio and receives only the text | Not logged by us |

The Param 2 key exists only in the proxy host's environment variables. The app never sees it and it is not in this repository. Calls by the scripts in rows 2 and 3 use the key from a local `.env` that is git-ignored.

## Install it on your phone

1. On your Android phone open the [Releases page](../../releases) and download **`Verity.apk`** (80 MB).
2. Open the file. If Android asks, allow "Install unknown apps" for your browser or file manager.
3. Open **Verity**, choose your language, and skip or enter a name.
4. Paste a message, or use the **Share** option on a message in WhatsApp or SMS and choose **Verity**. (Copy the text and tap Paste works everywhere.)

The release APK was rebuilt after the ride/delivery OTP fix and the full-language update (every screen follows the chosen language), so a plain hand-over code ("share OTP 4821 with the driver") is no longer flagged. SHA-256 of `Verity.apk`: `54953e599b0bcdb5fcda5c2504932af0b9fc1cc9eee9084f1af05b7b77634763`.

Requirements: Android 7.0 or newer, an internet connection for full checks (offline gives a reduced check). The APK is debug-signed, which is fine for installing directly; it is not on the Play Store.

**Build it yourself** (Flutter 3.41, Dart 3.11, JDK 17 or newer):

```bash
cd src/app && flutter pub get
flutter build apk --release --flavor novoice --dart-define=VOICE=false   # the released APK: no voice, uses the hosted proxy
flutter build apk --release --flavor voice --dart-define=PROXY_URL=http://<your-computer-ip>:8787   # your own proxy
```

**Run your own proxy.** Needs the Param 2 URL, key and model name from the event email.

```bash
cp .env.example src/server/.env      # fill in the three values; .env is git-ignored
cd src/server && VERITY_ENV_FILE=.env python3 proxy.py     # listens on :8787
```

**Host it (free tier on Vercel):** `cd src/server/vercel && vercel link`, add `PARAM2_URL`, `PARAM2_API_KEY`, `PARAM2_MODEL` with `vercel env add NAME production`, then `vercel deploy --prod`. A Dockerfile for the stdlib proxy is in `src/server/Dockerfile`. Check it: `curl <your-url>/health`.

Note: anyone who knows a proxy URL can call it. The hosted proxy is rate-limited and caps a message at 2000 characters, but treat the Param 2 key as shared and revoke it after the event.

## Accessibility

Settings, Accessibility: **four text sizes** (the default is a little smaller than a typical app, "Large" and "Extra large" are there for low vision), **bold text**, **high contrast**, **reduced motion**. Scrolling is flat (no stretch or bounce that enlarges the screen). Every result also shows the English line, and every action has an icon and a word. Screen-reader labels and a read-aloud option are on the roadmap; we have not yet had the app tested by people who use screen readers.

## Languages tested

All 22 scheduled languages plus English and Hinglish: Assamese, Bengali, Bodo, Dogri, Gujarati, Hindi, Kannada, Kashmiri, Konkani, Maithili, Malayalam, Manipuri, Marathi, Nepali, Odia, Punjabi, Sanskrit, Santali, Sindhi, Tamil, Telugu, Urdu. **What is translated.** The app screens and the result sentences exist in 19 languages: English, Hindi, Bengali, Tamil, Telugu, Marathi, Gujarati, Kannada, Malayalam, Punjabi, Urdu, Nepali, Odia, Assamese, Maithili, Konkani, Sanskrit, Sindhi and Dogri. Kashmiri, Bodo, Manipuri and Santali are mostly still English in the interface. A message in any of the 23 languages is checked, whatever language the screen is in. Result sentences for Odia, Assamese, Maithili, Konkani, Sanskrit, Sindhi and Dogri were written by us and have not been reviewed by native speakers. Settings, Accessibility, the map and the other screens are now translated too in those 19 languages (a test fails if any interface string is still English); those translations are also unreviewed. Changing the language changes every screen, and the system copy/paste menu where Android has that language, but not the conversation already on screen: each answer stays in the language it was made in. State names on the map are translated for Hindi only.

Tested in depth (20 or more messages): English, Hindi, Hinglish, Tamil, Telugu, Bengali, Marathi, Gujarati, Kannada, Malayalam, Punjabi, Odia, Urdu. Tested lightly (a few messages each, ours, unreviewed): Assamese, Nepali, Maithili, Konkani, Sanskrit, Sindhi, Dogri, Bodo, Kashmiri, Manipuri, Santali.

## Limitations

What Verity does not do well yet, why, and what we will do about it. We list these so nobody trusts it further than it deserves.

| Limitation | Why it is like this | What we will do |
|---|---|---|
| **Only 123 schemes are covered**, not every central and state scheme | Adding more means building and keeping a proper scheme database (collect, clean, review and refresh every record) and an API service on top of it. The accurate source would be the government's own scheme data through an official API, called through our proxy. That needs the government's approval and access, which we could not get within the event window. We therefore built the 123 from public scheme pages and reviewed them by hand. While a scheme is missing, Verity says "can't verify" and points to the official portal; it does not guess | Set up the scheme database and API service, apply for official data access, then load state schemes and refresh records automatically |
| **Rarer languages** (Sindhi, Santali, Kashmiri, Bodo, Manipuri, Dogri, Konkani, Maithili, Sanskrit, Assamese) are only lightly covered. In our tests Sindhi and Santali were not matched yet | We had **2 to 5 test messages per language** and no native speakers on the team to write or review more. Reference texts in these scripts are few, and we had no way to judge Param 2's quality on them in the time available | Recruit native-speaker reviewers (the first item in [Roadmap](#roadmap)), write 30 or more messages per language, add exemplars, and re-measure |
| **Grievance messages** ("my payment is stuck", "someone took money from my account") are still the weakest class (94.4% tuned) and the easiest to confuse with a scam that mentions an OTP | Complaints are written in endless ways. We added a meaning-based detector with 76 hand-written examples, which raised the unseen score from about 86% to 91%, but 76 examples cannot cover every wording, and a ride or delivery OTP is cleared only when it reads as a plain hand-over code with no link, fee or APK, so an unusual wording of one can still be flagged, and a scam copying that wording with nothing else suspicious would be cleared | More real-style complaint examples, reviewed by native speakers, and a past-tense test ("I already shared it") |
| **Images are not read.** Many scams arrive as screenshots | Reading text from a picture needs an on-device OCR engine, which is a second non-Param-2 component. We designed it ([CIRCLE_TO_CHECK.md](extra/docs/CIRCLE_TO_CHECK.md)) but a safe version needs about two days with an accuracy test, and the submission window was shorter | **Our next focus** |
| **No warning before you open a message** | An opt-in notification layer needs careful privacy design and testing on real phones ([SECURITY_LAYER.md](extra/docs/SECURITY_LAYER.md)) | Second focus, after OCR |
| A scheme described without its name can match a real scheme by similarity; a genuine bill with a company link can be called scam-like | Meaning-based search is approximate; we chose to err towards caution | Tighten with more genuine exemplars |
| Scheme amounts are noisy for some schemes | Amounts come from public pages that are inconsistent, so the wrong-amount check is deliberately cautious | Re-pull and review the registry against each scheme's own portal |
| The map counts **news reports**, by the state named in the headline | It shows where a scam type was reported, not how common it is, and cannot know where your message came from. Types come from plain keywords, so some headlines land in "other" | Add more sources; better typing |
| Test messages are ours, not real users' | We could not collect real messages safely or quickly | Consented real messages, with names and numbers removed |
| Hosted proxy depends on the event's key | The key may stop working after the event; the app then falls back to the limited check | Move to a key we control after the event |
| Fonts download on first online run; the APK is debug-signed and 80 MB | We did not bundle fonts or set up release signing in time | Bundle fonts, sign for release, shrink assets |
| Share-to-Verity was tested with Android's share intent on an emulator, not inside every version of WhatsApp or every SMS app | Time to test across apps and devices | Test on more phones |
| Result sentences for 7 languages, and the map and accessibility strings in all languages but English and Hindi, are not native-reviewed. State names are English except in Hindi | Same: no native reviewers yet | Same as the first row |

## Roadmap

**Where we are focusing next, in this order:** (1) **OCR, "circle to check"**, so people can check a screenshot, which is how a large share of scams arrive; (2) **native-speaker review and more test messages** for every language, starting with the rarer ones; (3) **the message security layer**, an opt-in warning before you open a risky message; (4) accessibility with screen readers, offline fonts and release signing. We will keep reporting first-run and tuned accuracy separately as we go.

| Next | Why | Status |
|---|---|---|
| **Circle to check**: select text in a screenshot, read it on the phone with OCR, check it | Many scams arrive as images | Designed: [CIRCLE_TO_CHECK.md](extra/docs/CIRCLE_TO_CHECK.md). On-device OCR reads Latin and Devanagari first (about 10 of 23 languages) |
| **Message security layer**: opt-in warning when a risky SMS or WhatsApp message arrives, with a local pre-filter so ordinary chat never leaves the phone; plus an MCP tool so AI assistants can call Verity | Warn before the tap, not after | Designed: [SECURITY_LAYER.md](extra/docs/SECURITY_LAYER.md) |
| Native-speaker review of every language, and real (consented) messages for evaluation | The honest path from about 91% towards the high 90s | Needs partners |
| Screen-reader labels, read-aloud, user testing with people who use assistive tech | Accessibility beyond text size and contrast | Planned |
| Offline fonts, release signing, Play Store listing | Easier install and first run | Planned |
| **Scheme database and official data access**: a hosted database and API for scheme records, fed from the government's own data through our proxy once approval is granted; then state-level schemes | Today only 123 schemes (107 central, 16 state) are covered, from public pages, and the records can go out of date | Needs government approval and a database to host |
| More helplines, partnerships with fact-checkers | Coverage and freshness | Planned |

## Contributing

Contributions are welcome: native-speaker review, new test messages, schemes, helplines, screens. Read [CONTRIBUTING.md](CONTRIBUTING.md) first. The short version:

1. Param 2 Embedding stays the only AI model; nothing generated is shown to users.
2. Never commit a key; never log message text.
3. `cd src/app && flutter test` must pass, including the gate that no fake comes back "verified".
4. Write new test messages **before** looking at the engine's answers, and report first-run and tuned numbers separately.

## Licensing

| Part | Licence |
|---|---|
| Code in this repository (app, proxy, tools, evaluation scripts) | **MIT**, see [LICENSE](LICENSE) |
| Documentation, logo, screenshots, our scam and genuine exemplars, test messages and result sentences | MIT, same as the code |
| Scheme records | Derived from public government pages (myScheme and official portals); keep the source credit when reusing |
| Fact-check entries | Title, excerpt and link only; copyright stays with Newschecker, Factly, Fact Crescendo |
| News headlines | Headline and link only, publisher named; copyright stays with each publisher |
| State outlines | DataMeet community maps, CC BY 2.5 India (attribution required), simplified |
| Fonts | Noto Sans family and DM Sans, SIL Open Font License, via Google Fonts |
| Libraries | Flutter, Dart and the packages in `src/app/pubspec.yaml`, each under its own permissive licence |
| Param 2 Embedding | Used through the event's API under BharatGen's terms; not redistributed here |

## Repo layout

```
README.md  LICENSE  CONTRIBUTING.md  llms.txt  .env.example  .gitignore  requirements.txt
src/app          the Flutter app: lib/engine (logic), lib/screens, lib/l10n (sentences), test, assets, android
src/server       the embedding proxy: proxy.py (local), Dockerfile, vercel/ (hosted)
src/tools        data and embedding build scripts
src/data         registry (JSON), vectors, model-call log
evaluation       test sets, per-message results, RESULTS.md, METRICS.md, report scripts
extra            logo, screenshots, ARCHITECTURE.md, design notes, checklists
```

## FAQ

**Is this an AI chatbot?** No. The only model is Param 2 Embedding, which turns text into numbers for search. Rules decide; people wrote every sentence.

**Does it send my messages anywhere?** The text of a message you check goes once to the embedding proxy to be turned into numbers. It is not logged or stored there. Your chats stay on your phone. The released app has no voice input.

**Why can it say "can't verify"?** Because guessing is how people lose money. It would rather say it does not know.

**How accurate is it?** 91.0% on the newest set of messages it had never seen (162 of 178, run once); about 86% on the five sets before we added the complaint detector; 0 of 592 fakes called verified in the final engine. Details above.

**Does it work offline?** Yes, in a reduced mode: it still catches OTP, fee, APK and unofficial-link red flags and shows the helpline.

**Why only 123 schemes?** Covering more needs a scheme database and an API service, and the most reliable source is the government's own data through an official API call from our proxy. That requires approval we could not obtain in the event window, so we started with 123 schemes built from public pages. Outside them, Verity says "can't verify" and never guesses. See [Limitations](#limitations).

**Which languages?** 23 are checked; 19 have translated screens. See the table above for how well each was tested.

**Can I trust a "verified"?** It means "this matches a real scheme and nothing in the message looks like a scam". It is not a guarantee: always use the official link or helpline shown before paying anyone.

**Who made it?** A student team for the BharatGen Embeddathon 2026. The code was written with an AI coding assistant; none of that assistant runs inside the product.

## Machine-readable summary

```yaml
name: Verity
type: android-app
purpose: classify forwarded messages as scheme-verified, distorted, scam-like, cannot-verify, or grievance; route to official link or helpline
ai_models_in_product: [Param 2 Embedding]
non_param2_steps: [none in the released APK; the source has an optional voice flavor that uses the phone's speech recogniser, off by default]
generated_text_shown_to_users: false
languages_checked: 23
languages_with_translated_ui: 19
license_code: MIT
accuracy_first_run_unseen: {correct: 162, total: 178, percent: 91.0, note: newest unseen set H run once; sets A-E before the complaint detector were 661 of 764 = 86.5}
accuracy_tuned_all_sets: {correct: 1331, total: 1407, percent: 94.6, note: tuned on these sets}
fakes_called_verified_final: {count: 0, of: 592}
fakes_called_verified_first_runs: {count: 12, of: 549}
baselines: {keyword_search_percent: 38.9, rules_only_offline_percent: 83.0}
scheme_finder_unseen: {queries: 38, top1_percent: 82, top3_percent: 97, top5_percent: 100}
tests: 47
data: {schemes: 123, fact_checked_fakes: 96, scam_exemplars: 172, genuine_exemplars: 63, helplines: 29, news_reports: 412, map_regions: 36}
not_claimed: [98-99% accuracy on unseen data, native-speaker review of rarer languages, play-store readiness]
run_tests: "cd src/app && flutter test"
regenerate_numbers: ["python3 evaluation/report.py", "python3 evaluation/metrics.py"]
key_files: [src/app/lib/engine/verdict.dart, src/app/lib/engine/claims.dart, src/app/lib/engine/corpus.dart, evaluation/METRICS.md, extra/docs/ARCHITECTURE.md]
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
