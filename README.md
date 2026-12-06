# Scam Shield

An offline Android app that protects you from scam **messages and calls**, in **English, Hindi and Marathi**.

Paste or share a message → get **Scam / Suspicious / Safe**, the likely scam type, the red flags that triggered it, and what to do next. With **Live protection** on, new SMS, WhatsApp and Telegram messages are checked automatically the moment they arrive. Nothing leaves the phone.

**Download the Android app:** https://github.com/Pranav212006-hacker/scam-shield/releases/latest/download/scam-shield.apk (install steps on the demo page)

**Try it in your browser:** https://pranav212006-hacker.github.io/scam-shield/ (web demo with the same model and rules; paste any message)

## Screenshots

| Scam message caught live | Scam call warning (WhatsApp video) |
|---|---|
| <img src="docs/screenshots/whatsapp_scam_alert.jpg" width="300"> | <img src="docs/screenshots/whatsapp_call_warning.jpg" width="300"> |

| Check a message | Protection & stats | Learn & get help |
|---|---|---|
| <img src="docs/screenshots/check_result.jpg" width="220"> | <img src="docs/screenshots/protect_stats.jpg" width="220"> | <img src="docs/screenshots/learn.jpg" width="220"> |

## Features

- **Live protection (real time):** when a message arrives, it is checked in the background in milliseconds
  - Scam → a heads-up warning with its own alarm sound and strong vibration (optionally keeps ringing until you check)
  - Suspicious → a silent notification (no sound, no pop-up; can be turned off)
  - Safe → nothing, so you are never disturbed
  - Tap the alert to see the full explanation
  - Choose which apps to watch: SMS, WhatsApp, Telegram
- **Test alert button:** hear and see a sample scam warning anytime
- **Call protection:** calls from numbers not in your contacts are checked before the phone rings
  - Warns about numbers that sent you a scam message, international numbers often used for scams, and unusual numbers
  - Optional: silence high-risk calls; numbers you block are rejected
  - "Block" and "Report (Chakshu)" buttons right on the warning
  - Warns about WhatsApp video calls from unknown numbers (the "digital arrest" trick)
  - Never blocks or tags 1600 (banks, government) or 140 (promotional) numbers, as per TRAI rules
- **Welcome screen:** explains why and how to use the app on first launch
- **Light and dark mode**, remembers your language
- **Share to check:** long-press any message → Share → Scam Shield, or select text → Scam Shield
- **One-tap help:** call 1930 or report on cybercrime.gov.in straight from a result
- **Learn tab:** how 11 common Indian scams work and how to stay safe, in all three languages
- **Offline AI model:** character n-gram TF-IDF + logistic regression (~390 KB), trained on 10,556 messages and running on-device in Dart
- **Explainable:** rule-based red flags such as "asks for OTP", "asks for bank / card details", "suspicious link", "threatens to block your account", "new number trick"
- **13 scam types:** bank / card details theft, KYC/account block, UPI refund trick, OTP theft, fake job, lottery/gambling, fake app download, electricity disconnection, parcel/"digital arrest", instant loan, investment, family emergency
- **Hard negatives handled:** genuine OTPs, refunds, bank alerts, bill reminders, festival sales and official links (Play Store, gov.in, bank sites) are recognised as safe
- **Three languages:** English, हिंदी, मराठी interface, and messages in English, Hindi, Marathi and Hinglish

## Privacy

- Messages are read only from the notifications of the apps you turn on, checked in memory, and forgotten
- No message text is ever saved: only counters (checked / scams / suspicious / risky calls) and your switch settings
- The app has **no internet permission** (it is removed in the build), so it cannot upload anything
- Call protection reads only the caller's number, never call audio; numbers are remembered only as one-way hashes
- Live protection needs Android's *Notification access*, which you grant and can revoke at any time

## How it works

1. **Dataset:** 10,556 messages, 65% of them real ([details](data/DATASET.md))
   - 6,831 real SMS from two published research datasets (Mendeley 2022, IEEE S&P 2024)
   - 3,725 synthetic messages in English, Hindi, Marathi and Hinglish covering 12 Indian scam types
2. **Model:** trained in Python with scikit-learn (`data/train_model.py`), exported to `assets/model.json`, and re-implemented in Dart (verified to match scikit-learn within 0.000001)
3. **Verdict:** combines the model's scam probability with rule-based red flags. A message is only called SCAM if it also asks for something risky (a link, OTP, call, prize claim…), which prevents false alarms on genuine receipts and alerts
4. **Live protection:** an Android `NotificationListenerService` (Kotlin) picks up new message notifications and runs the same model in Kotlin. `android/ScamCore.kt` is generated from `lib/engine.dart` (`data/gen_kotlin_engine.py`) and gives identical verdicts on 2,005 test messages
5. **Call protection:** an Android `CallScreeningService` (`android/CallScreener.kt`, rules in `CallGuard.kt`) runs once you choose Scam Shield as your caller ID & spam app
6. **Build:** GitHub Actions builds the APK on every push, signed with your own key (GitHub secrets)

## Results

| Test (data never seen in training) | Result |
|---|---|
| Real SMS, 25% held out | **F1 0.99** (accuracy 99.4%) |
| Synthetic messages from unseen templates | F1 0.97 (Hindi, Marathi, Hinglish: 100% accuracy) |
| A whole real scam source left out of training | 73.5% of its scams still caught |

## Install notes (sideloaded APK)

Because the app asks for notification access, Google Play Protect blocks sideloaded installs in India. Turn off "Scan apps with Play Protect" while installing, then turn it back on. After installing, allow *restricted settings* (Settings → Apps → Scam Shield → ⋮) before granting notification access.

## If you were scammed

Call **1930** (National Cybercrime Helpline) or report at **cybercrime.gov.in**.
