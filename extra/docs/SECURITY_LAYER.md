# Verity as a security layer: reading SMS and other messages (design note, not built)

Goal: people connect Verity, allow it to look at incoming messages, and it warns them *before* they tap, instead of waiting for them to paste. This note says what is realistic, what is not, and what we would build first. Nothing here is in the submitted app yet.

## 1. Two different things people call "MCP"

| | What it is | Does it read SMS? |
|---|---|---|
| **MCP server** (Model Context Protocol) | A small server that exposes tools (for example `check_message(text)`) to AI assistants such as Claude Desktop or an IDE agent. The assistant calls the tool and gets Verity's verdict. | **No.** MCP carries tool calls between an assistant and a server. It has no access to a phone's messages. |
| **On-phone message intake** | Android components that hand message text to Verity: share sheet, notification listener, SMS permission. | Yes, with the user's permission. |

So "a security layer that detects SMS" is the second thing. The MCP server is a useful add-on for developers and assistants, not the layer itself.

## 2. On-phone intake options, best first

1. **Share sheet** (done). "Share → Verity" from WhatsApp or SMS. No permission, nothing automatic.
2. **Notification listener** (recommended next). The user grants *Notification access* once. Verity's `NotificationListenerService` sees the text of incoming SMS and WhatsApp notifications and, for a message that looks risky, posts its own warning ("Verity: this looks like a scam. Do not click."). Works for SMS and WhatsApp alike because both show notifications. Limits: WhatsApp truncates long previews, and group or muted chats may not notify.
3. **SMS permission** (`RECEIVE_SMS` / `READ_SMS`). Reads full SMS only. Google Play restricts these to default-SMS-app style uses, so it is fine for a sideloaded APK and hard for the Play Store. Does not cover WhatsApp.
4. **Accessibility service**. Rejected: it can read everything on screen, which is far more power than we need, and Play policy and user trust both treat it as high risk.
5. **Becoming the default SMS app**. Rejected: far too much to build and maintain.

## 3. Privacy design (what makes it acceptable)

- **Opt-in and off by default**, with its own switch in Settings, shown the same way as the voice switch.
- **Local pre-filter first.** `claims.dart` (no model) runs on the phone. Only a message with a risk sign (link, amount, OTP or fee ask, APK) or a scheme name is sent for embedding. Ordinary chat never leaves the phone.
- **Per-app allow-list**: SMS on, WhatsApp on, everything else off.
- **Nothing stored.** The verdict is shown and the text is dropped. Only the Param 2 embedding call happens, through the same proxy, and the proxy never logs message text.
- **Say it in the README's model-calls table**: row for "notification intake", Param 2 only, off by default.
- **No auto-actions.** It warns; it never deletes, blocks or replies.

## 4. How it would be built (about 1 to 2 days)

1. `NotificationService.kt` extends `NotificationListenerService`; filters by package (`com.google.android.apps.messaging`, `com.whatsapp`, and the OEM SMS apps) and passes `EXTRA_TEXT` / `EXTRA_BIG_TEXT` to Dart over the existing `in.verity/share` MethodChannel (new method `notification`).
2. Dart runs `claims.dart` first; if risky, `Checker.check` as now.
3. On `scam` or `distorted`, post a local notification in the user's language, with a "Check in Verity" action that opens the full result.
4. Settings: "Warn me about messages" switch, which sends the user to Android's *Notification access* screen to grant it; per-app toggles.
5. Tests: unit tests for the package filter and pre-filter; a replay test that feeds our `evaluation/sets` messages through the notification path.

## 5. The MCP server (optional, for assistants)

- A thin server exposing `check_message(text, language?)` and `find_schemes(need)`.
- The engine is Dart. Two honest options: (a) compile a small Dart command-line tool from the same `engine/` files and have a Python MCP server call it; (b) use the Dart team's `dart_mcp` package and write the server in Dart. We prefer (b): one codebase, no port.
- It calls the same hosted proxy for embeddings, so the key stays server-side.
- Use: "Claude, check this message for me" in any MCP-aware assistant. This is separate from, and not needed for, the phone layer.

## 6. Risks

- Scam text arrives in many forms (images, voice notes, links to pages). Notifications give text only; images need the OCR step in [CIRCLE_TO_CHECK.md](CIRCLE_TO_CHECK.md).
- A wrong "scam" warning on a real bank message erodes trust. Keep the wording as "looks like", keep the confidence rules in `verdict.dart`, and measure on the evaluation sets before enabling.
- Battery and OEM background limits (some Android skins kill listeners).
- Trust: a phone-wide reader must be explained plainly, in the user's language, before the permission screen.
