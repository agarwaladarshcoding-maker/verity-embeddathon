# Circle to Check: design note

Status: design only, nothing built. Written 17 Dec for a 9 pm IST deadline.
Facts marked "(verify)" came from memory or a thin search result and must be checked on pub.dev / the Android docs before we rely on them.

Goal: user sees a forward in WhatsApp (or any app), circles or selects it, Verity reads the text on the phone, and the existing engine says verified / distorted / scam-like / can't verify / grievance. OCR is only a new way to get a string into `AppState.runCheck(String)`. Nothing else in the engine changes.

## 0. What exists today

- `AndroidManifest.xml`: only `INTERNET`; one `ACTION_SEND` `text/plain` filter on `MainActivity`.
- `MainActivity.kt`: `MethodChannel("in.verity/share")`, method `initial` (cold start) and push `shared` (warm start, `onNewIntent`).
- `shell.dart` `_onShared(text)` switches to the Check tab and calls `CheckPageState.submit(text)`, which sets the text field and calls `send()` then `_run` then `AppState.runCheck`.
- `pubspec.yaml`: no image or OCR packages. Two flavors, `voice` and `novoice`; the submission build is `novoice`.
- Proxy takes max 2000 chars per message.

So the cheapest design reuses the same channel and the same `submit(text)` entry point.

## 1. Getting the screen content

| Option | How it works | Pros | Cons |
|---|---|---|---|
| (a) Share a screenshot to Verity | Add `ACTION_SEND` `image/*` filter. User takes a screenshot (or long-presses an image in WhatsApp, Share) and picks Verity. Kotlin copies the stream to a cache file and sends the path over the channel. | No special permission. Works on every Android version and every WhatsApp image forward. About 40 lines of Kotlin. The share sheet is already how users reach us. | Two steps (screenshot, then share). No gesture of its own, so crop must happen inside Verity (see b). |
| (b) In-app picker + crop (circle / lasso / box) | Open the picked or shared image full screen. User draws a loop or box around the message. We crop to the bounding box of the stroke and OCR that. | Pure Flutter, no permission (Android photo picker needs none). This is the "circle" part. Also fixes the UI-clutter problem (timestamps, names). | Still needs the image to arrive first, so it pairs with (a). |
| (c) Floating bubble + SYSTEM_ALERT_WINDOW + MediaProjection | Bubble over WhatsApp; tap, system asks screen-capture consent, we grab a frame, user circles it. | Closest to real Circle to Search. | Needs "draw over other apps" (manual settings trip), a foreground service with type `mediaProjection`, and on Android 14+ a consent dialog every capture session. Native overlay UI in Kotlin, not Flutter. Easily 1 to 2 days with device quirks. Play review is stricter on overlays. |
| (d) AccessibilityService reading on-screen text | Service reads the node tree of WhatsApp, no OCR needed (or `takeScreenshot` on API 30+). | Exact text, no OCR errors. | Highest privacy risk: sees every app, every screen, passwords. Play policy limits AccessibilityService to genuine accessibility uses; a scam checker risks rejection. Users are rightly scared of the permission, and our audience is the least able to judge it. Also many apps block it. Do not do this. |
| (e) Android's own Circle to Search / Assistant | Circle to Search is Google's feature, tied to the system assistant. I found no public API for a third party to plug into it or to receive its selection (verify against developer.android.com). The only supported third-party route is becoming the default digital assistant (`VoiceInteractionService`, receives screenshot and assist structure in `onHandleScreenshot`), which means the user must replace Google's assistant, and that turns Circle to Search off. | Would give the real gesture. | Wrong trade for a scam app: user loses Gemini / Circle to Search. Heavy native work. Not for this deadline. Google's new "Connected Apps / AppFunctions" path is a different thing (agents calling our functions), not screen selection. |
| (f) Quick Settings tile | `TileService` adds a tile; tap opens Verity. | Easy entry point, about 1 hour. | A tile cannot capture the screen by itself. It only launches Verity, so it still needs (a)/(b) or (c) behind it. Nice-to-have shortcut, not a solution. |

### Recommendation

- **Ship today: (a) + (b).** Share-sheet image, plus an in-app "Pick screenshot" button, then a lasso/box crop screen, OCR, an editable text preview, then the normal check. It is honest to describe as "screenshot, circle, check", not "live over any app".
- **Later (1 to 3 days): (f) tile and then (c) bubble.** (c) is the real "circle on the live screen" experience and is the right v2. Do (f) first because it is cheap and shortens the path to (a).
- **Never:** (d). **Not realistic:** (e).

Android 14+ note for (c): MediaProjection needs user consent per session and a foreground service of type `mediaProjection`; Android 15 also lets users share a single app window only. Plan for the consent prompt as part of the UX (verify exact behaviour on the demo phone's version).

## 2. OCR engine

### Does OCR count as a second AI model?

Literally, yes: it is a machine-learned model that runs in the product. The team has confirmed that OCR (reading text from the image) is allowed, but we should not rely on a hallway understanding. Recommendation:

1. Add a row 5 to the README "Every call the product makes to a model" table: *Where:* app, screenshot reading. *What is sent:* nothing, runs on the phone. *Model:* **Not Param 2.** On-device text recognition (ML Kit / Tesseract), converts image pixels to text. *When:* only if the user picks or shares a screenshot. *Logged:* not logged.
2. State in the README that OCR only reads pixels into characters; all understanding (scheme match, scam match, verdict) is still Param 2 plus rules.
3. Ask the organisers in writing today and keep the reply. Keep a `--dart-define=OCR=false` / separate flavor so we can drop it in one build if they say no (same trick as `novoice`).

### Scripts

ML Kit Text Recognition v2 supports exactly five scripts: Latin, Chinese, Devanagari, Japanese, Korean. Each is a separate model.

| Our language(s) | Script | ML Kit |
|---|---|---|
| English, Hinglish (Roman Hindi) | Latin | Yes (Latin model) |
| Hindi, Marathi, Nepali, Sanskrit, Konkani, Maithili, Dogri, Bodo | Devanagari | Yes (Devanagari model). Google lists Hindi, Marathi, Nepali, Sanskrit explicitly; the others use the same script, so expect it to work but test each (verify). |
| Bengali, Assamese (and Manipuri when written in Bengali script) | Bengali-Assamese | **No** |
| Tamil | Tamil | **No** |
| Telugu | Telugu | **No** |
| Gujarati | Gujarati | **No** |
| Kannada | Kannada | **No** |
| Malayalam | Malayalam | **No** |
| Odia | Odia | **No** |
| Punjabi | Gurmukhi | **No** |
| Urdu, Kashmiri and Sindhi in Perso-Arabic | Arabic | **No** |
| Santali (Ol Chiki), Manipuri (Meitei Mayek) | own scripts | **No** (and Tesseract has little or no data either) |

So ML Kit alone covers English, Hinglish and the Devanagari languages, which is the large majority of forwards but only about 10 of our 23 languages. Be explicit about this in the app and README.

### Packages

| Option | Package | Covers | Size / accuracy | Verdict |
|---|---|---|---|---|
| ML Kit v2, bundled | `google_mlkit_text_recognition` (latest I saw: 0.15.1; verify). Android needs the extra artifact `com.google.mlkit:text-recognition-devanagari:16.0.1` in `build.gradle` for Devanagari; Latin ships in the plugin default. Add `google_mlkit_commons` transitively. | Latin + Devanagari (we skip Chinese/Japanese/Korean) | Bundled models statically linked, work offline, no Play Services download. Roughly a few MB per script per ABI (my estimate, not verified: measure with `flutter build apk --split-per-abi` before and after). Very good on clean phone screenshots. | **Use now.** |
| Tesseract | `flutter_tesseract_ocr` 0.4.30 (verify; also `tesseract_ocr`). You put `.traineddata` files in assets (`tessdata_fast` or `tessdata_best` from the tesseract-ocr GitHub org). `ben, asm, tam, tel, guj, kan, mal, ori (Odia), pan, urd, hin, mar, nep, san, snd, eng` exist in tessdata; Kashmiri, Dogri, Maithili, Konkani, Bodo, Manipuri, Santali: check the repo list, I expect gaps. | Most of the missing scripts | `_fast` files are about 1 to 3 MB each, `_best` often 10+ MB each (verify per file). Native lib adds several MB per ABI. Slower than ML Kit (seconds per screenshot). Accuracy on rendered phone text is decent, worse on stylised or small text and on conjunct-heavy scripts. Plugin is thinly maintained. | **Later**, as an optional second engine for the 10+ uncovered scripts, behind a "Read other scripts" toggle and a download or flavor. |
| Cloud OCR (Google Vision, Azure, etc.) | none | all | Sends the user's screenshot to a third party. Breaks the privacy story and arguably the single-model rule. | **Reject.** |
| ML Kit unbundled (Play Services downloads model) | same package, different Gradle artifact | | Smaller APK but needs a first-use network download and Play Services. Flaky on the demo phone. | Not now. |

Do not use the old v1 ML Kit text API for new work.

APK size: Latin + Devanagari is probably the right ship set. Adding all five ML Kit scripts is wasteful. The current APK is large already because of vectors; measure the delta rather than trust any number here.

## 3. Privacy and permissions

- The screenshot is read on the phone. Pixels never leave the device and are not stored: we use a cache file, delete it after OCR (and on app start).
- The only thing that leaves the phone is the OCR'd text, embedded through the proxy (`POST /embed`, text only, max 2000 chars), exactly as for pasted text. The proxy logs counts, not messages. History stores check text locally as today.
- Permissions needed for (a)+(b): **none new.** `image_picker` uses the Android photo picker (no storage permission). Share-in needs only the manifest filter. Do not add `READ_MEDIA_IMAGES`. The `novoice` flavor stays with no microphone and still only `INTERNET`.
- Check the final manifest with `aapt dump permissions` after adding ML Kit, in case a library adds something.
- For (c) later: `SYSTEM_ALERT_WINDOW`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PROJECTION`, `POST_NOTIFICATIONS`. These need a clear in-app explanation and a README line.
- Disclose in app (Settings > About) and README: "Screenshots are read on your phone and deleted straight away. Only the text is sent for checking. Screenshots can contain other people's names and numbers: circle only the message."
- A shared screenshot may contain other people's private chat. Crop-before-OCR plus "only text inside your circle is read" is a privacy feature; say so. We still OCR only the cropped region, not the full image.
- Testing: only screenshots of our own sample messages from `evaluation/sets/`, never real chats.

## 4. App changes

### New / changed files

```
src/app/pubspec.yaml                              + google_mlkit_text_recognition, image_picker (verify versions; pin what resolves)
src/app/android/app/build.gradle*                 + implementation 'com.google.mlkit:text-recognition-devanagari:16.0.1'
src/app/android/app/src/main/AndroidManifest.xml  + second SEND filter, mimeType image/*
src/app/android/.../MainActivity.kt               image share handling
src/app/lib/ocr/ocr_service.dart                  new: crop + recognise + clean text
src/app/lib/screens/circle_page.dart              new: image + lasso/box + preview
src/app/lib/screens/shell.dart                    channel 'sharedImage' handler -> open CirclePage
src/app/lib/screens/check_page.dart               + "Screenshot" button next to paste / mic
src/app/lib/l10n/strings*.dart                    + ~8 new strings (English first; others fall back to English)
src/app/test/ocr_clean_test.dart                  new: text cleanup tests
evaluation/ocr/                                   new: screenshots + expected text + report script
```

### Manifest

```xml
<intent-filter>
  <action android:name="android.intent.action.SEND"/>
  <category android:name="android.intent.category.DEFAULT"/>
  <data android:mimeType="image/*"/>
</intent-filter>
```

### MethodChannel (same channel `in.verity/share`)

- Kotlin: if `action == ACTION_SEND && type startsWith "image/"`, read `EXTRA_STREAM` (a content URI), copy via `contentResolver.openInputStream` to `cacheDir/shared_<ts>.png`, then return or invoke `sharedImage` with the path. Handle both cold start (`initial` currently returns a String; add a second method `initialImage`, or return a map `{text, imagePath}`) and warm start (`onNewIntent`). Keep the existing text path untouched. Never read arbitrary paths; only the URI the intent granted. Catch `SecurityException` and send null.
- Dart (`shell.dart`): `_onSharedImage(path)` pushes `CirclePage(path)`.

### Where OCR text enters the engine

`CirclePage` returns a `String`; the caller does `checkKey.currentState?.submit(text)` (already exists: sets the field, calls `send()`, then `_run`, then `AppState.runCheck`). No change to `AppState`, `Checker`, `claims.dart`, `corpus.dart` or `verdict.dart`. History saves the OCR text like any message.

### UI flow

1. Entry: share from gallery/WhatsApp image or screenshot preview, or the new "Screenshot" button in the Check input row (opens `image_picker`).
2. `CirclePage`: image fitted to screen, hint "Draw a circle around the message". Gestures: freehand lasso (default) plus a draggable rectangle for users who prefer it. A "Whole picture" button skips selection. Implementation: `GestureDetector` collecting points into a `Path`, drawn by a `CustomPainter`; on release take `path.getBounds()` mapped back to image pixel coordinates, pad about 8 px, crop with `dart:ui` (`PictureRecorder`, `drawImageRect`), optionally paint outside the lasso white. Encode PNG to a temp file. No extra crop package needed.
3. OCR runs (spinner, under about 1 s for ML Kit on a cropped region).
4. Preview: editable text field with the recognised text and two buttons, "Check this" and "Try again". Editing is the safety net for misread digits and the amount. Default to showing the preview, not auto-submitting, because a misread number can flip a verdict.
5. "Check this" returns the text and goes through `submit()`, normal result card.

### OCR service behaviour (`ocr_service.dart`)

- Run Devanagari and Latin recognisers on the crop, pick the one with more recognised characters (or concatenate by block and dedupe). Do not run all five.
- Cleanup: join lines in reading order within blocks, drop obvious WhatsApp chrome (lone times like `10:42 am`, "Forwarded many times", "Forwarded", read ticks) with a small regex list; keep URLs and digits untouched.
- Normalise common currency misreads cautiously (e.g. `₹` read as `?`, `R`, `Rs`) only if the eval shows a pattern; claims already handles "Rs". Do not "fix" digits silently.
- Cap at 2000 chars (what the proxy accepts); tell the user "only the first part was checked" when truncated, and cut at a line break.

### Error states

| Case | Behaviour |
|---|---|
| OCR returns empty or under about 10 characters | "I could not read any text. Circle only the message, or paste it." Offer "Try again" and "Paste text". No verdict. |
| Script not covered (Tamil etc.) | Heuristic: low character yield, or text that is mostly Latin garbage / symbols from a clearly non-Latin image. Say plainly: "Verity cannot read this script from a picture yet. Please copy the message text and paste it." Never guess a verdict from junk. Once Tesseract lands, the same message is shown only for scripts still uncovered. |
| Mixed scripts (Hindi + English, Hinglish) | Use both recognisers, concatenate by reading order. Embedding handles mixed text; claims reads digits in any script. |
| Very long text | Truncate at 2000 chars at a line break; show notice. |
| Several messages in the circle | Warn if several timestamp patterns are found: "This looks like more than one message. Circle one at a time." Still allow checking. |
| Share intent with no stream / permission denied | Toast "Could not open that picture", return to Check tab. |
| Proxy down | Unchanged: engine falls back to "limited check" with the OCR text. |
| OCR throws / model not available | Catch, show "Reading pictures is not available on this phone", keep paste working. |

### Test plan

1. Unit tests: text cleanup (WhatsApp chrome removal, 2000 cap, line joining, `₹`/Rs forms) with fixed strings. `flutter test` must still pass the existing regression gate (the engine is not touched).
2. OCR mini-eval (`evaluation/ocr/`):
   - Take 30 to 40 messages from our own `evaluation/sets/` (scams, genuine, distorted; English, Hinglish, Hindi, Marathi, a few from uncovered scripts to measure the failure honestly).
   - Render each as a screenshot: a WhatsApp-style bubble drawn by a small HTML page or Flutter golden at phone width, light and dark theme, two font sizes. Also 5 real screenshots of those messages on a phone.
   - Run `OcrService` in an integration test or a debug screen on the phone; write results to CSV.
   - Metrics: character error rate vs the source text; amount/number exact-match rate (what matters most, e.g. `₹6,000`); URL exact-match rate; and the real target: verdict from OCR text equals verdict from the original text.
   - Report per language and per script, including "not supported" as its own row. Put the result in `evaluation/RESULTS.md` next to the text results, labelled clearly as our own synthetic screenshots.
3. Manual on the phone: share from WhatsApp image, share screenshot preview, picker, lasso a message among others, empty region, huge crop, airplane mode (OCR works, check falls back to "limited").
4. Check APK size delta and `aapt dump permissions` for both flavors.

## 5. Build plan

### Ship in about 2 hours (Latin + Devanagari only)

| Step | Time |
|---|---|
| Ask organisers about OCR, add README row 5 and disclosure text | 10 min |
| `pubspec` + gradle deps; confirm `flutter build apk --debug --flavor novoice` still builds | 15 min |
| Manifest filter + Kotlin image copy + channel (`initialImage`, `sharedImage`) | 25 min |
| `ocr_service.dart` (dual recogniser, cleanup, truncate) + unit tests | 25 min |
| `circle_page.dart` (lasso, box, crop, preview, error states) | 40 min |
| "Screenshot" button on Check page + wire to `submit()` | 10 min |
| Test on a real phone with 10 screenshots, fix the worst | 20 min |
| Mini-eval (can slip to after the deadline, the demo works without it) | 45 min |

That is about 2.5 h with the eval, 2 h without. If time is short, cut the box mode and the eval; keep the lasso, the preview and the "cannot read this script" message. Do not ship the feature without the preview step.

### Later

1. Tile (`TileService`) that opens Verity on the screenshot flow (1 h).
2. Tesseract as second engine for Bengali, Tamil, Telugu, Gujarati, Kannada, Malayalam, Odia, Punjabi, Urdu, with `tessdata_fast` only; measure size and speed; ship as separate flavor or on-demand asset (half a day, mostly size and accuracy testing).
3. Floating bubble with MediaProjection capture straight into `CirclePage` (1 to 2 days).
4. Native-speaker review of OCR output on rarer scripts; tune cleanup per script.

### Risks

- **Rule risk:** OCR counts as another model for a strict reading. Mitigate with README row, written confirmation, and an `OCR=false` build.
- **Coverage honesty:** only about 10 of 23 languages readable from pictures on day one. Say it in the app and README; do not imply all 23.
- **Misread numbers flip verdicts** (amount `6,000` read as `8,000`, `.in` vs `.ln` in links). Editable preview is the control; count amount accuracy in the eval.
- **Chat chrome pollution** (names, times, "Forwarded") can shift the embedding. Crop plus cleanup; measure.
- **APK size and build**: native libs per ABI, possible Gradle/ML Kit version friction with Flutter 3.41 and `minSdk`. Build early; fall back to debug APK for the demo.
- **Package versions unverified** here (ML Kit plugin 0.15.1, `flutter_tesseract_ocr` 0.4.30, `image_picker`). Pin whatever `flutter pub get` resolves and note it.
- **Demo expectation:** this is screenshot-based, not live overlay. Name it correctly in the pitch ("share a screenshot, circle the message") so judges do not expect Circle to Search.
- **Play policy / overlay and accessibility** only matter for the later options; (d) is excluded on purpose.
- **Privacy slip**: temp images left in cache. Delete after OCR and at launch; do not log paths or text.

Sources used: ML Kit text recognition v2 language and Android pages (developers.google.com/ml-kit/vision/text-recognition/v2), pub.dev `google_mlkit_text_recognition` changelog, pub.dev `flutter_tesseract_ocr`, Android Authority reporting that Circle to Search is tied to the default assistant.
