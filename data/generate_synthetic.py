"""
Scam Shield - synthetic dataset generator (v1)

Builds a labelled, multilingual dataset of Indian SMS/WhatsApp-style messages
for scam detection research. ALL messages are synthetic: they are created from
hand-written templates with randomly filled slots. Phone numbers, links and
account numbers are random and fake.

Languages: en (English), hi (Hindi, Devanagari), mr (Marathi, Devanagari),
           hi-Latn (Hinglish, Hindi written in Roman letters, code-mixed)
Labels:    scam / safe
Each row also has a fine-grained category and a template_id, so experiments can
use a grouped split (train and test never share a template). This avoids
over-optimistic scores from near-duplicate messages.

Usage: python generate_dataset.py  -> writes synthetic_messages.csv
"""

import csv
import random

random.seed(42)
TARGET_PER_LABEL = 2000  # messages per label

BANKS = ["SBI", "HDFC Bank", "ICICI Bank", "Bank of Maharashtra", "Axis Bank", "PNB", "Kotak Bank"]
APPS = ["Swiggy", "Zomato", "Amazon", "Flipkart", "Myntra", "Meesho"]
PAY_APPS = ["PhonePe", "Google Pay", "Paytm", "BHIM"]
NAMES_EN = ["Rahul", "Priya", "Sneha", "Amit", "Rohan", "Pooja", "Neha", "Vikas", "Kiran", "Aditya"]
SCAM_WORDS = ["kyc-update", "sbi-reward", "refund-upi", "bill-update", "secure-login",
              "claim-prize", "loan-approve", "verify-acct", "parcel-track", "pm-yojana"]
TLDS = ["in", "xyz", "top", "online", "site", "co", "info", "io", "app", "live", "click"]
GAME_APPS = ["Rajshree", "LuckyStar", "Teen Patti Gold", "Rummy King", "Lotto India", "Aviator Pro"]
FESTIVALS = ["Diwali", "Holi", "New Year", "Ganesh Chaturthi", "IPL"]
APP_SITE = {"Swiggy": "swiggy.com", "Zomato": "zomato.com", "Amazon": "amazon.in", "Flipkart": "flipkart.com",
            "Myntra": "myntra.com", "Meesho": "meesho.com"}


def rnd(n):
    return "".join(random.choice("abcdefghijkmnpqrstuvwxyz23456789") for _ in range(n))


def fill():
    """Random values for every slot used by the templates."""
    app = random.choice(APPS)
    return {
        "app_site": "https://www." + APP_SITE[app],
        "bank": random.choice(BANKS),
        "app": app,
        "payapp": random.choice(PAY_APPS),
        "name": random.choice(NAMES_EN),
        "amt": random.choice(["499", "1,250", "2,999", "5,000", "9,800", "15,000", "25,000", "49,999", "1,00,000"]),
        "big": random.choice(["25 lakh", "10 lakh", "50 lakh", "1 crore", "4,00,00,000", "2 crore", "10,00,000"]),
        "link": random.choice([
            f"http://{random.choice(SCAM_WORDS)}-{rnd(4)}.{random.choice(TLDS)}/{rnd(5)}",
            f"bit.ly/{rnd(7)}",
            f"https://{rnd(6)}.{random.choice(TLDS)}/{random.choice(SCAM_WORDS)}",
        ]),
        "bill": random.choice(["640", "980", "1,320", "1,875", "2,410", "3,150"]),
        "place": random.choice(["Thane station", "college canteen", "library", "Dadar", "Vashi", "home"]),
        "phone": random.choice("6789") + "".join(random.choice("0123456789") for _ in range(9)),
        "otp": "".join(random.choice("0123456789") for _ in range(6)),
        "acct": "XX" + "".join(random.choice("0123456789") for _ in range(4)),
        "date": f"{random.randint(1, 28):02d}-{random.randint(1, 12):02d}-2026",
        "time": random.choice(["9:30 PM", "10:00 PM", "8:45 PM", "11:00 AM"]),
        "pct": random.choice(["200", "300", "500"]),
        "game": random.choice(GAME_APPS),
        "fest": random.choice(FESTIVALS),
        "sub": random.choice(["Netflix", "Spotify", "Amazon Prime", "YouTube Premium", "JioHotstar", "Google One"]),
        "merchant": random.choice(["Amazon", "Swiggy", "DMart", "Reliance Digital", "Zomato", "BigBasket", "IRCTC"]),
        "card4": "".join(random.choice("0123456789") for _ in range(4)),
        "fullname": random.choice(["SHIMPI PRANAV", "PATIL ROHAN SURESH", "SHARMA PRIYA", "DESHMUKH SNEHA ANIL", "KUMAR AMIT", "JADHAV KIRAN"]),
        "regno": random.choice("ABCDEFGHJKLMNPQRSTUVWXYZ") + "".join(random.choice("0123456789") for _ in range(11)),
        "txn": "TRX" + "".join(random.choice("ABCDEFGHJKLMNPQRSTUVWXYZ0123456789") for _ in range(19)),
        "org": random.choice(["RRB", "MPSC", "SSC", "IBPS", "University of Mumbai", "NTA"]),
        "exam": random.choice(["RRB NTPC", "MPSC Group C", "SSC CGL", "IBPS PO", "JEE Main", "Police Bharti"]),
        "fee": random.choice(["100", "250", "500", "750", "1000"]),
        "pnr": "".join(random.choice("0123456789") for _ in range(10)),
        "pkg": random.choice(["com.whatsapp", "com.phonepe.app", "in.swiggy.android", "com.flipkart.android", "net.one97.paytm", "com.sbi.lotusintouch"]),
        "official": random.choice(["https://play.google.com/store/apps/details?id=com.whatsapp", "https://www.amazon.in/gp/your-account/orders",
                                   "https://www.irctc.co.in", "https://www.onlinesbi.sbi", "https://www.india.gov.in", "https://www.flipkart.com/account/orders",
                                   "https://cybercrime.gov.in", "https://www.hdfcbank.com"]),
        "short": random.choice([f"ct1.io/{rnd(6)}", f"bit.ly/{rnd(7)}", f"tinyurl.com/{rnd(6)}", f"cutt.ly/{rnd(6)}", f"{rnd(5)}.app/{rnd(4)}"]),
    }


# (template_id, label, category, language, text)
T = [
    # ---------------- SCAM: KYC / bank account block ----------------
    ("kyc_en_1", "scam", "kyc_bank", "en", "Dear Customer, your {bank} account will be BLOCKED today due to incomplete KYC. Update now: {link}"),
    ("kyc_en_2", "scam", "kyc_bank", "en", "{bank} ALERT: Your PAN is not linked. Netbanking will be suspended in 24 hrs. Verify immediately {link}"),
    ("kyc_hi_1", "scam", "kyc_bank", "hi", "प्रिय ग्राहक, KYC अधूरा होने के कारण आपका {bank} खाता आज बंद कर दिया जाएगा। तुरंत अपडेट करें: {link}"),
    ("kyc_hi_2", "scam", "kyc_bank", "hi", "{bank} सूचना: आपका PAN लिंक नहीं है, 24 घंटे में नेटबैंकिंग बंद हो जाएगी। अभी वेरिफाई करें {link}"),
    ("kyc_mr_1", "scam", "kyc_bank", "mr", "प्रिय ग्राहक, KYC अपूर्ण असल्यामुळे तुमचे {bank} खाते आज बंद होईल. लगेच अपडेट करा: {link}"),
    ("kyc_mr_2", "scam", "kyc_bank", "mr", "{bank} सूचना: तुमचा PAN लिंक नाही, 24 तासांत नेटबँकिंग बंद होईल. आत्ताच व्हेरिफाय करा {link}"),
    ("kyc_hl_1", "scam", "kyc_bank", "hi-Latn", "Dear customer aapka {bank} account aaj block ho jayega, KYC pending hai. Turant update karo {link}"),

    # ---------------- SCAM: UPI refund / collect request ----------------
    ("upi_en_1", "scam", "upi_refund", "en", "You have received a refund of Rs.{amt} on {payapp}. Enter your UPI PIN to accept the amount: {link}"),
    ("upi_en_2", "scam", "upi_refund", "en", "Hi, I sent Rs.{amt} to your {payapp} by mistake. Please approve the request I sent to return it, urgent."),
    ("upi_hi_1", "scam", "upi_refund", "hi", "आपको {payapp} पर ₹{amt} का रिफंड मिला है। राशि पाने के लिए UPI PIN डालें: {link}"),
    ("upi_hi_2", "scam", "upi_refund", "hi", "भाई गलती से ₹{amt} आपके {payapp} पर चले गए, मैंने रिक्वेस्ट भेजी है प्लीज़ अप्रूव कर दो।"),
    ("upi_mr_1", "scam", "upi_refund", "mr", "तुम्हाला {payapp} वर ₹{amt} चा रिफंड मिळाला आहे. रक्कम मिळवण्यासाठी UPI PIN टाका: {link}"),
    ("upi_mr_2", "scam", "upi_refund", "mr", "चुकून ₹{amt} तुमच्या {payapp} वर गेले, मी रिक्वेस्ट पाठवली आहे, कृपया अप्रूव्ह करा."),
    ("upi_hl_1", "scam", "upi_refund", "hi-Latn", "Bhai galti se Rs {amt} aapke {payapp} pe chale gaye, request bheji hai please approve kar do jaldi"),

    # ---------------- SCAM: OTP request ----------------
    ("otp_en_1", "scam", "otp_request", "en", "Hello, this is {bank} customer care. To stop the unauthorised transaction, please share the OTP sent to your phone."),
    ("otp_en_2", "scam", "otp_request", "en", "Sorry, I entered your number by mistake and an OTP went to you. Can you forward the 6 digit code please?"),
    ("otp_hi_1", "scam", "otp_request", "hi", "नमस्ते, मैं {bank} कस्टमर केयर से बोल रहा हूँ। गलत ट्रांजैक्शन रोकने के लिए आपके फोन पर आया OTP बताइए।"),
    ("otp_mr_1", "scam", "otp_request", "mr", "नमस्कार, मी {bank} कस्टमर केअरमधून बोलतोय. चुकीचा व्यवहार थांबवण्यासाठी तुमच्या फोनवर आलेला OTP सांगा."),
    ("otp_hl_1", "scam", "otp_request", "hi-Latn", "Sorry galti se aapke number pe OTP chala gaya, please woh 6 digit code bhej do"),

    # ---------------- SCAM: fake part-time job / task ----------------
    ("job_en_1", "scam", "job_task", "en", "Part-time job! Earn Rs.{amt} daily by liking YouTube videos from home. No experience needed. WhatsApp {phone}"),
    ("job_en_2", "scam", "job_task", "en", "Congratulations {name}, you are selected for a work-from-home job. Pay a registration fee of Rs.{amt} to start: {link}"),
    ("job_hi_1", "scam", "job_task", "hi", "पार्ट टाइम जॉब! घर बैठे YouTube वीडियो लाइक करके रोज़ ₹{amt} कमाएँ। अभी WhatsApp करें {phone}"),
    ("job_mr_1", "scam", "job_task", "mr", "पार्ट टाइम नोकरी! घरबसल्या YouTube व्हिडिओ लाईक करून दररोज ₹{amt} कमवा. आत्ताच WhatsApp करा {phone}"),
    ("job_hl_1", "scam", "job_task", "hi-Latn", "Ghar baithe daily Rs {amt} kamao, sirf videos like karne hai. Joining ke liye WhatsApp karo {phone}"),

    # ---------------- SCAM: lottery / prize ----------------
    ("lot_en_1", "scam", "lottery_prize", "en", "Congratulations! Your number has won Rs.{big} in the KBC Lucky Draw. Pay processing fee of Rs.{amt} to claim. Call {phone}"),
    ("lot_hi_1", "scam", "lottery_prize", "hi", "बधाई हो! आपके नंबर ने KBC लकी ड्रॉ में ₹{big} जीते हैं। इनाम पाने के लिए ₹{amt} प्रोसेसिंग फीस भरें। कॉल करें {phone}"),
    ("lot_mr_1", "scam", "lottery_prize", "mr", "अभिनंदन! तुमच्या नंबरने लकी ड्रॉमध्ये ₹{big} जिंकले आहेत. बक्षीस मिळवण्यासाठी ₹{amt} प्रोसेसिंग फी भरा. कॉल करा {phone}"),
    ("lot_hl_1", "scam", "lottery_prize", "hi-Latn", "Badhai ho! Aapne lucky draw me Rs {big} jeete hai. Claim karne ke liye Rs {amt} fees bharo, call {phone}"),

    # ---------------- SCAM: electricity bill disconnection ----------------
    ("ele_en_1", "scam", "electricity_bill", "en", "Dear Consumer, your electricity power will be disconnected tonight at {time} because your previous month bill was not updated. Call officer {phone}"),
    ("ele_hi_1", "scam", "electricity_bill", "hi", "प्रिय उपभोक्ता, पिछले महीने का बिल अपडेट न होने से आज रात {time} बजे आपकी बिजली काट दी जाएगी। तुरंत अधिकारी से संपर्क करें {phone}"),
    ("ele_mr_1", "scam", "electricity_bill", "mr", "प्रिय ग्राहक, मागील महिन्याचे बिल अपडेट न झाल्यामुळे आज रात्री {time} वाजता तुमची वीज कापली जाईल. लगेच अधिकाऱ्याशी संपर्क करा {phone}"),
    ("ele_hl_1", "scam", "electricity_bill", "hi-Latn", "Dear consumer aaj raat {time} aapki light kaat di jayegi, pichhla bill update nahi hua. Officer ko call karo {phone}"),

    # ---------------- SCAM: courier / customs / "digital arrest" ----------------
    ("cou_en_1", "scam", "courier_police", "en", "Your parcel has been seized by customs as it contains illegal items. A case is registered in your name. Call {phone} immediately to avoid arrest."),
    ("cou_hi_1", "scam", "courier_police", "hi", "आपके नाम का पार्सल कस्टम्स ने पकड़ा है, उसमें अवैध सामान है। गिरफ्तारी से बचने के लिए तुरंत {phone} पर कॉल करें।"),
    ("cou_mr_1", "scam", "courier_police", "mr", "तुमच्या नावाचे पार्सल कस्टम्सने पकडले आहे, त्यात बेकायदेशीर वस्तू आहेत. अटक टाळण्यासाठी लगेच {phone} वर कॉल करा."),
    ("cou_hl_1", "scam", "courier_police", "hi-Latn", "Aapke naam ka parcel customs ne pakda hai, usme illegal saman hai. Arrest se bachne ke liye turant {phone} pe call karo"),

    # ---------------- SCAM: instant loan ----------------
    ("loan_en_1", "scam", "instant_loan", "en", "Pre-approved instant loan of Rs.{amt} credited in 5 minutes! No documents, no CIBIL check. Apply now {link}"),
    ("loan_hi_1", "scam", "instant_loan", "hi", "प्री-अप्रूव्ड लोन ₹{amt} सिर्फ 5 मिनट में! कोई डॉक्यूमेंट नहीं, कोई CIBIL चेक नहीं। अभी अप्लाई करें {link}"),
    ("loan_mr_1", "scam", "instant_loan", "mr", "प्री-अप्रूव्ड कर्ज ₹{amt} फक्त 5 मिनिटांत! कोणतीही कागदपत्रे नाहीत, CIBIL तपासणी नाही. आत्ताच अर्ज करा {link}"),
    ("loan_hl_1", "scam", "instant_loan", "hi-Latn", "Sirf 5 minute me Rs {amt} loan, koi document nahi chahiye. Abhi apply karo {link}"),

    # ---------------- SCAM: investment / trading ----------------
    ("inv_en_1", "scam", "investment", "en", "Join our VIP stock tips group and get {pct}% guaranteed returns in 1 month. Limited seats! {link}"),
    ("inv_hi_1", "scam", "investment", "hi", "हमारे VIP शेयर टिप्स ग्रुप से जुड़ें और 1 महीने में {pct}% गारंटीड रिटर्न पाएं। सीमित सीटें! {link}"),
    ("inv_mr_1", "scam", "investment", "mr", "आमच्या VIP शेअर टिप्स ग्रुपमध्ये सामील व्हा आणि 1 महिन्यात {pct}% हमखास परतावा मिळवा. मर्यादित जागा! {link}"),
    ("inv_hl_1", "scam", "investment", "hi-Latn", "Hamare trading group me join karo, 1 mahine me {pct}% guaranteed profit. Seats limited hai {link}"),

    # ---------------- SCAM: family emergency / new number ----------------
    ("fam_en_1", "scam", "family_emergency", "en", "Hi Mom, my phone fell in water, this is my new number. I need Rs.{amt} urgently for a hospital bill, please send to this UPI. Don't call, network is bad."),
    ("fam_hi_1", "scam", "family_emergency", "hi", "पापा मेरा फोन खराब हो गया, ये मेरा नया नंबर है। अस्पताल के लिए तुरंत ₹{amt} भेज दो, अभी कॉल मत करना नेटवर्क नहीं है।"),
    ("fam_mr_1", "scam", "family_emergency", "mr", "आई माझा फोन खराब झाला, हा माझा नवीन नंबर आहे. हॉस्पिटलसाठी लगेच ₹{amt} पाठव, आत्ता कॉल करू नकोस नेटवर्क नाही."),
    ("fam_hl_1", "scam", "family_emergency", "hi-Latn", "Papa mera phone kharab ho gaya, ye naya number hai. Hospital ke liye turant Rs {amt} bhej do, call mat karna"),

    # ================= SAFE: bank transaction alert =================
    ("btx_en_1", "safe", "bank_alert", "en", "Rs.{amt} debited from your {bank} A/c {acct} on {date} via UPI. Not you? Call the number on the back of your card."),
    ("btx_en_2", "safe", "bank_alert", "en", "Your {bank} A/c {acct} is credited with Rs.{amt} on {date}. Available balance updated."),
    ("btx_hi_1", "safe", "bank_alert", "hi", "आपके {bank} खाते {acct} से {date} को UPI द्वारा ₹{amt} डेबिट किए गए हैं।"),
    ("btx_mr_1", "safe", "bank_alert", "mr", "तुमच्या {bank} खाते {acct} मधून {date} रोजी UPI द्वारे ₹{amt} डेबिट झाले आहेत."),

    # ================= SAFE: genuine OTP (hard negative) =================
    ("otl_en_1", "safe", "otp_legit", "en", "{otp} is your OTP to log in to {app}. Do not share this OTP with anyone. It is valid for 10 minutes."),
    ("otl_en_2", "safe", "otp_legit", "en", "Use OTP {otp} to complete your {payapp} transaction of Rs.{amt}. Never share your OTP or UPI PIN with anyone."),
    ("otl_hi_1", "safe", "otp_legit", "hi", "{app} में लॉगिन के लिए आपका OTP {otp} है। इसे किसी के साथ शेयर न करें।"),
    ("otl_mr_1", "safe", "otp_legit", "mr", "{app} मध्ये लॉगिन करण्यासाठी तुमचा OTP {otp} आहे. तो कोणालाही सांगू नका."),

    # ================= SAFE: delivery / orders =================
    ("del_en_1", "safe", "delivery", "en", "Your {app} order has been delivered. Rate your experience in the app."),
    ("del_en_2", "safe", "delivery", "en", "Your {app} order is out for delivery and will arrive today. Track it on {app_site}"),
    ("del_hi_1", "safe", "delivery", "hi", "आपका {app} ऑर्डर आज डिलीवर हो जाएगा। ऐप में ट्रैक करें।"),
    ("del_mr_1", "safe", "delivery", "mr", "तुमची {app} ऑर्डर आज डिलिव्हर होईल. ॲपमध्ये ट्रॅक करा."),

    # ================= SAFE: genuine bill reminder (hard negative) =================
    ("bil_en_1", "safe", "bill_legit", "en", "Your electricity bill of Rs.{bill} for this month has been generated. Due date {date}. Pay through the official MSEDCL app or website."),
    ("bil_hi_1", "safe", "bill_legit", "hi", "इस महीने का आपका बिजली बिल ₹{bill} बन गया है। अंतिम तिथि {date}। आधिकारिक ऐप से भुगतान करें।"),
    ("bil_mr_1", "safe", "bill_legit", "mr", "या महिन्याचे तुमचे वीज बिल ₹{bill} तयार झाले आहे. शेवटची तारीख {date}. अधिकृत ॲपमधून भरणा करा."),

    # ================= SAFE: personal chat =================
    ("per_en_1", "safe", "personal", "en", "Hey {name}, are you coming to college tomorrow? Practical is at 11."),
    ("per_en_2", "safe", "personal", "en", "I'll reach home by 8, keep dinner ready. Also tell {name} to call me."),
    ("per_hi_1", "safe", "personal", "hi", "{name}, कल कॉलेज आ रहे हो क्या? प्रैक्टिकल 11 बजे है।"),
    ("per_mr_1", "safe", "personal", "mr", "{name}, उद्या कॉलेजला येतोयस का? प्रॅक्टिकल 11 वाजता आहे."),
    ("per_hl_1", "safe", "personal", "hi-Latn", "{name} kal college aa raha hai kya? Practical 11 baje hai"),
    ("per_hl_2", "safe", "personal", "hi-Latn", "Bhai maine tere {payapp} pe Rs {amt} bheje hai, check kar le. Kal ka party ka hisaab"),

    # ================= SAFE: promotions (spam-ish but not fraud) =================
    ("pro_en_1", "safe", "promotion", "en", "Big Sale! Flat 50% off on {app} this weekend. Shop now in the app. T&C apply."),
    ("pro_hi_1", "safe", "promotion", "hi", "बिग सेल! इस वीकेंड {app} पर 50% तक की छूट। ऐप में अभी खरीदें।"),
    ("pro_mr_1", "safe", "promotion", "mr", "बिग सेल! या वीकेंडला {app} वर 50% पर्यंत सूट. ॲपमध्ये आत्ताच खरेदी करा."),

    # ================= SAFE: official / college notices =================
    ("not_en_1", "safe", "notice", "en", "The semester exam timetable has been published on the university website. Check your seat number before {date}."),
    ("not_hi_1", "safe", "notice", "hi", "सेमेस्टर परीक्षा का टाइमटेबल विश्वविद्यालय की वेबसाइट पर जारी कर दिया गया है।"),
    ("not_mr_1", "safe", "notice", "mr", "सेमिस्टर परीक्षेचे वेळापत्रक विद्यापीठाच्या वेबसाइटवर प्रसिद्ध झाले आहे."),

    # ================= SAFE: genuine refunds (hard negative for UPI refund scam) =================
    ("ref_en_1", "safe", "refund_legit", "en", "Refund of Rs.{amt} for your {app} order has been initiated. It will reflect in your account in 5-7 working days."),
    ("ref_hi_1", "safe", "refund_legit", "hi", "आपके {app} ऑर्डर का ₹{amt} रिफंड शुरू हो गया है। यह 5-7 कार्यदिवसों में आपके खाते में आ जाएगा।"),
    ("ref_mr_1", "safe", "refund_legit", "mr", "तुमच्या {app} ऑर्डरचा ₹{amt} रिफंड सुरू झाला आहे. तो 5-7 कामकाजाच्या दिवसांत तुमच्या खात्यात जमा होईल."),
    ("ref_hl_1", "safe", "refund_legit", "hi-Latn", "{app} order cancel ho gaya, Rs {amt} refund 5-7 din me account me aa jayega"),

    # ================= SAFE: bank safety warnings (mention KYC/OTP but are genuine) =================
    ("war_en_1", "safe", "bank_warning", "en", "{bank} never asks for your OTP, PIN or KYC details over phone, SMS or links. Report fraud on 1930."),
    ("war_en_2", "safe", "bank_warning", "en", "Reminder from {bank}: complete your re-KYC by visiting your home branch with ID proof before {date}."),
    ("war_hi_1", "safe", "bank_warning", "hi", "{bank} कभी भी फोन, SMS या लिंक से आपका OTP, PIN या KYC विवरण नहीं मांगता। धोखाधड़ी की शिकायत 1930 पर करें।"),
    ("war_mr_1", "safe", "bank_warning", "mr", "{bank} कधीही फोन, SMS किंवा लिंकद्वारे तुमचा OTP, PIN किंवा KYC माहिती मागत नाही. फसवणुकीची तक्रार 1930 वर करा."),

    # ================= SAFE: genuine EMI / loan reminder =================
    ("emi_en_1", "safe", "loan_legit", "en", "Your EMI of Rs.{bill} for loan account {acct} is due on {date}. Please keep sufficient balance in your {bank} account."),
    ("emi_hi_1", "safe", "loan_legit", "hi", "लोन खाते {acct} की ₹{bill} की EMI {date} को देय है। कृपया अपने {bank} खाते में पर्याप्त बैलेंस रखें।"),
    ("emi_mr_1", "safe", "loan_legit", "mr", "कर्ज खाते {acct} चा ₹{bill} चा EMI {date} रोजी देय आहे. कृपया तुमच्या {bank} खात्यात पुरेशी शिल्लक ठेवा."),

    # ================= SAFE: college placement / internship (hard negative for job scam) =================
    ("plc_en_1", "safe", "job_legit", "en", "Placement cell: {app} campus drive on {date}. Eligible students register on the college portal. No fees are charged."),
    ("plc_hi_1", "safe", "job_legit", "hi", "प्लेसमेंट सेल: {date} को {app} का कैंपस ड्राइव है। योग्य छात्र कॉलेज पोर्टल पर रजिस्टर करें।"),
    ("plc_mr_1", "safe", "job_legit", "mr", "प्लेसमेंट सेल: {date} रोजी {app} चा कॅम्पस ड्राइव आहे. पात्र विद्यार्थ्यांनी कॉलेज पोर्टलवर नोंदणी करावी."),

    # ================= SAFE: more personal chats =================
    ("per_en_3", "safe", "personal", "en", "Meet me at {place} at {time}, I'll bring your notes."),
    ("per_en_4", "safe", "personal", "en", "{name}, I sent you Rs.{amt} for the trip on {payapp}. Please check and confirm."),
    ("per_hi_2", "safe", "personal", "hi", "{name}, {time} बजे {place} पर मिलते हैं, तेरे नोट्स ले आऊँगा।"),
    ("per_hi_3", "safe", "personal", "hi", "मम्मी मैं {time} तक घर पहुँच जाऊँगा, खाना रख देना।"),
    ("per_mr_2", "safe", "personal", "mr", "{name}, {time} वाजता {place} ला भेटू, तुझ्या नोट्स घेऊन येतो."),
    ("per_mr_3", "safe", "personal", "mr", "आई मी {time} पर्यंत घरी पोहोचेन, जेवण ठेव."),
    ("per_hl_3", "safe", "personal", "hi-Latn", "{name} {time} baje {place} pe milte hai, notes leke aata hu"),

    # ================= SAFE: more notices / promotions =================
    ("not_en_2", "safe", "notice", "en", "Dear student, your fee receipt of Rs.{bill} has been generated. Download it from the college ERP."),
    ("not_hl_1", "safe", "notice", "hi-Latn", "Kal {time} se {place} me lecture hai, sab log time pe aana"),
    ("pro_en_2", "safe", "promotion", "en", "{app}: Get Rs.{bill} off on your next order above Rs.{amt}. Offer valid till {date}."),
    ("pro_hl_1", "safe", "promotion", "hi-Latn", "{app} sale live hai! {date} tak 50% tak discount, app me check karo"),

    # ---------------- SCAM: gambling / lottery app with download link ----------------
    ("gam_en_1", "scam", "gambling_app", "en", "This {fest}, win Rs. {big}! Play on {game} (Govt. Licensed). Download: {short}"),
    ("gam_en_2", "scam", "gambling_app", "en", "Win daily cash up to Rs.{amt}! Join {game} now and get Rs.500 bonus. Install: {short}"),
    ("gam_en_3", "scam", "gambling_app", "en", "{fest} Jackpot! Rs.{big} prize waiting for you. Claim before midnight {short}"),
    ("gam_hi_1", "scam", "gambling_app", "hi", "इस {fest} जीतें ₹{big}! {game} पर खेलें (सरकार द्वारा लाइसेंस)। डाउनलोड करें: {short}"),
    ("gam_mr_1", "scam", "gambling_app", "mr", "या {fest} ला जिंका ₹{big}! {game} वर खेळा (सरकारी परवाना). डाउनलोड करा: {short}"),
    ("gam_hl_1", "scam", "gambling_app", "hi-Latn", "Is {fest} jeeto Rs {big}! {game} pe khelo, joining bonus Rs 500. Download karo {short}"),

    # ---------------- SCAM: fake app / APK download ----------------
    ("apk_en_1", "scam", "fake_app", "en", "Dear {bank} user, install the new {bank} app to keep your account active: {short} Old app will stop working today."),
    ("apk_en_2", "scam", "fake_app", "en", "Your electricity bill is pending. Download the bill payment app to avoid disconnection: {link}.apk"),
    ("apk_hi_1", "scam", "fake_app", "hi", "प्रिय {bank} ग्राहक, खाता चालू रखने के लिए नया ऐप इंस्टॉल करें: {short} पुराना ऐप आज बंद हो जाएगा।"),
    ("apk_mr_1", "scam", "fake_app", "mr", "प्रिय {bank} ग्राहक, खाते सुरू ठेवण्यासाठी नवीन ॲप इंस्टॉल करा: {short} जुने ॲप आज बंद होईल."),
    ("apk_hl_1", "scam", "fake_app", "hi-Latn", "{bank} ka naya app install karo warna account band ho jayega: {short}"),

    # ================= SAFE: genuine festival offers / app updates (hard negatives) =================
    ("fes_en_1", "safe", "promotion", "en", "{fest} Sale on {app}! Up to 60% off on fashion and electronics. Shop in the app before {date}."),
    ("fes_en_2", "safe", "promotion", "en", "Happy {fest} from {app}! Enjoy free delivery on all orders this week."),
    ("fes_hi_1", "safe", "promotion", "hi", "{fest} सेल! {app} पर 60% तक छूट। ऐप में अभी खरीदारी करें।"),
    ("fes_mr_1", "safe", "promotion", "mr", "{fest} सेल! {app} वर 60% पर्यंत सूट. ॲपमध्ये आत्ताच खरेदी करा."),
    ("upd_en_1", "safe", "app_update", "en", "A new version of the {app} app is available. Update from the Google Play Store for the latest features."),
    ("wsh_en_1", "safe", "personal", "en", "Happy {fest} {name}! Wishing you and your family lots of happiness."),
    ("wsh_hi_1", "safe", "personal", "hi", "{name}, आपको और आपके परिवार को {fest} की हार्दिक शुभकामनाएं!"),
    ("wsh_mr_1", "safe", "personal", "mr", "{name}, तुम्हाला आणि तुमच्या कुटुंबाला {fest} च्या हार्दिक शुभेच्छा!"),
    ("wsh_hl_1", "safe", "personal", "hi-Latn", "Happy {fest} {name}! Party kab de raha hai?"),

    # ================= SAFE: messages with OFFICIAL links (hard negatives for the link signal) =================
    ("off_en_1", "safe", "app_update", "en", "Update {app} from the Play Store to get the latest features: https://play.google.com/store/apps/details?id={pkg}"),
    ("off_en_2", "safe", "official_link", "en", "Your ticket is booked. PNR details are available on {official}"),
    ("off_en_3", "safe", "official_link", "en", "View your order and invoice here: {official}"),
    ("off_en_4", "safe", "official_link", "en", "Report cyber fraud at https://cybercrime.gov.in or call 1930. Stay alert, stay safe."),
    ("off_hi_1", "safe", "official_link", "hi", "नवीनतम फीचर्स के लिए Play Store से {app} अपडेट करें: https://play.google.com/store/apps/details?id={pkg}"),
    ("off_hi_2", "safe", "official_link", "hi", "साइबर धोखाधड़ी की शिकायत https://cybercrime.gov.in पर करें या 1930 पर कॉल करें।"),
    ("off_mr_1", "safe", "official_link", "mr", "नवीन फीचर्ससाठी Play Store वरून {app} अपडेट करा: https://play.google.com/store/apps/details?id={pkg}"),
    ("off_mr_2", "safe", "official_link", "mr", "सायबर फसवणुकीची तक्रार https://cybercrime.gov.in वर करा किंवा 1930 वर कॉल करा."),
    ("off_hl_1", "safe", "official_link", "hi-Latn", "Bhai ye dekh {app} ka naya update aaya hai https://play.google.com/store/apps/details?id={pkg}"),

    # ================= SAFE: genuine debits, card spends, subscriptions =================
    ("dbt_en_1", "safe", "bank_alert", "en", "Rs.{amt} debited from your A/c {acct} for {sub} subscription on {date}."),
    ("dbt_en_2", "safe", "bank_alert", "en", "Your {sub} subscription has been renewed. Rs.{bill} charged to your card ending {card4}."),
    ("dbt_en_3", "safe", "bank_alert", "en", "INR {amt} spent on your {bank} Credit Card ending {card4} at {merchant} on {date}. Avl limit updated."),
    ("dbt_en_4", "safe", "bank_alert", "en", "AutoPay of Rs.{bill} for {sub} via {payapp} was successful."),
    ("dbt_en_5", "safe", "bank_alert", "en", "Sent Rs.{amt} from {bank} A/c {acct} to {name} via UPI on {date}. Ref no {otp}."),
    ("dbt_hi_1", "safe", "bank_alert", "hi", "आपके कार्ड {card4} से {merchant} पर ₹{amt} खर्च किए गए, दिनांक {date}।"),
    ("dbt_mr_1", "safe", "bank_alert", "mr", "तुमच्या कार्ड {card4} वरून {merchant} येथे ₹{amt} खर्च झाले, दिनांक {date}."),
    ("dbt_hl_1", "safe", "bank_alert", "hi-Latn", "{sub} ka Rs {bill} kat gaya account se, renew ho gaya"),

    # ================= SAFE: payment receipts / application confirmations (hard negatives) =================
    ("rcp_en_1", "safe", "receipt", "en", "Dear {fullname}, Your payment of Rs. {fee} for the Application with Registration No. {regno} with Transaction No. {txn} is confirmed. Please keep this for Reference. -From {org}"),
    ("rcp_en_2", "safe", "receipt", "en", "Your application for {exam} has been submitted successfully. Application No: {regno}. Fee paid: Rs.{fee}. -{org}"),
    ("rcp_en_3", "safe", "receipt", "en", "Payment of Rs.{bill} received for your {app} order. Transaction ID {txn}. Thank you for shopping with us."),
    ("rcp_en_4", "safe", "receipt", "en", "Thank you for paying your electricity bill of Rs.{bill}. Receipt No. {regno}. -MSEDCL"),
    ("rcp_en_5", "safe", "receipt", "en", "PNR {pnr} confirmed. Your ticket has been booked successfully. Have a happy journey. -IRCTC"),
    ("rcp_en_6", "safe", "receipt", "en", "Dear Candidate, your admit card for {exam} is now available on the official website. Registration No. {regno}."),
    ("rcp_hi_1", "safe", "receipt", "hi", "प्रिय {fullname}, पंजीकरण संख्या {regno} के आवेदन के लिए आपका ₹{fee} का भुगतान सफल रहा। लेनदेन संख्या {txn}। -{org}"),
    ("rcp_hi_2", "safe", "receipt", "hi", "{exam} के लिए आपका आवेदन सफलतापूर्वक जमा हो गया है। आवेदन संख्या: {regno}।"),
    ("rcp_mr_1", "safe", "receipt", "mr", "प्रिय {fullname}, नोंदणी क्रमांक {regno} च्या अर्जासाठी तुमचे ₹{fee} चे शुल्क यशस्वीरीत्या भरले गेले. व्यवहार क्रमांक {txn}. -{org}"),
    ("rcp_mr_2", "safe", "receipt", "mr", "{exam} साठी तुमचा अर्ज यशस्वीरीत्या सादर झाला आहे. अर्ज क्रमांक: {regno}."),
    ("rcp_hl_1", "safe", "receipt", "hi-Latn", "Bhai {exam} ka form bhar diya, Rs {fee} fees pay ho gayi, registration no {regno}"),

    # ---------------- SCAM: fake job offer letter with fee ----------------
    ("ofr_en_1", "scam", "job_task", "en", "Congratulations {name}! You are selected for {app}. Pay registration fee of Rs.{amt} to confirm your offer letter. Contact HR on WhatsApp {phone}"),
    ("ofr_en_2", "scam", "job_task", "en", "Your job offer letter is ready. Pay a refundable security deposit of Rs.{amt} today to receive your joining kit."),
    ("ofr_hi_1", "scam", "job_task", "hi", "बधाई हो {name}! आपका {app} में चयन हुआ है। ऑफर लेटर के लिए ₹{amt} रजिस्ट्रेशन फीस भरें। HR से WhatsApp पर संपर्क करें {phone}"),
    ("ofr_mr_1", "scam", "job_task", "mr", "अभिनंदन {name}! तुमची {app} मध्ये निवड झाली आहे. ऑफर लेटरसाठी ₹{amt} नोंदणी फी भरा. HR ला WhatsApp करा {phone}"),
    ("ofr_hl_1", "scam", "job_task", "hi-Latn", "Congrats {name} aapka selection ho gaya hai, offer letter ke liye Rs {amt} registration fees bharo, HR ko WhatsApp karo {phone}"),
]


def surface(msg):
    """Light, label-independent surface noise so models can't rely on formatting."""
    r = random.random()
    if r < 0.08:
        msg = msg.lower()
    elif r < 0.12:
        msg = "Fwd: " + msg
    elif r < 0.16:
        msg = msg.replace(". ", ".  ")
    return msg


def main():
    rows, seen = [], set()
    n_label = {lab: sum(1 for t in T if t[1] == lab) for lab in ("scam", "safe")}
    for tid, label, cat, lang, text in T:
        quota = round(TARGET_PER_LABEL / n_label[label])
        made, tries = 0, 0
        while made < quota and tries < quota * 20:
            tries += 1
            msg = surface(text.format(**fill()))
            if msg in seen:
                continue
            seen.add(msg)
            rows.append({"text": msg, "label": label, "category": cat, "language": lang, "template_id": tid})
            made += 1
    random.shuffle(rows)
    for i, r in enumerate(rows, 1):
        r["id"] = i
    with open("synthetic_messages.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["id", "text", "label", "category", "language", "template_id"])
        w.writeheader()
        w.writerows(rows)
    print(f"{len(rows)} messages from {len(T)} templates -> synthetic_messages.csv")


if __name__ == "__main__":
    main()
