# Scam Shield

An offline Android app that checks SMS and WhatsApp messages for scams, in **English, Hindi and Marathi**.

Paste a message → get **Scam / Suspicious / Safe**, the likely scam type, the red flags that triggered it, and what to do next. Nothing leaves the phone.

## Features

- **Offline AI model:** character n-gram TF-IDF + logistic regression (268 KB), running on-device in Dart
- **Explainable:** rule-based red flags such as "asks for OTP", "suspicious link", "threatens to block your account", "new number trick"
- **10 scam types:** KYC/account block, UPI refund trick, OTP theft, fake job, lottery, electricity disconnection, parcel/"digital arrest", instant loan, investment, family emergency
- **Hard negatives handled:** genuine OTPs, refunds, bank alerts and bill reminders are recognised as safe
- **Three languages:** English, हिंदी, मराठी interface, and messages in English, Hindi, Marathi and Hinglish

## How it works

1. **Dataset:** 1,903 synthetic messages (966 scam, 937 safe) generated from 100 hand-written templates in 4 languages
2. **Model:** trained in Python with scikit-learn, exported to `assets/model.json`, and re-implemented in Dart (verified to match scikit-learn within 0.00001)
3. **Verdict:** combines the model's scam probability with the number of strong red flags
4. **Build:** GitHub Actions builds the APK on every push

Held-out accuracy (templates never seen in training): mean F1 0.95. The training data is synthetic, so real-world accuracy will be lower; real messages are being collected for testing.

## If you were scammed

Call **1930** (National Cybercrime Helpline) or report at **cybercrime.gov.in**.
