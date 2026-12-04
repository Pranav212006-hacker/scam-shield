# Scam Shield

An offline Android app that checks SMS and WhatsApp messages for scams, in **English, Hindi and Marathi**.

Paste a message → get **Scam / Suspicious / Safe**, the likely scam type, the red flags that triggered it, and what to do next. Nothing leaves the phone.

## Features

- **Offline AI model:** character n-gram TF-IDF + logistic regression (~390 KB), running on-device in Dart
- **Explainable:** rule-based red flags such as "asks for OTP", "suspicious link", "threatens to block your account", "new number trick"
- **12 scam types:** KYC/account block, UPI refund trick, OTP theft, fake job, lottery/gambling, fake app download, electricity disconnection, parcel/"digital arrest", instant loan, investment, family emergency
- **Hard negatives handled:** genuine OTPs, refunds, bank alerts, bill reminders, festival sales and official links (Play Store, gov.in, bank sites) are recognised as safe
- **Three languages:** English, हिंदी, मराठी interface, and messages in English, Hindi, Marathi and Hinglish

## How it works

1. **Dataset:** 7,960 messages:
   - 2,498 synthetic messages from 137 hand-written templates in English, Hindi, Marathi and Hinglish
   - 5,462 real SMS (628 smishing, 4,834 normal) from the Mendeley *SMS Phishing Dataset* (Mishra & Soni, 2022)
2. **Model:** trained in Python with scikit-learn, exported to `assets/model.json`, and re-implemented in Dart (verified to match scikit-learn within 0.00001)
3. **Verdict:** combines the model's scam probability with the number of strong red flags
4. **Build:** GitHub Actions builds the APK on every push

## Results

| Test set (never seen in training) | Synthetic-only model | Synthetic + real model |
|---|---|---|
| Real SMS (25% held out) | F1 0.30 | **F1 0.99** |
| Synthetic, unseen templates | F1 1.00 | F1 0.94 |

Adding real messages raised real-world F1 from 0.30 to 0.99. The real data is English only, so Hindi and Marathi still rely on synthetic data; real Indian-language messages are being collected.

## If you were scammed

Call **1930** (National Cybercrime Helpline) or report at **cybercrime.gov.in**.
