// Scam Shield: check SMS / WhatsApp messages for scams, offline.
// Tabs: Check • Live protection • Learn.   English • हिंदी • मराठी

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';

void main() => runApp(const ScamShieldApp());

// ---------------------------------------------------------------------------
// Bridge to the Android side (live protection, permissions, shared text)
// ---------------------------------------------------------------------------
class Native {
  static const _ch = MethodChannel('scam_shield/native');

  static Future<String?> takePendingText() async {
    try {
      return await _ch.invokeMethod<String>('takePendingText');
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> status() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('status');
      return m ?? <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<String?> ask(String method) async {
    try {
      return await _ch.invokeMethod<String>(method);
    } catch (_) {
      return null;
    }
  }

  static Future<void> run(String method, [Map<String, dynamic>? args]) async {
    try {
      await _ch.invokeMethod(method, args);
    } catch (_) {}
  }
}

// ---------------------------------------------------------------------------
// Text in three languages
// ---------------------------------------------------------------------------
const Map<String, Map<String, String>> kText = {
  'en': {
    'restricted': 'Android says "App was denied access"? Open app settings → ⋮ (top right) → Allow restricted settings, then try Step 1 again.',
    'open_settings': 'Open app settings',
    'sound_title': 'Scam alert',
    'sw_sound': 'Alarm sound for scams',
    'sw_sound_sub': 'A distinct sound + strong vibration, only for scam messages',
    'sw_repeat': 'Keep ringing until I check',
    'sw_repeat_sub': 'Sound repeats until you open or swipe away the alert',
    'test_alert': 'Test alert',
    'test_sent': 'Test alert sent: check your notifications',
    'test_blocked': 'Alerts are blocked: finish Step 2 first',
    'test_silent': 'Alert sent, but your phone is on silent / Do Not Disturb, so the alarm won\'t play',
    'title': 'Scam Shield',
    'tab_check': 'Check',
    'tab_live': 'Live',
    'tab_learn': 'Learn',
    'hint': 'Paste an SMS or WhatsApp message here…',
    'paste': 'Paste',
    'clear': 'Clear',
    'check': 'Check message',
    'examples': 'Try an example',
    'loading': 'Loading…',
    'offline': 'Works offline • nothing is uploaded',
    'share_tip': 'Tip: in WhatsApp or SMS, long-press a message → Share → Scam Shield.',
    'scam': 'SCAM',
    'suspicious': 'SUSPICIOUS',
    'safe': 'LOOKS SAFE',
    'confidence': 'Confidence',
    'type': 'Scam type',
    'why': 'Why',
    'todo': 'What to do',
    'noflags': 'No common scam signs found.',
    'secret': 'Asks you to share an OTP / PIN',
    'link': 'Contains a suspicious link',
    'download': 'Asks you to download / install an app from a link',
    'threat': 'Threatens to block, cut off or arrest',
    'urgent': 'Creates urgency ("immediately", "tonight")',
    'prize': 'Claims you won a prize or lottery',
    'toogood': 'Promises unrealistic money or returns',
    'money': 'Asks you to pay a fee or send money',
    'imperson': 'Pretends to be an officer / customer care',
    'callnow': 'Pushes you to call or WhatsApp a number',
    'newnumber': '"New number" / "don\'t call" trick',
    't_kyc': 'Fake KYC / bank account block',
    't_upi': 'UPI refund / collect request trick',
    't_job': 'Fake part-time job',
    't_lottery': 'Fake lottery / gambling / prize',
    't_app': 'Fake app download (malware risk)',
    't_electricity': 'Fake electricity disconnection',
    't_courier': 'Fake parcel / police / "digital arrest"',
    't_loan': 'Fake instant loan',
    't_invest': 'Fake investment / trading tips',
    't_family': 'Fake family emergency (new number)',
    't_otp': 'OTP theft',
    'do_scam1': 'Do not click links, reply, or call back.',
    'do_scam2': 'Never share OTP, PIN or card details with anyone.',
    'do_scam3': 'Lost money? Call 1930 immediately or report at cybercrime.gov.in',
    'do_sus1': 'Verify using the official app or the number on the official website.',
    'do_sus2': 'Do not pay or share details until you are sure.',
    'do_safe1': 'Looks normal. Still, never share OTP or PIN with anyone.',
    'call1930': 'Call 1930',
    'report_online': 'Report online',
    'live_title': 'Live protection',
    'live_on': 'ON: incoming messages are checked automatically',
    'live_off': 'OFF: finish the steps below to turn it on',
    'live_desc': 'When a message arrives in SMS, WhatsApp or Telegram, Scam Shield checks it on your phone. Scams get an alert, suspicious messages a silent notice, safe messages nothing.',
    'step_access': 'Step 1: Allow notification access',
    'step_access_sub': 'Lets Scam Shield read new message notifications from the apps below. Find "Scam Shield" in the list and turn it on.',
    'step_notif': 'Step 2: Allow alerts',
    'step_notif_sub': 'Lets Scam Shield show you a warning.',
    'allow': 'Allow',
    'done': 'Done',
    'sw_live': 'Live protection',
    'watch': 'Check messages from',
    'w_sms': 'SMS',
    'w_whatsapp': 'WhatsApp',
    'w_telegram': 'Telegram',
    'sw_sus': 'Notify for suspicious messages',
    'sw_sus_sub': 'Silent: no sound or pop-up',
    'stats': 'Since you turned it on',
    's_checked': 'checked',
    's_scams': 'scams',
    's_sus': 'suspicious',
    'reset': 'Reset',
    'privacy': 'Your privacy',
    'priv1': 'Messages are checked on your phone and forgotten immediately.',
    'priv2': 'Nothing is saved: only the three counts above.',
    'priv3': 'The app has no internet permission, so nothing can be uploaded.',
    'priv4': 'Only SMS, WhatsApp and Telegram are checked, and only the ones you turn on.',
    'learn_title': 'Common scams in India',
    'help_title': 'Lost money or got a scam message?',
    'help_sub': 'Act fast: report within the first hour gives the best chance of stopping the money.',
    'chakshu': 'Report number (Chakshu)',
    'how': 'How it works',
    'stay_safe': 'How to stay safe',
  },
  'hi': {
    'restricted': 'Android "App was denied access" दिखा रहा है? ऐप सेटिंग्स खोलें → ⋮ (ऊपर दाएं) → Allow restricted settings, फिर चरण 1 दोबारा करें।',
    'open_settings': 'ऐप सेटिंग्स खोलें',
    'sound_title': 'धोखाधड़ी अलर्ट',
    'sw_sound': 'धोखाधड़ी पर अलार्म आवाज़',
    'sw_sound_sub': 'अलग आवाज़ + तेज़ वाइब्रेशन, सिर्फ धोखाधड़ी मैसेज पर',
    'sw_repeat': 'देखने तक बजता रहे',
    'sw_repeat_sub': 'अलर्ट खोलने या हटाने तक आवाज़ दोहराती रहेगी',
    'test_alert': 'टेस्ट अलर्ट',
    'test_sent': 'टेस्ट अलर्ट भेजा: नोटिफिकेशन देखें',
    'test_blocked': 'अलर्ट बंद हैं: पहले चरण 2 पूरा करें',
    'test_silent': 'अलर्ट भेजा, पर फोन साइलेंट / डू नॉट डिस्टर्ब पर है, इसलिए अलार्म नहीं बजेगा',
    'title': 'स्कैम शील्ड',
    'tab_check': 'जांचें',
    'tab_live': 'लाइव',
    'tab_learn': 'जानें',
    'hint': 'यहाँ SMS या WhatsApp मैसेज पेस्ट करें…',
    'paste': 'पेस्ट',
    'clear': 'साफ़ करें',
    'check': 'मैसेज जांचें',
    'examples': 'उदाहरण आज़माएं',
    'loading': 'लोड हो रहा है…',
    'offline': 'बिना इंटरनेट काम करता है • कुछ भी अपलोड नहीं होता',
    'share_tip': 'टिप: WhatsApp या SMS में मैसेज दबाकर रखें → शेयर → स्कैम शील्ड।',
    'scam': 'धोखाधड़ी',
    'suspicious': 'संदिग्ध',
    'safe': 'सुरक्षित लगता है',
    'confidence': 'भरोसा',
    'type': 'धोखाधड़ी का प्रकार',
    'why': 'क्यों',
    'todo': 'क्या करें',
    'noflags': 'कोई आम धोखाधड़ी संकेत नहीं मिला।',
    'secret': 'OTP / PIN बताने को कहता है',
    'link': 'संदिग्ध लिंक है',
    'download': 'लिंक से ऐप डाउनलोड / इंस्टॉल करने को कहता है',
    'threat': 'खाता बंद, बिजली काटने या गिरफ्तारी की धमकी',
    'urgent': 'जल्दबाज़ी करवाता है ("तुरंत", "आज रात")',
    'prize': 'इनाम या लॉटरी जीतने का दावा',
    'toogood': 'अविश्वसनीय कमाई या रिटर्न का वादा',
    'money': 'फीस भरने या पैसे भेजने को कहता है',
    'imperson': 'अधिकारी / कस्टमर केयर होने का दिखावा',
    'callnow': 'किसी नंबर पर कॉल / WhatsApp करने का दबाव',
    'newnumber': '"नया नंबर" / "कॉल मत करना" वाली चाल',
    't_kyc': 'नकली KYC / खाता बंद',
    't_upi': 'UPI रिफंड / रिक्वेस्ट वाली चाल',
    't_job': 'नकली पार्ट-टाइम जॉब',
    't_lottery': 'नकली लॉटरी / जुआ / इनाम',
    't_app': 'नकली ऐप डाउनलोड (मैलवेयर का खतरा)',
    't_electricity': 'नकली बिजली कटौती',
    't_courier': 'नकली पार्सल / पुलिस / "डिजिटल अरेस्ट"',
    't_loan': 'नकली इंस्टेंट लोन',
    't_invest': 'नकली निवेश / ट्रेडिंग टिप्स',
    't_family': 'नकली पारिवारिक इमरजेंसी (नया नंबर)',
    't_otp': 'OTP चोरी',
    'do_scam1': 'लिंक पर क्लिक न करें, जवाब न दें, वापस कॉल न करें।',
    'do_scam2': 'OTP, PIN या कार्ड की जानकारी कभी किसी को न बताएं।',
    'do_scam3': 'पैसे गए? तुरंत 1930 पर कॉल करें या cybercrime.gov.in पर शिकायत करें',
    'do_sus1': 'आधिकारिक ऐप या आधिकारिक वेबसाइट के नंबर से जांच करें।',
    'do_sus2': 'पक्का होने तक पैसे न भेजें और जानकारी न दें।',
    'do_safe1': 'सामान्य लगता है। फिर भी OTP या PIN कभी किसी को न बताएं।',
    'call1930': '1930 पर कॉल करें',
    'report_online': 'ऑनलाइन शिकायत',
    'live_title': 'लाइव सुरक्षा',
    'live_on': 'चालू: आने वाले मैसेज अपने-आप जांचे जाते हैं',
    'live_off': 'बंद: चालू करने के लिए नीचे के चरण पूरे करें',
    'live_desc': 'SMS, WhatsApp या Telegram में मैसेज आते ही स्कैम शील्ड उसे आपके फोन पर ही जांचता है। धोखाधड़ी पर अलर्ट, संदिग्ध पर बिना आवाज़ सूचना, सुरक्षित पर कुछ नहीं।',
    'step_access': 'चरण 1: नोटिफिकेशन एक्सेस दें',
    'step_access_sub': 'इससे स्कैम शील्ड नीचे दिए ऐप्स के नए मैसेज नोटिफिकेशन पढ़ सकता है। सूची में "Scam Shield" ढूंढकर चालू करें।',
    'step_notif': 'चरण 2: अलर्ट की अनुमति दें',
    'step_notif_sub': 'इससे स्कैम शील्ड आपको चेतावनी दिखा सकता है।',
    'allow': 'अनुमति दें',
    'done': 'हो गया',
    'sw_live': 'लाइव सुरक्षा',
    'watch': 'इनके मैसेज जांचें',
    'w_sms': 'SMS',
    'w_whatsapp': 'WhatsApp',
    'w_telegram': 'Telegram',
    'sw_sus': 'संदिग्ध मैसेज की सूचना दें',
    'sw_sus_sub': 'बिना आवाज़: कोई पॉप-अप नहीं',
    'stats': 'चालू करने के बाद से',
    's_checked': 'जांचे',
    's_scams': 'धोखाधड़ी',
    's_sus': 'संदिग्ध',
    'reset': 'रीसेट',
    'privacy': 'आपकी गोपनीयता',
    'priv1': 'मैसेज आपके फोन पर ही जांचे जाते हैं और तुरंत भुला दिए जाते हैं।',
    'priv2': 'कुछ भी सेव नहीं होता: सिर्फ ऊपर की तीन गिनतियाँ।',
    'priv3': 'ऐप के पास इंटरनेट की अनुमति नहीं है, इसलिए कुछ भी अपलोड नहीं हो सकता।',
    'priv4': 'सिर्फ SMS, WhatsApp और Telegram जांचे जाते हैं, और सिर्फ वही जिन्हें आप चालू करें।',
    'learn_title': 'भारत में आम धोखाधड़ी',
    'help_title': 'पैसे गए या धोखाधड़ी का मैसेज आया?',
    'help_sub': 'जल्दी करें: पहले घंटे में शिकायत करने से पैसे रुकने की सबसे ज़्यादा संभावना होती है।',
    'chakshu': 'नंबर की शिकायत (चक्षु)',
    'how': 'यह कैसे होता है',
    'stay_safe': 'कैसे बचें',
  },
  'mr': {
    'restricted': 'Android "App was denied access" दाखवतोय? ॲप सेटिंग्ज उघडा → ⋮ (वर उजवीकडे) → Allow restricted settings, मग पायरी 1 पुन्हा करा.',
    'open_settings': 'ॲप सेटिंग्ज उघडा',
    'sound_title': 'फसवणूक अलर्ट',
    'sw_sound': 'फसवणुकीवर अलार्म आवाज',
    'sw_sound_sub': 'वेगळा आवाज + जोरदार व्हायब्रेशन, फक्त फसवणुकीच्या मेसेजवर',
    'sw_repeat': 'पाहीपर्यंत वाजत राहू दे',
    'sw_repeat_sub': 'अलर्ट उघडेपर्यंत किंवा काढेपर्यंत आवाज पुन्हा पुन्हा वाजेल',
    'test_alert': 'टेस्ट अलर्ट',
    'test_sent': 'टेस्ट अलर्ट पाठवला: नोटिफिकेशन पहा',
    'test_blocked': 'अलर्ट बंद आहेत: आधी पायरी 2 पूर्ण करा',
    'test_silent': 'अलर्ट पाठवला, पण फोन सायलेंट / डू नॉट डिस्टर्बवर आहे, त्यामुळे अलार्म वाजणार नाही',
    'title': 'स्कॅम शील्ड',
    'tab_check': 'तपासा',
    'tab_live': 'लाइव्ह',
    'tab_learn': 'शिका',
    'hint': 'इथे SMS किंवा WhatsApp मेसेज पेस्ट करा…',
    'paste': 'पेस्ट',
    'clear': 'साफ करा',
    'check': 'मेसेज तपासा',
    'examples': 'उदाहरण वापरून पहा',
    'loading': 'लोड होत आहे…',
    'offline': 'इंटरनेटशिवाय चालते • काहीही अपलोड होत नाही',
    'share_tip': 'टिप: WhatsApp किंवा SMS मध्ये मेसेज दाबून ठेवा → शेअर → स्कॅम शील्ड.',
    'scam': 'फसवणूक',
    'suspicious': 'संशयास्पद',
    'safe': 'सुरक्षित वाटते',
    'confidence': 'खात्री',
    'type': 'फसवणुकीचा प्रकार',
    'why': 'का',
    'todo': 'काय करावे',
    'noflags': 'फसवणुकीची नेहमीची चिन्हे आढळली नाहीत.',
    'secret': 'OTP / PIN सांगायला सांगतो',
    'link': 'संशयास्पद लिंक आहे',
    'download': 'लिंकवरून ॲप डाउनलोड / इंस्टॉल करायला सांगतो',
    'threat': 'खाते बंद, वीज कापणे किंवा अटकेची धमकी',
    'urgent': 'घाई करायला लावतो ("लगेच", "आज रात्री")',
    'prize': 'बक्षीस किंवा लॉटरी जिंकल्याचा दावा',
    'toogood': 'अवास्तव कमाई किंवा परताव्याचे आश्वासन',
    'money': 'फी भरायला किंवा पैसे पाठवायला सांगतो',
    'imperson': 'अधिकारी / कस्टमर केअर असल्याचे भासवतो',
    'callnow': 'एखाद्या नंबरवर कॉल / WhatsApp करायला दबाव',
    'newnumber': '"नवीन नंबर" / "कॉल करू नको" ही युक्ती',
    't_kyc': 'बनावट KYC / खाते बंद',
    't_upi': 'UPI रिफंड / रिक्वेस्टची युक्ती',
    't_job': 'बनावट पार्ट-टाइम नोकरी',
    't_lottery': 'बनावट लॉटरी / जुगार / बक्षीस',
    't_app': 'बनावट ॲप डाउनलोड (मालवेअरचा धोका)',
    't_electricity': 'बनावट वीज कपात',
    't_courier': 'बनावट पार्सल / पोलीस / "डिजिटल अरेस्ट"',
    't_loan': 'बनावट झटपट कर्ज',
    't_invest': 'बनावट गुंतवणूक / ट्रेडिंग टिप्स',
    't_family': 'बनावट कौटुंबिक आणीबाणी (नवीन नंबर)',
    't_otp': 'OTP चोरी',
    'do_scam1': 'लिंकवर क्लिक करू नका, उत्तर देऊ नका, परत कॉल करू नका.',
    'do_scam2': 'OTP, PIN किंवा कार्डची माहिती कधीही कोणालाही सांगू नका.',
    'do_scam3': 'पैसे गेले? लगेच 1930 वर कॉल करा किंवा cybercrime.gov.in वर तक्रार करा',
    'do_sus1': 'अधिकृत ॲप किंवा अधिकृत वेबसाइटवरील नंबरवरून खात्री करा.',
    'do_sus2': 'खात्री होईपर्यंत पैसे पाठवू नका आणि माहिती देऊ नका.',
    'do_safe1': 'सामान्य वाटते. तरीही OTP किंवा PIN कधीही कोणालाही सांगू नका.',
    'call1930': '1930 वर कॉल करा',
    'report_online': 'ऑनलाइन तक्रार',
    'live_title': 'लाइव्ह संरक्षण',
    'live_on': 'चालू: येणारे मेसेज आपोआप तपासले जातात',
    'live_off': 'बंद: चालू करण्यासाठी खालील पायऱ्या पूर्ण करा',
    'live_desc': 'SMS, WhatsApp किंवा Telegram मध्ये मेसेज येताच स्कॅम शील्ड तो तुमच्या फोनवरच तपासतो. फसवणुकीवर अलर्ट, संशयास्पदवर आवाजाशिवाय सूचना, सुरक्षितवर काहीच नाही.',
    'step_access': 'पायरी 1: नोटिफिकेशन ॲक्सेस द्या',
    'step_access_sub': 'यामुळे स्कॅम शील्ड खालील ॲप्सचे नवीन मेसेज नोटिफिकेशन वाचू शकतो. यादीत "Scam Shield" शोधून चालू करा.',
    'step_notif': 'पायरी 2: अलर्टची परवानगी द्या',
    'step_notif_sub': 'यामुळे स्कॅम शील्ड तुम्हाला इशारा दाखवू शकतो.',
    'allow': 'परवानगी द्या',
    'done': 'झाले',
    'sw_live': 'लाइव्ह संरक्षण',
    'watch': 'यांचे मेसेज तपासा',
    'w_sms': 'SMS',
    'w_whatsapp': 'WhatsApp',
    'w_telegram': 'Telegram',
    'sw_sus': 'संशयास्पद मेसेजची सूचना द्या',
    'sw_sus_sub': 'आवाजाशिवाय: पॉप-अप नाही',
    'stats': 'चालू केल्यापासून',
    's_checked': 'तपासले',
    's_scams': 'फसवणूक',
    's_sus': 'संशयास्पद',
    'reset': 'रीसेट',
    'privacy': 'तुमची गोपनीयता',
    'priv1': 'मेसेज तुमच्या फोनवरच तपासले जातात आणि लगेच विसरले जातात.',
    'priv2': 'काहीही सेव्ह होत नाही: फक्त वरील तीन आकडे.',
    'priv3': 'ॲपला इंटरनेटची परवानगी नाही, त्यामुळे काहीही अपलोड होऊ शकत नाही.',
    'priv4': 'फक्त SMS, WhatsApp आणि Telegram तपासले जातात, आणि फक्त तुम्ही चालू केलेलेच.',
    'learn_title': 'भारतातील सामान्य फसवणुकी',
    'help_title': 'पैसे गेले किंवा फसवणुकीचा मेसेज आला?',
    'help_sub': 'लवकर करा: पहिल्या तासात तक्रार केल्यास पैसे थांबण्याची सर्वाधिक शक्यता असते.',
    'chakshu': 'नंबरची तक्रार (चक्षू)',
    'how': 'हे कसे होते',
    'stay_safe': 'कसे वाचावे',
  },
};

/// Learn tab: how each scam works and how to stay safe. [how, safe] per language.
const Map<String, Map<String, List<String>>> kLearn = {
  'kyc': {
    'en': ['A message says your bank account or SIM will be blocked today unless you "update KYC" through a link.', 'Banks never ask for KYC through links. Update KYC only in the bank app or at the branch.'],
    'hi': ['मैसेज कहता है कि लिंक से "KYC अपडेट" न करने पर आज आपका बैंक खाता या SIM बंद हो जाएगा।', 'बैंक कभी लिंक से KYC नहीं मांगते। KYC सिर्फ बैंक ऐप या शाखा में अपडेट करें।'],
    'mr': ['मेसेज सांगतो की लिंकवरून "KYC अपडेट" न केल्यास आज तुमचे बँक खाते किंवा SIM बंद होईल.', 'बँका कधीही लिंकवरून KYC मागत नाहीत. KYC फक्त बँक ॲप किंवा शाखेत अपडेट करा.'],
  },
  'upi': {
    'en': ['Someone says they sent money by mistake, or that you have a refund, and asks you to approve a request or enter your UPI PIN.', 'You never need a PIN to RECEIVE money. Entering your PIN always sends money out.'],
    'hi': ['कोई कहता है कि गलती से पैसे भेज दिए या आपका रिफंड है, और रिक्वेस्ट अप्रूव करने या UPI PIN डालने को कहता है।', 'पैसे पाने के लिए कभी PIN नहीं चाहिए। PIN डालने से हमेशा पैसे जाते हैं।'],
    'mr': ['कोणी सांगतो की चुकून पैसे पाठवले किंवा तुमचा रिफंड आहे, आणि रिक्वेस्ट अप्रूव्ह करायला किंवा UPI PIN टाकायला सांगतो.', 'पैसे मिळवण्यासाठी कधीही PIN लागत नाही. PIN टाकल्यावर नेहमी पैसे जातात.'],
  },
  'otp': {
    'en': ['A caller or message pretends to be bank, delivery or customer care and asks for the OTP "to stop a transaction" or "by mistake".', 'An OTP is like your signature. Never tell it to anyone, even someone claiming to be from your bank.'],
    'hi': ['कोई कॉल या मैसेज बैंक, डिलीवरी या कस्टमर केयर बनकर "ट्रांजैक्शन रोकने" या "गलती से आया" कहकर OTP मांगता है।', 'OTP आपके हस्ताक्षर जैसा है। इसे किसी को न बताएं, चाहे वह खुद को बैंक का बताए।'],
    'mr': ['कोणी कॉल किंवा मेसेज बँक, डिलिव्हरी किंवा कस्टमर केअर बनून "व्यवहार थांबवण्यासाठी" किंवा "चुकून आला" म्हणून OTP मागतो.', 'OTP तुमच्या सहीसारखा आहे. तो कोणालाही सांगू नका, जरी कोणी बँकेचा असल्याचे सांगितले तरी.'],
  },
  'job': {
    'en': ['Easy money for liking videos or "tasks", or a job offer that needs a registration fee or deposit first.', 'Real employers never charge you to get a job. Never pay to receive an offer letter.'],
    'hi': ['वीडियो लाइक या "टास्क" से आसान कमाई, या ऐसा जॉब ऑफर जिसमें पहले रजिस्ट्रेशन फीस या डिपॉजिट देना हो।', 'असली कंपनियाँ नौकरी देने के पैसे नहीं लेतीं। ऑफर लेटर के लिए कभी पैसे न दें।'],
    'mr': ['व्हिडिओ लाईक किंवा "टास्क" करून सोपी कमाई, किंवा अशी नोकरीची ऑफर ज्यात आधी नोंदणी फी किंवा डिपॉझिट द्यावे लागते.', 'खऱ्या कंपन्या नोकरीसाठी पैसे घेत नाहीत. ऑफर लेटरसाठी कधीही पैसे देऊ नका.'],
  },
  'lottery': {
    'en': ['You "won" a lottery, KBC prize or casino bonus, but must pay a fee or install an app to claim it.', 'You cannot win a contest you never entered. Delete these messages.'],
    'hi': ['आपने लॉटरी, KBC इनाम या कैसीनो बोनस "जीता" है, पर लेने के लिए फीस देनी या ऐप इंस्टॉल करना होगा।', 'जिस प्रतियोगिता में आपने भाग नहीं लिया, उसमें आप जीत नहीं सकते। ऐसे मैसेज डिलीट करें।'],
    'mr': ['तुम्ही लॉटरी, KBC बक्षीस किंवा कॅसिनो बोनस "जिंकला" आहे, पण मिळवण्यासाठी फी भरावी किंवा ॲप इंस्टॉल करावे लागेल.', 'ज्या स्पर्धेत तुम्ही भाग घेतला नाही, त्यात तुम्ही जिंकू शकत नाही. असे मेसेज डिलीट करा.'],
  },
  'app': {
    'en': ['A link asks you to install an app or .apk file, often a fake bank, bill-payment or "support" app that steals your data.', 'Install apps only from the Google Play Store. Never install .apk files sent by message.'],
    'hi': ['लिंक से ऐप या .apk फाइल इंस्टॉल करने को कहा जाता है, अक्सर नकली बैंक, बिल या "सपोर्ट" ऐप जो आपका डेटा चुराता है।', 'ऐप सिर्फ Google Play Store से इंस्टॉल करें। मैसेज से आई .apk फाइल कभी इंस्टॉल न करें।'],
    'mr': ['लिंकवरून ॲप किंवा .apk फाइल इंस्टॉल करायला सांगितले जाते, बहुतेक बनावट बँक, बिल किंवा "सपोर्ट" ॲप जे तुमचा डेटा चोरते.', 'ॲप्स फक्त Google Play Store वरूनच इंस्टॉल करा. मेसेजमधून आलेली .apk फाइल कधीही इंस्टॉल करू नका.'],
  },
  'electricity': {
    'en': ['Your power will be cut "tonight" because a bill was not updated, so call this officer\'s number.', 'Electricity boards do not send personal mobile numbers. Check your bill only in the official app or website.'],
    'hi': ['बिल अपडेट न होने से "आज रात" बिजली कट जाएगी, इस अधिकारी के नंबर पर कॉल करें।', 'बिजली विभाग निजी मोबाइल नंबर नहीं भेजता। बिल सिर्फ आधिकारिक ऐप या वेबसाइट पर देखें।'],
    'mr': ['बिल अपडेट न झाल्याने "आज रात्री" वीज कापली जाईल, या अधिकाऱ्याच्या नंबरवर कॉल करा.', 'वीज मंडळ खासगी मोबाइल नंबर पाठवत नाही. बिल फक्त अधिकृत ॲप किंवा वेबसाइटवर तपासा.'],
  },
  'courier': {
    'en': ['A parcel in your name has "illegal items", or police/CBI call about a case, then demand money to avoid "digital arrest".', 'There is no such thing as digital arrest. Police never demand money on calls. Hang up and call 1930.'],
    'hi': ['आपके नाम के पार्सल में "अवैध सामान" है या पुलिस/CBI केस के बारे में कॉल करती है, फिर "डिजिटल अरेस्ट" से बचने के पैसे मांगती है।', 'डिजिटल अरेस्ट जैसी कोई चीज़ नहीं होती। पुलिस कॉल पर पैसे नहीं मांगती। फोन काटें और 1930 पर कॉल करें।'],
    'mr': ['तुमच्या नावाच्या पार्सलमध्ये "बेकायदेशीर वस्तू" आहेत किंवा पोलीस/CBI केसबद्दल कॉल करतात, मग "डिजिटल अरेस्ट" टाळण्यासाठी पैसे मागतात.', 'डिजिटल अरेस्ट असे काहीच नसते. पोलीस कॉलवर पैसे मागत नाहीत. फोन ठेवा आणि 1930 वर कॉल करा.'],
  },
  'loan': {
    'en': ['Instant loan with no documents or CIBIL check, through an unknown app that later harasses and blackmails you.', 'Borrow only from RBI-registered banks and NBFCs. Avoid loan apps sent by SMS.'],
    'hi': ['बिना डॉक्यूमेंट या CIBIL के इंस्टेंट लोन, किसी अनजान ऐप से जो बाद में परेशान और ब्लैकमेल करता है।', 'सिर्फ RBI से रजिस्टर्ड बैंक और NBFC से लोन लें। SMS से आए लोन ऐप से बचें।'],
    'mr': ['कागदपत्रे किंवा CIBIL शिवाय झटपट कर्ज, एखाद्या अनोळखी ॲपमधून जे नंतर त्रास देते आणि ब्लॅकमेल करते.', 'फक्त RBI नोंदणीकृत बँका आणि NBFC कडूनच कर्ज घ्या. SMS मधून आलेले कर्ज ॲप टाळा.'],
  },
  'invest': {
    'en': ['A WhatsApp or Telegram "VIP group" promises guaranteed 200–500% returns on stocks or crypto.', 'Guaranteed high returns do not exist. Invest only through SEBI-registered brokers.'],
    'hi': ['WhatsApp या Telegram "VIP ग्रुप" शेयर या क्रिप्टो में 200–500% गारंटीड रिटर्न का वादा करता है।', 'गारंटीड ऊँचा रिटर्न नहीं होता। सिर्फ SEBI से रजिस्टर्ड ब्रोकर से निवेश करें।'],
    'mr': ['WhatsApp किंवा Telegram "VIP ग्रुप" शेअर किंवा क्रिप्टोमध्ये 200–500% हमखास परताव्याचे आश्वासन देतो.', 'हमखास जास्त परतावा अस्तित्वात नसतो. फक्त SEBI नोंदणीकृत ब्रोकरमार्फतच गुंतवणूक करा.'],
  },
  'family': {
    'en': ['"Hi Mom, my phone broke, this is my new number, send money urgently, don\'t call."', 'Call your family member on their OLD number before sending anything.'],
    'hi': ['"मम्मी, मेरा फोन टूट गया, ये नया नंबर है, तुरंत पैसे भेजो, कॉल मत करना।"', 'कुछ भी भेजने से पहले अपने परिवार के सदस्य को उनके पुराने नंबर पर कॉल करें।'],
    'mr': ['"आई, माझा फोन तुटला, हा नवीन नंबर आहे, लगेच पैसे पाठव, कॉल करू नको."', 'काहीही पाठवण्याआधी कुटुंबातील व्यक्तीला त्यांच्या जुन्या नंबरवर कॉल करा.'],
  },
};

const List<String> kExamples = [
  'Dear Customer, your SBI account will be BLOCKED today due to incomplete KYC. Update now: http://sbi-kyc-update.top/verify',
  'आई माझा फोन खराब झाला, हा माझा नवीन नंबर आहे. हॉस्पिटलसाठी लगेच ₹5,000 पाठव, आत्ता कॉल करू नकोस.',
  'बधाई हो! आपके नंबर ने KBC लकी ड्रॉ में ₹25 लाख जीते हैं। इनाम पाने के लिए ₹2,999 फीस भरें। कॉल करें 9876543210',
  '482913 is your OTP to log in to Swiggy. Do not share this OTP with anyone.',
  'Rahul kal college aa raha hai kya? Practical 11 baje hai',
];

typedef Tr = String Function(String key);

class ScamShieldApp extends StatelessWidget {
  const ScamShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scam Shield',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const RootPage(),
    );
  }
}

// ---------------------------------------------------------------------------
// Root: language, tabs, incoming shared text
// ---------------------------------------------------------------------------
class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> with WidgetsBindingObserver {
  String _lang = 'en';
  int _tab = 0;
  ScamModel? _model;
  String? _error;
  final _checkKey = GlobalKey<CheckTabState>();
  final _liveRefresh = ValueNotifier<int>(0);

  String t(String key) => kText[_lang]![key] ?? kText['en']![key] ?? key;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    Native.run('setLang', {'lang': _lang});
    try {
      final m = await ScamModel.load();
      if (!mounted) return;
      setState(() => _model = m);
      _takeShared();
    } catch (e) {
      if (mounted) setState(() => _error = 'Model failed to load: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _liveRefresh.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _takeShared();
      _liveRefresh.value++;
    }
  }

  /// A message shared to the app, selected in another app, or opened from an alert.
  Future<void> _takeShared() async {
    if (_model == null) return;
    final text = await Native.takePendingText();
    if (text == null || text.trim().isEmpty) return;
    setState(() => _tab = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkKey.currentState?.checkText(text);
    });
  }

  void _setLang(String l) {
    setState(() => _lang = l);
    Native.run('setLang', {'lang': l});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t('title')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: const [
                ButtonSegment(value: 'en', label: Text('EN')),
                ButtonSegment(value: 'hi', label: Text('हि')),
                ButtonSegment(value: 'mr', label: Text('म')),
              ],
              selected: {_lang},
              onSelectionChanged: (s) => _setLang(s.first),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            CheckTab(key: _checkKey, model: _model, error: _error, t: t),
            LiveTab(t: t, refresh: _liveRefresh),
            LearnTab(t: t, lang: _lang),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 1) _liveRefresh.value++;
        },
        destinations: [
          NavigationDestination(icon: const Icon(Icons.search), label: t('tab_check')),
          NavigationDestination(icon: const Icon(Icons.shield_outlined), label: t('tab_live')),
          NavigationDestination(icon: const Icon(Icons.menu_book_outlined), label: t('tab_learn')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 1: check a message
// ---------------------------------------------------------------------------
class CheckTab extends StatefulWidget {
  final ScamModel? model;
  final String? error;
  final Tr t;
  const CheckTab({super.key, required this.model, required this.error, required this.t});

  @override
  State<CheckTab> createState() => CheckTabState();
}

class CheckTabState extends State<CheckTab> {
  final _controller = TextEditingController();
  Analysis? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Fill the box with [text] and check it right away.
  void checkText(String text) {
    _controller.text = text;
    _check();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      setState(() {
        _controller.text = data!.text!;
        _result = null;
      });
    }
  }

  void _check() {
    final m = widget.model;
    final text = _controller.text.trim();
    if (m == null || text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _result = analyze(m, text));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final small = Theme.of(context).textTheme.bodySmall;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.error != null) Text(widget.error!, style: const TextStyle(color: Colors.red)),
        Row(
          children: [
            const Icon(Icons.shield_outlined, size: 16),
            const SizedBox(width: 6),
            Expanded(child: Text(widget.model == null ? t('loading') : t('offline'), style: small)),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          minLines: 5,
          maxLines: 10,
          onChanged: (_) {
            if (_result != null) setState(() => _result = null);
          },
          decoration: InputDecoration(hintText: t('hint'), border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _paste,
              icon: const Icon(Icons.content_paste),
              label: Text(t('paste')),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => setState(() {
                _controller.clear();
                _result = null;
              }),
              child: Text(t('clear')),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: widget.model == null ? null : _check,
              icon: const Icon(Icons.search),
              label: Text(t('check')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_result != null) ResultCard(result: _result!, t: t),
        if (_result == null) ...[
          Text(t('share_tip'), style: small),
          const SizedBox(height: 12),
          Text(t('examples'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          for (final ex in kExamples)
            Card(
              child: ListTile(
                dense: true,
                title: Text(ex, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => setState(() {
                  _controller.text = ex;
                  _result = null;
                }),
              ),
            ),
        ],
      ],
    );
  }
}

class ResultCard extends StatelessWidget {
  final Analysis result;
  final Tr t;
  const ResultCard({super.key, required this.result, required this.t});

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon, String label, double conf) = switch (result.verdict) {
      Verdict.scam => (Colors.red.shade700, Icons.dangerous, t('scam'), result.scamProb),
      Verdict.suspicious => (Colors.orange.shade800, Icons.warning_amber_rounded, t('suspicious'), result.scamProb),
      Verdict.safe => (Colors.green.shade700, Icons.verified_user, t('safe'), 1 - result.scamProb),
    };
    final todo = switch (result.verdict) {
      Verdict.scam => ['do_scam1', 'do_scam2', 'do_scam3'],
      Verdict.suspicious => ['do_sus1', 'do_sus2', 'do_scam2'],
      Verdict.safe => ['do_safe1'],
    };
    final textTheme = Theme.of(context).textTheme;

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style: textTheme.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold)),
                ),
                Text('${t('confidence')}\n${(conf * 100).round()}%',
                    textAlign: TextAlign.right, style: textTheme.bodySmall),
              ],
            ),
            if (result.type != null) ...[
              const SizedBox(height: 10),
              Text('${t('type')}: ${t('t_${result.type}')}', style: textTheme.titleSmall),
            ],
            const SizedBox(height: 12),
            Text(t('why'), style: textTheme.titleSmall),
            const SizedBox(height: 4),
            if (result.flags.isEmpty)
              Text('• ${t('noflags')}')
            else
              for (final f in result.flags)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.flag, size: 16, color: color),
                      const SizedBox(width: 6),
                      Expanded(child: Text(t(f))),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            Text(t('todo'), style: textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final d in todo) Text('• ${t(d)}'),
            if (result.verdict != Verdict.safe) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Native.run('dial', {'number': '1930'}),
                    icon: const Icon(Icons.call),
                    label: Text(t('call1930')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Native.run('openUrl', {'url': 'https://cybercrime.gov.in'}),
                    icon: const Icon(Icons.report_outlined),
                    label: Text(t('report_online')),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 2: live protection
// ---------------------------------------------------------------------------
class LiveTab extends StatefulWidget {
  final Tr t;
  final ValueNotifier<int> refresh;
  const LiveTab({super.key, required this.t, required this.refresh});

  @override
  State<LiveTab> createState() => _LiveTabState();
}

class _LiveTabState extends State<LiveTab> {
  Map<String, dynamic> _s = {};

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final s = await Native.status();
    if (mounted) setState(() => _s = s);
  }

  bool _b(String k, [bool d = false]) => (_s[k] as bool?) ?? d;
  int _i(String k) => (_s[k] as int?) ?? 0;

  Future<void> _set(String key, bool value) async {
    setState(() => _s = {..._s, key: value});
    await Native.run('setBool', {'key': key, 'value': value});
  }

  Future<void> _testAlert() async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await Native.ask('testAlert');
    messenger.showSnackBar(
      SnackBar(content: Text(widget.t(switch (ok) {
        'blocked' => 'test_blocked',
        'silent' => 'test_silent',
        _ => 'test_sent',
      }))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final tt = Theme.of(context).textTheme;
    final access = _b('listener');
    final alerts = _b('notifications', true);
    final live = _b('live_enabled', true);
    final on = access && alerts && live;
    final needsAlertStep = ((_s['sdk'] as int?) ?? 0) >= 33;

    Widget step(String title, String sub, bool done, VoidCallback onAllow) => Card(
          child: ListTile(
            leading: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? Colors.green : null),
            title: Text(title),
            subtitle: Text(sub),
            isThreeLine: true,
            trailing: done
                ? Text(t('done'), style: const TextStyle(color: Colors.green))
                : FilledButton(onPressed: onAllow, child: Text(t('allow'))),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: on ? Colors.green.shade50 : Colors.grey.shade100,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(on ? Icons.shield : Icons.shield_outlined,
                    size: 40, color: on ? Colors.green.shade700 : Colors.grey),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('live_title'), style: tt.titleMedium),
                      Text(on ? t('live_on') : t('live_off')),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(t('live_desc'), style: tt.bodySmall),
        const SizedBox(height: 8),
        step(t('step_access'), t('step_access_sub'), access, () => Native.run('openListenerSettings')),
        if (!access)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('restricted'), style: tt.bodySmall),
                TextButton.icon(
                  onPressed: () => Native.run('openAppSettings'),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: Text(t('open_settings')),
                ),
              ],
            ),
          ),
        if (needsAlertStep)
          step(t('step_notif'), t('step_notif_sub'), alerts, () async {
            await Native.run('requestNotifications');
            await Future<void>.delayed(const Duration(seconds: 1));
            _load();
          }),
        SwitchListTile(
          title: Text(t('sw_live')),
          value: live,
          onChanged: (v) => _set('live_enabled', v),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 8),
          child: Text(t('watch'), style: tt.titleSmall),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.sms_outlined),
          title: Text(t('w_sms')),
          value: _b('watch_sms', true),
          onChanged: live ? (v) => _set('watch_sms', v) : null,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.chat_outlined),
          title: Text(t('w_whatsapp')),
          value: _b('watch_whatsapp', true),
          onChanged: live ? (v) => _set('watch_whatsapp', v) : null,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.send_outlined),
          title: Text(t('w_telegram')),
          value: _b('watch_telegram', true),
          onChanged: live ? (v) => _set('watch_telegram', v) : null,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 8),
          child: Text(t('sound_title'), style: tt.titleSmall),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.campaign_outlined),
          title: Text(t('sw_sound')),
          subtitle: Text(t('sw_sound_sub')),
          value: _b('scam_sound', true),
          onChanged: live ? (v) => _set('scam_sound', v) : null,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.repeat),
          title: Text(t('sw_repeat')),
          subtitle: Text(t('sw_repeat_sub')),
          value: _b('scam_repeat', false),
          onChanged: live && _b('scam_sound', true) ? (v) => _set('scam_repeat', v) : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _testAlert,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(t('test_alert')),
            ),
          ),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.notifications_paused_outlined),
          title: Text(t('sw_sus')),
          subtitle: Text(t('sw_sus_sub')),
          value: _b('alert_suspicious', true),
          onChanged: live ? (v) => _set('alert_suspicious', v) : null,
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(t('stats'), style: tt.titleSmall)),
                    TextButton(
                      onPressed: () async {
                        await Native.run('resetStats');
                        _load();
                      },
                      child: Text(t('reset')),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat(_i('checked'), t('s_checked'), Colors.indigo),
                    _Stat(_i('scams'), t('s_scams'), Colors.red.shade700),
                    _Stat(_i('suspicious'), t('s_sus'), Colors.orange.shade800),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.lock_outline, size: 18),
                  const SizedBox(width: 6),
                  Text(t('privacy'), style: tt.titleSmall),
                ]),
                const SizedBox(height: 6),
                for (final k in ['priv1', 'priv2', 'priv3', 'priv4'])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('• ${t(k)}'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final int value;
  final String label;
  final Color color;
  const _Stat(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$value',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color, fontWeight: FontWeight.bold)),
        Text(label),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Tab 3: learn about scams + help
// ---------------------------------------------------------------------------
class LearnTab extends StatelessWidget {
  final Tr t;
  final String lang;
  const LearnTab({super.key, required this.t, required this.lang});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.red.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('help_title'), style: tt.titleMedium),
                const SizedBox(height: 4),
                Text(t('help_sub'), style: tt.bodySmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilledButton.icon(
                      onPressed: () => Native.run('dial', {'number': '1930'}),
                      icon: const Icon(Icons.call),
                      label: Text(t('call1930')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Native.run('openUrl', {'url': 'https://cybercrime.gov.in'}),
                      icon: const Icon(Icons.report_outlined),
                      label: Text(t('report_online')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Native.run('openUrl', {'url': 'https://sancharsaathi.gov.in'}),
                      icon: const Icon(Icons.phone_disabled_outlined),
                      label: Text(t('chakshu')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(t('learn_title'), style: tt.titleMedium),
        const SizedBox(height: 6),
        for (final e in kLearn.entries)
          Card(
            child: ExpansionTile(
              title: Text(t('t_${e.key}')),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('how'), style: tt.titleSmall),
                const SizedBox(height: 2),
                Text((e.value[lang] ?? e.value['en']!)[0]),
                const SizedBox(height: 8),
                Text(t('stay_safe'), style: tt.titleSmall),
                const SizedBox(height: 2),
                Text((e.value[lang] ?? e.value['en']!)[1]),
              ],
            ),
          ),
      ],
    );
  }
}
