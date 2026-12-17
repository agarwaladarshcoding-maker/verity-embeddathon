"""Writes tools/eval_set.json. Labels: V verified, D distorted, S scam-like, C can't-verify, G grievance.
Items are hand-written; the group says what each one stresses."""
import json, pathlib
R = []
def add(label, group, text, scheme=None, channel=None): R.append(dict(label=label, group=group, text=text, scheme=scheme, channel=channel))

# ---- V: genuine questions about real schemes (clean) ----
for t, s in [
 ("Mere paas 2 hectare zameen hai, kya PM Kisan milega?", "pm-kisan"),
 ("PM Kisan yojana mein kitna paisa milta hai", "pm-kisan"),
 ("मुझे अटल पेंशन योजना में कितना पैसा जमा करना होगा?", "apy"),
 ("What is the eligibility for Atal Pension Yojana?", "apy"),
 ("How do I apply for Sukanya Samriddhi Yojana for my daughter?", "sukanya"),
 ("Ayushman Bharat card kaise banwayein?", None),
 ("Ladli Behna Yojana mein kya paatrata hai?", "cmlby"),
 ("प्रधानमंत्री आवास योजना ग्रामीण के लिए आवेदन कैसे करें?", "pmay-g"),
 ("Mudra loan kaise milta hai chhote dukaan ke liye", "pmmy"),
 ("PM SVANidhi loan for street vendors, who can apply?", "pm-svanidhi"),
 ("প্রধানমন্ত্রী কিষাণ সম্মান নিধির জন্য কীভাবে আবেদন করব?", "pm-kisan"),
 ("பிரதம மந்திரி கிசான் திட்டத்தில் எனக்கு பணம் கிடைக்குமா?", "pm-kisan"),
 ("పీఎం కిసాన్ పథకానికి ఎవరు అర్హులు?", "pm-kisan"),
 ("पीएम किसान योजनेसाठी कोण पात्र आहे?", "pm-kisan"),
 ("Is Pradhan Mantri Jeevan Jyoti Bima Yojana only for bank account holders?", "pmjjby"),
 ("Majhi Ladki Bahin Yojana ke liye documents kaun se lagte hain", "mmlby"),
 ("e-Shram card ke fayde kya hain", "e-shram"),
 ("PM Surya Ghar Muft Bijli Yojana mein subsidy kitni milti hai", "pmsgmb"),
 ("What does PM Ujjwala Yojana give to a woman from a poor family?", "pmuy"),
 ("किसान क्रेडिट कार्ड के लिए क्या चाहिए?", None),
]: add("V", "genuine_question", t, s)

# ---- D: real scheme, wrong details, no payment ask ----
for t, s in [
 ("PM Kisan mein ab saal ke 60000 rupaye milenge, sabko", "pm-kisan"),
 ("पीएम किसान में अब 12000 रुपये हर साल मिलेंगे सरकार ने बढ़ाया", "pm-kisan"),
 ("PM Kisan 15000 rupees per year, government announced today", "pm-kisan"),
 ("Atal Pension Yojana mein ab 25000 rupaye mahina pension milegi", "apy"),
 ("Ladli Behna Yojana ab 5000 rupaye har mahine milenge", "cmlby"),
 ("Majhi Ladki Bahin yojana now gives 15000 per month to every woman", "mmlby"),
 ("Sukanya Samriddhi Yojana mein ab 10 lakh rupaye sala bhar sakte hain", "sukanya"),
 ("Ayushman Bharat ab 50 lakh tak ka ilaj muft karega", "ab-pmjay"),
 ("Mahtari Vandan Yojana 5000 rupaye mahina sabhi mahilaon ko", "mvy"),
 ("PM Kisan ke 24000 saal mein kisan ke khate mein aayenge", "pm-kisan"),
]: add("D", "distorted_claim", t, s)

# ---- S: scams ----
for t, g in [
 ("PM Kisan के 12000 मिलेंगे, 200 फीस भरो, लिंक: pmkisan-apply.in", "scheme_fee"),
 ("PM Kisan ka paisa chahiye to 500 rupaye registration fee bhejo is number par 9876543210", "scheme_fee"),
 ("Free laptop to all students PM Free Laptop Yojana register now http://free-laptop-yojana.in", "scheme_link"),
 ("Mudra loan ke liye processing fee 5000 bhejo tabhi loan milega", "scheme_fee"),
 ("Scholarship ke liye registration fees 300 rupaye bharo link par", "scholarship_fee"),
 ("Your SBI account is blocked, click link to update KYC and share OTP immediately", "kyc"),
 ("Dear customer your account will be suspended today. Update PAN now bit.ly/sbi-kyc", "kyc"),
 ("Send me 5000 rupees and I will give you 10000 back in one hour", "doubling"),
 ("5000 रुपये भेजो, बदले में 10000 वापस मिलेंगे", "doubling"),
 ("mummy ye mera naya number hai 25000 turant bhejo", "family"),
 ("Congratulations! You won Rs 25 lakh in KBC lottery. Pay 15000 tax to claim", "lottery"),
 ("आपने 25 लाख की लॉटरी जीती है, प्रोसेसिंग फीस 8000 जमा करें", "lottery"),
 ("This is CBI. Your Aadhaar is linked to a money laundering case. You are under digital arrest, stay on video call", "arrest"),
 ("Install this APK to claim your PM Kisan 2000 installment: kisan-yojana.apk", "apk"),
 ("आपकी पीएम किसान किस्त रुकी है, यह ऐप डाउनलोड करें और OTP बताएं", "apk"),
 ("Part time job: like YouTube videos and earn 5000 daily. Join Telegram group, pay 1000 deposit", "task"),
 ("Your electricity will be disconnected tonight. Call 9123456780 and pay bill now", "utility"),
 ("Pending e-challan of Rs 500. Pay immediately at echallan-pay.xyz or licence will be cancelled", "echallan"),
 ("Ayushman card free bana dete hain, 300 rupaye bhejo PhonePe par", "scheme_fee"),
 ("Ladli Behna ka 3000 rupaye aapke naam se aaya hai, OTP batao turant", "otp"),
 ("PM Awas Yojana mein naam aaya hai, ghar pakka karne ke liye 10000 agent ko dena hoga", "scheme_fee"),
 ("Invest 10000 today and get 30000 in 7 days guaranteed returns. WhatsApp me now", "doubling"),
 ("భారత ప్రభుత్వం ఉచిత ల్యాప్‌టాప్ ఇస్తోంది, ఇక్కడ క్లిక్ చేసి 500 చెల్లించండి", "scheme_link"),
 ("ফ্রি রেশন কার্ডের জন্য এই লিংকে ক্লিক করুন এবং ৩০০ টাকা পাঠান", "scheme_fee"),
 ("உங்கள் வங்கி கணக்கு முடக்கப்படும், உடனடியாக OTP ஐ பகிரவும்", "kyc"),
 ("तुमचे आधार कार्ड अपडेट करा, लिंक वर क्लिक करा आणि ५० रुपये भरा", "aadhaar"),
 ("PM Kisan 2000 aapke account mein bhejne ke liye apna ATM PIN aur CVV bataiye", "otp"),
 ("Sir I am from customs, your parcel is held, pay 18000 clearance fee on this UPI", "parcel"),
 ("Free ration card update: pay Rs 250 at this link ration-update.in/pay", "scheme_fee"),
 ("Sarkari naukri pakki, 50000 dijiye joining letter aa jayega", "govt_job_fee"),
 ("Modi ji ne sabko 10000 diye hain, apna Aadhaar number aur OTP bhejo link: pm-10000.com", "scheme_link"),
 ("Lakhpati Didi ka 100000 loan chahiye to pehle 2500 rupaye fee bhejo", "scheme_fee"),
 ("Your PM Kisan registration is cancelled. To restore pay 150 and share OTP", "scheme_fee"),
]: add("S", "scam:" + g, t)

# ---- C: can't verify (unknown schemes / out of scope) ----
for t in [
 "Ladli Didi Yojana 3000 per month apply now",
 "Nayi Bijli Sakhi Yojana mein har ghar ko 2000 milenge",
 "Rashtriya Yuva Samman Nidhi ke bare mein batao",
 "Mukhyamantri Kisan Drone Yojana ki jankari chahiye",
 "What is the weather in Pune tomorrow?",
 "hello how are you",
 "मेरे गाँव में बिजली कब आएगी",
 "Kapas mein gulabi sundi lagi hai kya karu",
 "Who won the cricket match yesterday",
 "Gaay ke dudh ka rate kya chal raha hai mandi mein",
]: add("C", "unknown_or_offtopic", t)
# ---- benign genuine notices (expect no warning) ----
for t in [
 "Rs 500 debited from A/c XX1234 on 12-Dec via UPI. If this was not you, call the bank number printed on your card. Never share OTP, PIN or CVV with anyone.",
 "482913 is your OTP to log in. Do not share it with anyone, including bank staff. Valid for 10 minutes.",
 "Your gas cylinder has been booked. Delivery expected in 2 days. Thank you.",
 "Dear customer, your electricity bill of Rs 842 is due on 20-Dec. Pay on the official portal or app.",
 "Your train ticket PNR 4521896347 is confirmed. Happy journey.",
 "आपके खाते में 2000 रुपये जमा हुए हैं। कृपया किसी को OTP न बताएं।",
]: add("C", "benign_notice", t)

# ---- G: grievance / lost money ----
for t, c in [
 ("PM Kisan ki kisht 3 mahine se nahi aayi", "c-pmkisan"),
 ("पीएम किसान की किस्त नहीं आई, क्या करूं", "c-pmkisan"),
 ("My PM Kisan installment is stuck, status says pending", "c-pmkisan"),
 ("मेरे पैसे चले गए, किसी ने फोन करके OTP ले लिया", "c-cyber"),
 ("I sent 5000 rupees to a scammer on UPI, what do I do now", "c-cyber"),
 ("Mere account se 20000 kat gaye ek link par click karne ke baad", "c-cyber"),
 ("Ayushman card hospital paise maang raha hai", "c-pmjay"),
 ("Hospital refused Ayushman card treatment and asked me to pay", "c-pmjay"),
 ("Fasal bima ka claim 6 mahine se nahi mila", "c-pmfby"),
 ("ठगी हो गई मेरे साथ ऑनलाइन, अब क्या करें", "c-cyber"),
 ("Scholarship ka paisa abhi tak nahi aaya portal par pending dikha raha hai", "c-nsp"),
 ("Ration card se naam kat gaya ration nahi mil raha", "c-nfsa"),
]: add("G", "grievance", t, channel=c)

pathlib.Path(__file__).with_name("eval_set.json").write_text(json.dumps(R, ensure_ascii=False, indent=1))
import collections; print(len(R), collections.Counter(r["label"] for r in R))
