// Scam Shield: check SMS / WhatsApp messages for scams, offline.
// English • हिंदी • मराठी

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';

void main() => runApp(const ScamShieldApp());

// ---------------------------------------------------------------------------
// Text in three languages
// ---------------------------------------------------------------------------
const Map<String, Map<String, String>> kText = {
  'en': {
    'title': 'Scam Shield',
    'hint': 'Paste an SMS or WhatsApp message here…',
    'paste': 'Paste',
    'clear': 'Clear',
    'check': 'Check message',
    'examples': 'Try an example',
    'loading': 'Loading…',
    'offline': 'Works offline • nothing is uploaded',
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
    'threat': 'Threatens to block, cut off or arrest',
    'urgent': 'Creates urgency ("immediately", "tonight")',
    'prize': 'Claims you won a prize or lottery',
    'toogood': 'Promises unrealistic money or returns',
    'money': 'Asks you to pay a fee or send money',
    'imperson': 'Pretends to be an officer / customer care',
    'callnow': 'Pushes you to call or WhatsApp a number',
    'newnumber': '"New number" / "don\'t call" trick',
    'download': 'Asks you to download / install an app from a link',
    't_kyc': 'Fake KYC / bank account block',
    't_upi': 'UPI refund / collect request trick',
    't_job': 'Fake part-time job',
    't_lottery': 'Fake lottery / gambling / prize',
    't_electricity': 'Fake electricity disconnection',
    't_courier': 'Fake parcel / police / "digital arrest"',
    't_loan': 'Fake instant loan',
    't_invest': 'Fake investment / trading tips',
    't_family': 'Fake family emergency (new number)',
    't_otp': 'OTP theft',
    't_app': 'Fake app download (malware risk)',
    'do_scam1': 'Do not click links, reply, or call back.',
    'do_scam2': 'Never share OTP, PIN or card details with anyone.',
    'do_scam3': 'Lost money? Call 1930 immediately or report at cybercrime.gov.in',
    'do_sus1': 'Verify using the official app or the number on the official website.',
    'do_sus2': 'Do not pay or share details until you are sure.',
    'do_safe1': 'Looks normal. Still, never share OTP or PIN with anyone.',
  },
  'hi': {
    'title': 'स्कैम शील्ड',
    'hint': 'यहाँ SMS या WhatsApp मैसेज पेस्ट करें…',
    'paste': 'पेस्ट',
    'clear': 'साफ़ करें',
    'check': 'मैसेज जांचें',
    'examples': 'उदाहरण आज़माएं',
    'loading': 'लोड हो रहा है…',
    'offline': 'बिना इंटरनेट काम करता है • कुछ भी अपलोड नहीं होता',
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
    'threat': 'खाता बंद, बिजली काटने या गिरफ्तारी की धमकी',
    'urgent': 'जल्दबाज़ी करवाता है ("तुरंत", "आज रात")',
    'prize': 'इनाम या लॉटरी जीतने का दावा',
    'toogood': 'अविश्वसनीय कमाई या रिटर्न का वादा',
    'money': 'फीस भरने या पैसे भेजने को कहता है',
    'imperson': 'अधिकारी / कस्टमर केयर होने का दिखावा',
    'callnow': 'किसी नंबर पर कॉल / WhatsApp करने का दबाव',
    'newnumber': '"नया नंबर" / "कॉल मत करना" वाली चाल',
    'download': 'लिंक से ऐप डाउनलोड / इंस्टॉल करने को कहता है',
    't_kyc': 'नकली KYC / खाता बंद',
    't_upi': 'UPI रिफंड / रिक्वेस्ट वाली चाल',
    't_job': 'नकली पार्ट-टाइम जॉब',
    't_lottery': 'नकली लॉटरी / इनाम',
    't_electricity': 'नकली बिजली कटौती',
    't_courier': 'नकली पार्सल / पुलिस / "डिजिटल अरेस्ट"',
    't_loan': 'नकली इंस्टेंट लोन',
    't_invest': 'नकली निवेश / ट्रेडिंग टिप्स',
    't_family': 'नकली पारिवारिक इमरजेंसी (नया नंबर)',
    't_otp': 'OTP चोरी',
    't_app': 'नकली ऐप डाउनलोड (मैलवेयर का खतरा)',
    'do_scam1': 'लिंक पर क्लिक न करें, जवाब न दें, वापस कॉल न करें।',
    'do_scam2': 'OTP, PIN या कार्ड की जानकारी कभी किसी को न बताएं।',
    'do_scam3': 'पैसे गए? तुरंत 1930 पर कॉल करें या cybercrime.gov.in पर शिकायत करें',
    'do_sus1': 'आधिकारिक ऐप या आधिकारिक वेबसाइट के नंबर से जांच करें।',
    'do_sus2': 'पक्का होने तक पैसे न भेजें और जानकारी न दें।',
    'do_safe1': 'सामान्य लगता है। फिर भी OTP या PIN कभी किसी को न बताएं।',
  },
  'mr': {
    'title': 'स्कॅम शील्ड',
    'hint': 'इथे SMS किंवा WhatsApp मेसेज पेस्ट करा…',
    'paste': 'पेस्ट',
    'clear': 'साफ करा',
    'check': 'मेसेज तपासा',
    'examples': 'उदाहरण वापरून पहा',
    'loading': 'लोड होत आहे…',
    'offline': 'इंटरनेटशिवाय चालते • काहीही अपलोड होत नाही',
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
    'threat': 'खाते बंद, वीज कापणे किंवा अटकेची धमकी',
    'urgent': 'घाई करायला लावतो ("लगेच", "आज रात्री")',
    'prize': 'बक्षीस किंवा लॉटरी जिंकल्याचा दावा',
    'toogood': 'अवास्तव कमाई किंवा परताव्याचे आश्वासन',
    'money': 'फी भरायला किंवा पैसे पाठवायला सांगतो',
    'imperson': 'अधिकारी / कस्टमर केअर असल्याचे भासवतो',
    'callnow': 'एखाद्या नंबरवर कॉल / WhatsApp करायला दबाव',
    'newnumber': '"नवीन नंबर" / "कॉल करू नको" ही युक्ती',
    'download': 'लिंकवरून ॲप डाउनलोड / इंस्टॉल करायला सांगतो',
    't_kyc': 'बनावट KYC / खाते बंद',
    't_upi': 'UPI रिफंड / रिक्वेस्टची युक्ती',
    't_job': 'बनावट पार्ट-टाइम नोकरी',
    't_lottery': 'बनावट लॉटरी / बक्षीस',
    't_electricity': 'बनावट वीज कपात',
    't_courier': 'बनावट पार्सल / पोलीस / "डिजिटल अरेस्ट"',
    't_loan': 'बनावट झटपट कर्ज',
    't_invest': 'बनावट गुंतवणूक / ट्रेडिंग टिप्स',
    't_family': 'बनावट कौटुंबिक आणीबाणी (नवीन नंबर)',
    't_otp': 'OTP चोरी',
    't_app': 'बनावट ॲप डाउनलोड (मालवेअरचा धोका)',
    'do_scam1': 'लिंकवर क्लिक करू नका, उत्तर देऊ नका, परत कॉल करू नका.',
    'do_scam2': 'OTP, PIN किंवा कार्डची माहिती कधीही कोणालाही सांगू नका.',
    'do_scam3': 'पैसे गेले? लगेच 1930 वर कॉल करा किंवा cybercrime.gov.in वर तक्रार करा',
    'do_sus1': 'अधिकृत ॲप किंवा अधिकृत वेबसाइटवरील नंबरवरून खात्री करा.',
    'do_sus2': 'खात्री होईपर्यंत पैसे पाठवू नका आणि माहिती देऊ नका.',
    'do_safe1': 'सामान्य वाटते. तरीही OTP किंवा PIN कधीही कोणालाही सांगू नका.',
  },
};

const List<String> kExamples = [
  'Dear Customer, your SBI account will be BLOCKED today due to incomplete KYC. Update now: http://sbi-kyc-update.top/verify',
  'आई माझा फोन खराब झाला, हा माझा नवीन नंबर आहे. हॉस्पिटलसाठी लगेच ₹5,000 पाठव, आत्ता कॉल करू नकोस.',
  'बधाई हो! आपके नंबर ने KBC लकी ड्रॉ में ₹25 लाख जीते हैं। इनाम पाने के लिए ₹2,999 फीस भरें। कॉल करें 9876543210',
  '482913 is your OTP to log in to Swiggy. Do not share this OTP with anyone.',
  'Rahul kal college aa raha hai kya? Practical 11 baje hai',
];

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
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _controller = TextEditingController();
  ScamModel? _model;
  String? _error;
  Analysis? _result;
  String _lang = 'en';

  String t(String key) => kText[_lang]![key] ?? kText['en']![key] ?? key;

  @override
  void initState() {
    super.initState();
    ScamModel.load().then((m) {
      setState(() => _model = m);
    }).catchError((e) {
      setState(() => _error = 'Model failed to load: $e');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
    final m = _model;
    final text = _controller.text.trim();
    if (m == null || text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _result = analyze(m, text));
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
              onSelectionChanged: (s) => setState(() => _lang = s.first),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            Row(
              children: [
                const Icon(Icons.shield_outlined, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _model == null ? t('loading') : t('offline'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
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
              decoration: InputDecoration(
                hintText: t('hint'),
                border: const OutlineInputBorder(),
              ),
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
                  onPressed: _model == null ? null : _check,
                  icon: const Icon(Icons.search),
                  label: Text(t('check')),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_result != null) ResultCard(result: _result!, t: t),
            if (_result == null) ...[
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
        ),
      ),
    );
  }
}

class ResultCard extends StatelessWidget {
  final Analysis result;
  final String Function(String) t;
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
                      style: textTheme.headlineSmall
                          ?.copyWith(color: color, fontWeight: FontWeight.bold)),
                ),
                Text('${t('confidence')}\n${(conf * 100).round()}%',
                    textAlign: TextAlign.right, style: textTheme.bodySmall),
              ],
            ),
            if (result.type != null) ...[
              const SizedBox(height: 10),
              Text('${t('type')}: ${t('t_${result.type}')}',
                  style: textTheme.titleSmall),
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
          ],
        ),
      ),
    );
  }
}
