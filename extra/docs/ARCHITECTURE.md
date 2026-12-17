# Verity architecture

This page explains how one check flows through the system, what each file does, what is stored where, and what happens when something goes wrong. For the pitch and the numbers see the [README](../../README.md).

## 1. The big picture

```mermaid
flowchart LR
  U[User: paste, share from WhatsApp or SMS, or voice] --> A[Flutter app on the phone]
  A -->|1. rules, no model| C[claims.dart]
  A -->|2. text, max 2000 chars| P[Embedding proxy]
  P -->|key stays here| M[(Param 2 Embedding)]
  M --> P --> A
  A -->|3. cosine search on the phone| K[corpus.dart: schemes, scams, genuine, fakes, helplines]
  C --> V[verdict.dart: rules]
  K --> V
  V --> R[Result: outcome, reasons, official link or helpline, similar scams on the map]
```

Only step 2 leaves the phone, and only the message text goes (no name, no phone number, no device id). All reference data and all vectors ship inside the APK, so step 3 runs on the phone.

## 2. One check, step by step

| # | What happens | File | Uses a model? |
|---|---|---|---|
| 0 | Input is trimmed. Fewer than 4 letters or digits returns "too short to check" instead of a guess | `engine/checker.dart` `tooShort` | no |
| 1 | Digits in any Indian script are normalised. Amounts (with lakh, crore, hazar), links, phone numbers and flags are read: fee ask, OTP/PIN ask, APK, prize, urgency, "pay or it is cut", job or loan fee bait, risky domain endings. Negation is handled ("no fee", "never share your OTP"). Only the first 20,000 characters are read | `engine/claims.dart` | no |
| 2 | The message is embedded by Param 2 with a fixed retrieval instruction, 2048 dims, first 512 kept and re-normalised. Longer than 2000 characters: first 1400 plus last 500 are sent. A cache holds the 769 evaluation messages. One retry on a busy server; a timeout falls straight back to offline mode | `engine/checker.dart` `embed` | **Param 2** |
| 3 | The query vector is mean-centred and compared (cosine) with: 123 schemes, 172 scam exemplars, 63 genuine exemplars, 96 fact-checked fakes, 29 helplines. Scheme names are also matched directly (English plus 10 scripts) | `engine/corpus.dart` | no (vectors precomputed) |
| 4 | Rules combine claims and similarities into one of five outcomes with reason codes. Thresholds live in one class | `engine/verdict.dart` `Thresholds`, `decide` | no |
| 5 | Reason codes become sentences from a table written by people, in the user's language with the English line beside it. The card adds the official scheme, the helpline, and "similar scams reported in N states" | `screens/check_page.dart`, `l10n/` | no |
| 6 | The message is tagged with a scam type by keywords and matched to news reports of the same type, per state | `engine/kinds.dart`, `screens/map_page.dart` | no |

**Offline mode.** If step 2 fails, steps 1, 3 (name match only), 4, 5, 6 still run. The card says "Offline: limited check". In this mode a plain question can be "verified" only by name match, never by similarity. Measured: 84.5% right and 0 fakes called verified (see METRICS.md).

## 3. Outcomes

`V.verified`, `V.distorted`, `V.scam`, `V.cant`, `V.grievance`. The engine prefers `cant` to a guess. A claim whose amount contradicts the matched scheme is never `verified`. A real scheme plus an unofficial link plus an ask is `scam`, not `verified`.

## 4. Repository map

| Path | What it is |
|---|---|
| `src/app/lib/engine/` | the product's logic: `claims`, `corpus`, `verdict`, `checker`, `kinds` (no UI) |
| `src/app/lib/screens/` | check page, schemes and finder, map, settings, onboarding, shell and drawer |
| `src/app/lib/l10n/` | every sentence, by language (`strings_*.dart`) |
| `src/app/lib/state.dart` | app state: language, chats, accessibility, voice switch, map filter |
| `src/app/lib/voice.dart` | optional speech input (phone's own recogniser, off by default) |
| `src/app/assets/data/` | registry JSON, `query_cache.json`, `india_states.json` |
| `src/app/assets/vectors/` | packed embeddings (`*.bin`) for each corpus |
| `src/app/android/` | Android project: flavors `voice` / `novoice`, share-sheet intent filter, `MainActivity.kt` |
| `src/app/test/` | 41 tests: claims, corpus, edge inputs, eval gate, finder, voice switch, map kinds |
| `src/server/proxy.py` | stdlib proxy for a laptop or Docker; `src/server/vercel/` is the hosted version |
| `src/data/registry/` | source of truth for schemes, scams, fakes, helplines, news; `model_calls.jsonl` is the call log |
| `src/tools/` | build scripts: extend the corpus, embed it, pack vectors, build the query cache and the state outlines |
| `evaluation/` | test sets, per-message outputs, `RESULTS.md` (headline), `METRICS.md` (deep numbers) |
| `extra/` | logo, screenshots, design notes and checklists |

## 5. Data and where it comes from

| Data | Size | Source | Built by |
|---|---|---|---|
| Schemes | 123 unique records | myScheme (Government of India) and official portals | `extend_corpus.py` adds aliases in 10 scripts |
| Fact-checked fakes | 96 | Newschecker, Factly, Fact Crescendo (title, excerpt, link only) | registry |
| Scam and genuine exemplars | 172 and 63 | written by us, in many languages | `extend_corpus.py` |
| Helplines | 29 | national departments' published numbers and portals | registry |
| News reports | 412 | Google News RSS headlines and links, publisher named | registry |
| State outlines | 36 states and union territories | DataMeet community maps, CC BY 2.5 India, simplified | `build_states.py` |

Vectors are made once, at build time, with the same model and no instruction for reference texts (`embed_corpus.py`), and with the retrieval instruction for user queries (the proxy). Query and reference vectors are both truncated to 512 dimensions.

## 6. Privacy model

- Message text leaves the phone once, to the proxy, to be embedded. It is not logged, not stored and not used for anything else. The proxy log line has time, purpose, count and token count.
- Chats and settings are stored on the phone only (`shared_preferences`). "Clear saved checks" deletes them.
- The Param 2 key exists only in the proxy host's environment variables.
- Voice input is off by default. When on, the phone's own speech service turns audio into text; Verity receives only the text and never stores audio. This is the only non-Param-2 step and is disclosed in the app and the README.

## 7. What happens when things go wrong

| Situation | What the user sees |
|---|---|
| Empty text | nothing is sent |
| "hi", "ok", an emoji, "?!" | "Too short to check. Paste the whole message, including any link or amount." (`rShort`) |
| A very long forward (above 2000 characters) | the bubble folds to six lines (tap to open); first 1400 plus last 500 characters are embedded; the rules read up to 20,000 characters |
| 100,000 digits, a million spaces, zero-width characters, null bytes, nested brackets | no crash, no hang (tested; each under 3 seconds); absurd numbers are ignored as amounts |
| No internet, airplane mode, or DNS failure | immediate fallback to offline mode within the 9 second timeout; the card says "Offline: limited check" |
| Proxy busy (429) or restarting (5xx) | one retry after 0.8 s, then offline mode |
| Proxy returns a bad body | offline mode |
| The host's key is missing or expired | proxy returns 503; the app runs in offline mode |
| Language the screens are not translated into | English text, with the message still checked correctly |
| A message in Kashmiri, Bodo, Manipuri, Santali, Sindhi | checked, but see the language table in METRICS.md: these have only a few test messages and two of them failed |
| Voice not available for the language | "Voice is not available for this language on this phone. Type or paste instead." |
| Microphone permission refused | "Microphone permission was not given." |
| Very large text size or high contrast | layouts reflow; chosen in Settings → Accessibility |

## 8. Build flavors

`voice` (default for releases) includes the microphone permission and the Settings switch. `novoice` removes the permission and the setting entirely (`--flavor novoice --dart-define=VOICE=false`). The proxy URL is set with `--dart-define=PROXY_URL=...`; the default is the hosted proxy.
