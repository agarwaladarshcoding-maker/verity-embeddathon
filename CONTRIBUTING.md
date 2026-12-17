# Contributing to Verity

Thank you for helping. Verity protects people from scam messages and points them to real government schemes, so correctness and privacy matter more than speed.

## Ground rules (these are not negotiable)

1. **Param 2 Embedding is the only AI model inside the product.** No LLM, no other embedding model, no re-ranker, no generated text. Every sentence a user sees is written by a person and stored in `src/app/lib/l10n/`.
2. **Never commit a key.** The Param 2 URL, key and model name live in `.env` (git-ignored) or in the host's environment variables. Run `git grep -I "PARAM2_API_KEY="` before every push; only `.env.example` (names, no values) may match.
3. **Never log or store message text.** The proxy logs metadata only (time, purpose, count, tokens). The app saves chats only on the phone.
4. **Every model call is listed** in the README's "Every call the product makes to a model" table. If you add one, add a row in the same pull request.
5. **When unsure, say "can't verify".** The regression gate fails the build if any fake or distorted claim comes back "verified".
6. **Be honest in numbers.** Report first-run results on new sets separately from tuned results (see `evaluation/RESULTS.md`).

## Set up

```bash
git clone <this repo> && cd <repo>
cd src/app && flutter pub get && flutter test      # 41 tests, about 10 seconds, no network
```

You need Flutter 3.41 / Dart 3.11. Python 3.10+ is needed only for the tools in `src/tools` and `evaluation/`; they use the standard library only. To run the proxy yourself see "Try it" in the [README](README.md).

## Where things are

| You want to change | Edit | Then run |
|---|---|---|
| How a message is read (amounts, OTP/fee/APK asks, links) | `src/app/lib/engine/claims.dart` | `flutter test` |
| When a message is called scam, distorted, verified | `src/app/lib/engine/verdict.dart` (thresholds in `Thresholds`) | `flutter test`, then read the confusion matrix in `evaluation/METRICS.md` |
| A scam type on the map | `src/app/lib/engine/kinds.dart` | `flutter test test/map_kinds_test.dart` |
| A sentence or a language | `src/app/lib/l10n/strings_*.dart` | `flutter test` |
| Schemes, helplines, scam or genuine exemplars | `src/data/registry/*.json`, then `python3 src/tools/extend_corpus.py` | embed and pack, see below |
| A screen | `src/app/lib/screens/` | run on a device, attach a screenshot |
| The hosted proxy | `src/server/vercel/api/embed.py` and `src/server/proxy.py` (keep the two in step) | |

After changing the registry: `python3 src/tools/extend_corpus.py`, `VERITY_ENV_FILE=.env python3 src/tools/embed_corpus.py` (needs the key), `python3 src/tools/pack_vectors.py`.

## Adding test messages

Add a set under `evaluation/` (see `evaluation/build_sets.py`), embed it with `python3 src/tools/build_query_cache.py`, run `flutter test`. **Write new sets before you look at how the engine does on them**, record the first run, then fix. Mark each message with a label: `V` verified, `D` distorted, `S` scam-like, `C` can't verify, `G` grievance. Use messages you wrote; never paste a real person's message.

## Adding or improving a language

Result sentences and screens are plain Dart maps: copy the `en` block in `strings_a.dart` to `strings_g.dart` style files and translate. Native-speaker review is the single most valuable contribution right now (see "Limitations" in the README). Say in the pull request whether you are a native speaker and whether you reviewed existing text.

## Pull request checklist

- [ ] `cd src/app && flutter analyze lib` shows no errors; `flutter test` passes (the regression gate included)
- [ ] No key, no `.env`, no APK, no personal message in the diff
- [ ] README model-call table still true
- [ ] New or changed numbers regenerated with `python3 evaluation/report.py` and `python3 evaluation/metrics.py`
- [ ] A screenshot for any UI change, and checked with Settings → text size "Extra large" and in Hindi

## Reporting a problem

Open an issue with: what you pasted or tapped, what Verity said, what you expected, the app language, and whether you were online. **Do not paste a real person's private message**; replace names and numbers. For a security problem (a leaked key, a way to read other people's checks) do not open a public issue; contact the maintainers privately.

## Licence

Code: MIT (see [LICENSE](LICENSE)). By contributing you agree your contribution is MIT-licensed. Data keeps its source's terms (see "Licensing" in the README); do not add data you do not have the right to redistribute.
