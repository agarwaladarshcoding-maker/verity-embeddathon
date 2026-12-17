# Verity checklist

Rule used: a reference repo counts as **covered** only if what it does for a citizen is something Verity does today, using Param 2 only.
Basis: READMEs of 14 cloned repos plus the public README of the rest. I did not run any of their code. Four repos had no usable README.

## A. Product

| Item | Status |
|---|---|
| Claim extractor (digits in any script, amounts, links, OTP/fee/APK, negation) | Done |
| Retrieval (mean-centred nearest neighbour + scheme-name match) | Done |
| Key-safe proxy with call log (no message text) | Done |
| Verdict engine: verified / distorted / scam-like / can't verify / grievance | Done |
| Helpline card, fact-check proof link, offline "limited check" | Done |
| Eval gate: 0 of 303 fakes come back "verified" (full and offline mode), 19 tests pass | Done. Sets are self-written; first-run unseen accuracy 86.6% |
| Credits removed from README and data files | Done |
| Android APK (`dist/Verity.apk`, 80 MB, voice switch in Settings) | Done, rebuilt 17 Dec, installed on a real phone |
| APK talks to Param 2 from a phone | Done: hosted proxy on Vercel, works on any network |
| Public HTTPS proxy (so the APK works anywhere) | Done: `https://verity-proxy-flax.vercel.app`; the key is only in Vercel env vars |
| Release signing key (APK is debug-signed) | Not done: fine for sideloading, not for Play Store |
| Held-out evaluation sets | Done: 4 held-out sets (588 messages) plus dev 91 |
| Ladli Behna / Mahtari Vandan ₹5,000 come back "scam", should be "distorted" | Mostly fixed in the verdict rules |
| Noisy amounts in registry (PMEGP ₹100 crore) | Not done: wrong-amount check kept conservative |
| Fonts bundled for offline use | Not done |
| India map by state, scam type filter, "similar scams in N states" | Done |
| Accessibility (text size, bold, contrast, motion), smaller default text | Done |
| App logo and launcher icon | Done |
| Security layer / MCP for incoming SMS | Designed only: `SECURITY_LAYER.md` |
| OCR circle-to-check | Designed only: `CIRCLE_TO_CHECK.md` |
| Hindi benefit text for schemes | Not done |
| Native review of the rarer languages | Not done |
| Scheme search by situation | Done: top-1 81.6% / top-3 97.4% on an unseen set of 38 queries |
| Receive a forwarded message from WhatsApp's share sheet | Done ("Share > Verity"), untested on a real phone |
| Voice input | Done, off by default, Settings switch. Phone's own recogniser is NOT Param 2, so ask the organisers; the novoice APK removes it |
| Screenshot / OCR input | Blocked for the same reason |

## B. Reference repos (32)

Covered = Verity does it. Partial = the core is there, a piece is missing. Not covered = outside what Verity is.

| Repo | What it does | Verdict | Why / what is left |
|---|---|---|---|
| Anuj-ml/Maun | Scam forward checker, scam vs genuine similarity, abstain, call ledger, warning-gap map | **Covered** (checker, abstain, ledger, cases map) | Warning-gap map (which languages lack a warning) not built |
| Davish-code/PF-Sathi | Red-flag rules, official-link check, EPFO helpdesk | **Partial** | Fraud rules and link check done. EPFO rule Q&A not built |
| AARAV-git/BahuBhasha-Claim-Match | Same claim across languages, digit/negation handling | **Covered** | 96 fact-checked fakes matched across languages |
| madhavzanwar/yojna-finder | Find schemes from a situation | **Covered** | 123 schemes with who/get/docs. Situation search done |
| AKYUSTU/...schemesetu | Farmer schemes with cited official links | **Covered** | Official link on each scheme |
| hetshah151/Embeddathon_Hackathon (YojanaSetu) | Scheme bridge in many languages | **Covered** | |
| kgt392/scholarshipsaathi | Scholarship discovery | **Partial** | Finder finds scholarships by situation; no income/caste/marks filters |
| nikhil49023/haqsetu | Rights, schemes, grievances | **Partial** | Schemes and grievance routing done. Legal-rights content not |
| VedantDevTech/ResolveX | Complaint routing | **Partial** | Routes to the right helpline. No tracking or accountability dashboard |
| 24f2006167/khetimitra | Question vs complaint, farm advisories | **Partial** | Question/complaint split done. Farm advisories not |
| null422303/param2-decide | Typed decisions from embeddings, no LLM | **Covered** | Verdict engine is the same idea with five outcomes and abstaining |
| RohitDakare/Embeddathon | Robustness to Hinglish and typos | **Partial** | Param 2 handles Hinglish in tests. No robustness suite |
| jemin-023/Embeddathon (Child-Safe Shield) | On-screen scam and bullying text, parental control | **Partial** | Scam text check yes. Screen reading and parental control no |
| samyama-ai/jansetu-graph | Superseded circulars, grievance graph | **Not covered** | Different data (circulars). Not a message-check task |
| soham7391/team_rocket (SamvadSetu) | Duplicate grievance grouping | **Not covered** | Needs a shared complaint store; Verity is private and per-phone |
| Nabhaan10/PolyDesk (Awaaz) | Municipal grievance dedup and router | **Not covered** | Same reason; needs staff side |
| Satpreet-Singh-Chadha/KrishiSignal | Cluster farmer concerns | **Not covered** | Needs aggregation across users |
| madhavzanwar/embeddathon (Kisan Sawal) | Past Kisan Call Centre answers | **Not covered** | Needs the KCC archive (45,000 records) |
| SahaSuman13/krishi-khoj | KCC search for advisors | **Not covered** | Same |
| MaitreyaShelare/callsense | Audit bank calls against RBI rules | **Not covered** | Bank tool, voice-bot transcripts. Out of scope |
| agarwal-tanmay-work/tulya | Compare notice translations point by point | **Not covered** | Different task; could be a later feature |
| chetanagarwal656-ux/antar | Same as Tulya | **Not covered** | Same |
| Sonaliparte/msme-tenderbridge | Match MSMEs to tenders | **Not covered** | Different audience and data |
| atharv51-creater/Saathi-Bharatgen | Help steps for people with disabilities | **Not covered** | Needs a checked content set |
| VivanJ10/ArogyaDisha | Health triage | **Not covered** | Medical advice; unsafe without clinician review. Health schemes are covered |
| narendrakaramangala/Setu | English-Kannada maths bridge | **Not covered** | Education content, unrelated |
| khantasmiya/Skill2Eaarn | Skill-to-gig matching | **Not covered** | Unrelated |
| Bharatgen-Tech/embeddathon-2026 | Organiser page (one HTML file) | n/a | Not a product |
| falgunimganatra-cmd/btf-embeddathon | README not found | **Unknown** | I could not read what it does |
| avyanshgoyal2315-rgb/haq | README not found | **Unknown** | Same |
| VipinT-ZYPH/BharatSetu | README not found | **Unknown** | Same |
| chaudharyammar134-alt/bharatgen | README is one word ("ALYKA") | **Unknown** | Same |

Tally: 6 covered, 7 partial, 14 not covered, 1 not a product, 4 unknown (32 total).
