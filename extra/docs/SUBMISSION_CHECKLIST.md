# Verity: submission checklist (BharatGen Embeddathon 2026)

Written from the event page, the submissions page and the 4-page problem statement (17 Dec version).
**Nothing here has been submitted.** This file is for us to agree on what is needed.
It is about Verity only.

## 0. The dates that matter

| What | When (IST) |
|---|---|
| Submissions close | **Thu 17 Dec, 9 pm** (extended from 6 pm) |
| Who submits | The team lead, **once**, with the team lead's email |
| Event API key stops working | Treat 9 pm as the end; the live demo will not work after it unless we host our own |
| Top 10 demo online to the jury | After 17 Dec; the team lead is emailed |
| Winners announced | Tue 22 Dec, by email and phone to the team lead |

## 1. The rules, and where Verity stands

| Rule (from the problem statement) | Verity today | Risk |
|---|---|---|
| Param 2 Embedding is the **only** AI model. No LLMs, other embedding models or re-rankers | Embeddings are Param 2 only. Verdicts are rules over similarity scores. No generated text | Low |
| **Hidden model call = disqualification.** README must list every model call | One call: `POST /embed` on our proxy, one message per check. Logged to `data/model_calls.jsonl` with no message text. Must be listed in the README | Low, if the README lists it |
| **Voice input** | Speech-to-text is a second AI model (the phone's recogniser, not Param 2). Not in the rules' list of banned things by name, but the headline rule is "the only AI model". It is **off by default**, switchable in Settings, and disclosed in the README | **Medium. Ask in the WhatsApp group before submitting. If the answer is no or unclear, build the submission APK with `VOICE=false`, which removes it** |
| Work must be original; open-source libraries and public datasets **with credit** | Data comes from public sources (myScheme, fact-checkers, news). README Credits section must list them and the libraries | Medium: the Credits section must exist and be accurate (see section 4) |
| API key is for our team only; **never commit it** | Key lives in `server/.env` outside the repo; the app only knows the proxy | Low: check `.gitignore` and search the repo for the key before pushing |
| Building starts 16 Dec, 6 pm | Planning before that is allowed | Nothing to do |
| Teams of 1 or 2; one team per person; 18+ (any under-18 member means mentorship only, no prize) | | Confirm every member's age |
| Judges' decision is final | | Tick the declaration |
| AI coding tools may be used | | Fine |

## 2. How judges score (this is what to optimise)

1. How useful it is, and how well it serves India
2. Whether it works end to end
3. The quality of its results
4. How clearly it is explained

So: a working product, honest measured results, and a README a stranger can follow in two minutes.

## 3. The form, field by field (have these ready)

| Field | Required | Our answer / what we need |
|---|---|---|
| Project name | yes | Verity |
| Use case (real problem, with an example) | yes | A forwarded message says "PM Kisan: pay ₹200 to get ₹12,000". Is it real? Verity says it is a scam and points to the helpline |
| What it does (2 to 3 lines) | yes | Checks a forwarded message against government scheme records, fact-checked fakes and known scam patterns, in 23 languages, and says verified / distorted / scam-like / can't verify / grievance, with the official link or helpline |
| Who it's for | yes | People in India who receive scheme and scam forwards on WhatsApp, especially in their own language |
| Future plans | yes | Held-out expansion, more states' schemes, share-sheet from WhatsApp, community-reported fakes |
| GitHub repo link | yes | **Public**. Must open without signing in. We do not have a repo yet |
| Languages tested on | yes | Write the real list from `evaluation/RESULTS.md`, not "All 22" unless every one is tested |
| Live demo link | optional, preferred | Needs a public HTTPS proxy plus a web build. Not done |
| Presentation link | optional | Not made |
| API key used | yes | The event key from the email. **Give it in the form only, never in the repo** |
| Solo or team, team name | yes | If solo, full name as team name |
| Techfest Team ID (TM-…) and Competition ID (BGA-…) | if we have them | From techfest.org, Team Management. Blank if we signed up only through BharatGen's form |
| Full names of all members | yes | As they should appear on certificates |
| Team lead's email and phone | yes | Used to reach top teams and winners |
| Team background | yes | Tech, non-tech or mixed |
| In person or online | yes | |
| Age | yes | |
| Declaration | yes | Param 2 only, README lists every model call, work is ours |
| Judging agreement | yes | |

## 4. The repo: what judges expect

Required layout (the page says "keep this layout"):

```
README.md          what it does, how to run it, every model call, results, languages tested, credits
.env.example       variable names only
.gitignore         must list .env
requirements.txt   or package.json
src/               all code, including the front end
evaluation/        test queries, outputs and results (compare with keyword search)
extra/             optional: slides, screenshots, demo video
```

| Item | Status |
|---|---|
| `README.md` (what it does, how to run, every model call, results, languages tested, credits) | **Done.** Credits list public sources and libraries only |
| `.env.example` (names only) | **Done**, at the root |
| `.gitignore` listing `.env`, `build/`, `dist/`, `*.apk`, `model_calls.jsonl` | **Done** |
| `requirements.txt` | **Done** (standard library only; the file says so) |
| `src/` | **Done**: `src/app`, `src/server`, `src/tools`, `src/data` |
| `evaluation/` with queries, outputs, results and a keyword baseline | **Done**: 5 sets (679 messages), two scheme-finder sets (88 queries), per-message CSVs, `RESULTS.md` |
| `extra/` with screenshots and docs | **Done** (screenshots may be stale after the finder and Settings screens; retake if time allows) |
| No key anywhere in the folder | **Checked** on 17 Dec (no key value found). Re-run the scan right before pushing |
| No APK committed. Put it on a GitHub Release and link it | **You**: APKs are in `dist/` (gitignored) |
| The repo is **public** | **You**: not created |

## 5. What the README must say (judges and the disqualification rule)

1. What it does, for whom, with one worked example.
2. **Model calls table**: where, what text is sent, which model, how often, cached or not. Param 2 only. If voice stays in, add the phone's speech recogniser as a clearly separate row and say it is off by default.
3. How to run: proxy, app, tests.
4. Results: the numbers from `evaluation/RESULTS.md`, including what was tuned on what, and the keyword baseline.
5. Languages tested: the list actually tested.
6. Limits, stated plainly.
7. **Credits**: Param 2 Embedding (BharatGen); scheme records from myScheme (myscheme.gov.in, Government of India); fact-checks from Newschecker, Factly and Fact Crescendo (title, excerpt and link only); news headlines from the publishers named in `news_reports.json` via Google News RSS (headline and link only); Flutter and the packages in `pubspec.yaml`; Noto and DM Sans fonts via Google Fonts (SIL OFL).

## 6. Our own to-do, in order

| # | Item | Why | Status |
|---|---|---|---|
| 1 | Voice input, off by default, switch in Settings | You asked for it | **Done.** One APK (`Verity.apk`) with the switch. README states the organisers allowed it in the participants' WhatsApp group. Add a screenshot of that message to `extra/` as evidence. `--flavor novoice` still builds a version with no microphone permission |
| 2 | Larger evaluation with held-out sets and a keyword baseline | Honest numbers | **Done.** First run on unseen sets: **509/588 = 86.6%**. After fixes (tuned, so optimistic) 94 to 100%. 98 to 99% is **not** reached on unseen data and is not claimed |
| 3 | Fix the known gaps | Solidity | **Done** where the tests showed them. Weak: grievance class, rare languages, invented schemes that sound real |
| 3b | Scheme finder by situation; share-sheet intake; state map of similar scams; named chats; accessibility; logo | Covers the finder repos, usefulness | **Done.** Unseen finder set: top-1 81.6%, top-3 97.4%, top-5 100% (keyword 7.9% top-1) |
| 4 | Rebuild APK; test on a real phone | You judge it by using it | Rebuilt and installed on the team phone over USB on 17 Dec. Works on any network through the hosted proxy |
| 5 | Required layout | Judges look in fixed places | **Done** |
| 6 | README | Required | **Done** (re-read once before submitting) |
| 7 | Secret scan | Public repo | Clean on 17 Dec. **Repeat before the push** |
| 8 | Voice allowed? | Decides the voice row | **Answered by organisers (per the team).** Keep the screenshot |
| 9 | Create the **public** GitHub repo; push; open it in a private window | Required | **You** (we do not push without your say) |
| 10 | Host the proxy over HTTPS (live demo link) | Preferred by judges | **Done**: `https://verity-proxy-flax.vercel.app` (Vercel, key in its env vars). Watch the event key's expiry |
| 11 | Names, ages, phone, email, Techfest IDs | Form | **You** |
| 12 | Team lead submits **once**, before **9 pm IST** | Required | **You** |
| 13 | After submitting: keep the proxy up if you demo; the event key may stop at 9 pm | Top-10 demo | **You** |

Open risks: the scheme records came to us through another team's copy of the myScheme data; consider re-pulling them straight from myScheme. Translations for Odia, Assamese, Maithili, Konkani, Sanskrit, Sindhi and Dogri are unreviewed by native speakers; Kashmiri, Bodo, Manipuri and Santali are mostly English.
