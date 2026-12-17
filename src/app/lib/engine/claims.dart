// Component 2: deterministic claim extraction. No model, no network.
// Turns a message into amounts, links, phone numbers and risk flags.

/// Maps digits of every Indian script (and Arabic-Indic) to ASCII.
String normalizeDigits(String s) {
  const starts = [
    0x0966, // Devanagari
    0x09E6, // Bengali / Assamese
    0x0A66, // Gurmukhi
    0x0AE6, // Gujarati
    0x0B66, // Odia
    0x0BE6, // Tamil
    0x0C66, // Telugu
    0x0CE6, // Kannada
    0x0D66, // Malayalam
    0x0660, // Arabic-Indic
    0x06F0, // Persian
    0x1C50, // Ol Chiki
    0xABF0, // Meetei Mayek
  ];
  final b = StringBuffer();
  for (final r in s.runes) {
    var out = r;
    for (final st in starts) {
      if (r >= st && r < st + 10) {
        out = 0x30 + (r - st);
        break;
      }
    }
    b.writeCharCode(out);
  }
  return b.toString();
}

/// Risk flags. Names follow data/registry/scam_patterns.json.
class Flag {
  static const moneyFirst = 'R_MONEY_FIRST';
  static const feeForFree = 'R_FEE_FOR_FREE_SCHEME';
  static const otpPin = 'R_OTP_PIN';
  static const urgency = 'R_URGENCY';
  static const linkNotOfficial = 'R_LINK_NOT_OFFICIAL';
  static const apk = 'R_APK';
  static const prize = 'R_PRIZE';
  static const returnPromise = 'R_RETURN_PROMISE';
  static const contactUnofficial = 'R_CONTACT_UNOFFICIAL';
  static const earnPromise = 'R_EARN_PROMISE';
  static const newNumber = 'R_NEW_NUMBER';
  static const jobBait = 'R_JOB_BAIT';
  static const disconnect = 'R_DISCONNECT_THREAT';
  static const coercion = 'R_COERCION'; // digital arrest / contacts-blackmail style threats
  static const riskyTld = 'R_RISKY_TLD'; // link on a domain ending government sites never use
}

class LinkInfo {
  final String raw, host;
  final bool govDomain; // *.gov.in, *.nic.in, *.gov
  const LinkInfo(this.raw, this.host, this.govDomain);
}

class Claims {
  final String text; // digit-normalised, lower-cased
  final List<int> amounts; // rupee amounts found (e.g. 12000)
  final List<LinkInfo> links;
  final List<String> phones;
  final Set<String> flags; // Flag.* before link officiality is known
  final bool lostMoney, notReceived, asksAboutEligibility, monthly, feeWord;
  const Claims(this.text, this.amounts, this.links, this.phones, this.flags,
      {this.lostMoney = false, this.notReceived = false, this.asksAboutEligibility = false, this.monthly = false, this.feeWord = false});
}

// ---------- keyword tables (multi-script; extend as the registry grows) ----------
final _fee = RegExp(
    r'(\bfees?\b|\d ?(rupaye|rupay|rupees|rs\.?|रुपये|रुपए|₹)? ?(lagenge|lagega|lagegi|लगेंगे|लगेगा|लगेगी)|dene (honge|padenge|hain|hoga)|dena (hai|padega|hoga)|देने (होंगे|पड़ेंगे|हैं)|\bentry ?(fee|charges?)?:? ?(rs\.?|₹)? ?\d{3,}|bharein|bhej do|bhej de|bhej dijiye|भेज दो|भेज दीजिए|भेज दे|डाल दो|ट्रांसफर करें|\brecharge\b|रिचार्ज|\bcharges?\b|processing|registration|deposit|advance|\bpay\b|\bsend\b|transfer|bhejo|bhejiye|bhejein|bharo|bhariye|jama karo|jama kar|dena hoga|dena padega|dijiye|dedo|de do|'
    r'(?<![\u0900-\u097F])दें(?![\u0900-\u097F])|फीस|शुल्क|भरो|भरें|भरिए|भेजो|भेजिए|भेजें|जमा (करें|करो|कराएं|करना)|देना होगा|देना पड़ेगा|दीजिए|दीजिये|रजिस्ट्रेशन|प्रोसेसिंग|'
    r'చెల్లించండి|செலுத்துங்கள்|செலுத்த|পরিশোধ|ચૂકવો|ಪಾವತಿಸಿ|അടയ്ക്കുക|ادا کریں|'
    r'ফি|পাঠান|জমা|கட்டணம்|அனுப்ப|రుసుము|పంపండి|భరించండి|ફી|મોકલો|ભરો|भरा|पाठवा|ଫି|ପଠାନ୍ତୁ|ਫੀਸ|ਭੇਜੋ|ಶುಲ್ಕ|ಕಳುಹಿಸಿ|ഫീസ്|അയയ്ക്കുക|فیس|بھیجیں|جمع)',
    caseSensitive: false);
final _coerce = RegExp(
    r'(digital(ly)? arrest|डिजिटल (अरेस्ट|गिरफ्त)|ডিজিটাল (অ্যারেস্ট|গ্রেপ্তার)|டிஜிட்டல் (அரெஸ்ட்|கைது)|డిజిటల్ అరెస్ట్|ડિજિટલ અરેસ્ટ|'
    r'(cbi|narcotics|customs|ncb|trai|cyber ?crime branch|police|ed officer).{0,70}(parcel|arrest|warrant|drugs|illegal)|(parcel|पार्सल).{0,40}(seiz|pakda|पकड़ा|जब्त)|'
    r'(send|forward|share|message|bhej|sent).{0,30}(all )?(your |tumhare |aapke )?contacts|contacts ko (message|bhej|sms)|(कॉन्टैक्ट|संपर्क)\w* को (मैसेज|भेज)|'
    r'(video|वीडियो).{0,12}(call|कॉल).{0,30}(रहें|stay|रहो)|stay on (the )?(video )?call)',
    caseSensitive: false);
final _otp = RegExp(r'(\botp\b|(code|कोड).{0,25}(bata|बता|share|read out|sunao|bol\b|बोल)|(gave|shared|told|sent|read out) (him|her|them|someone|the caller|a man|a stranger).{0,20}(otp|pin|password|code)|ओटीपी (लेकर|ले लिया)|\b(6|six|4|four)[- ]?digit (code|number|pin)|(verification|security|confirmation) code|code (sent|received|that came|which came) (on|to) your (phone|mobile)|\bpin\b|\bcvv\b|password|ओटीपी|पिन|পিন|ஓடிபி|ఓటీపీ|ઓટીપી|ಓಟಿಪಿ|ഒടിപി|او ٹی پی|اوٹی پی|ওটিপি|ਓਟੀਪੀ|ଓଟିପି)', caseSensitive: false);
/// A one-time code that is a hand-over code for a ride or delivery ("OTP 4821 for your Uber ride, share it with the driver").
/// It only clears the OTP flag when nothing else in the message looks like a scam (see extractClaims).
final _handoverOtp = RegExp(
    r"(\b(ride|trip|delivery|order|pickup|pick-up|start|drop|journey) otp\b|otp (to|for) (start|begin|board|complete|confirm|receive|hand ?over)( your| the)? (ride|trip|delivery|order|journey|parcel|package)|otp for (your )?(ola|uber|rapido|namma yatri|blusmart|meru|zomato|swiggy|blinkit|zepto|bigbasket|dunzo|porter|dominos|amazon|flipkart|myntra|instamart)\b.{0,30}(ride|trip|cab|auto|delivery|order)|(share|give|tell|show|hand) (it|this|the otp|the code|otp|this code|the number).{0,25}(with|to) (the |your |our )?(driver|captain|rider|pilot|delivery (partner|executive|agent|boy|person|associate)|courier)|(driver|captain|rider|pilot|delivery (partner|executive|agent|person|associate)) (will|may|can) (ask|need|request).{0,20}(otp|code))",
    caseSensitive: false);
final _feeWord = RegExp(r'(\bfees?\b|\bcharges?\b|processing|registration|verification|\btax\b|\bgst\b|insurance|stamp duty|शुल्क|फीस|चार्ज|टैक्स|कर जमा|ফি|கட்டணம்|రుసుము|ફી|ಶುಲ್ಕ|ഫീസ്|ਫੀਸ|ଫି|فیس)', caseSensitive: false);
final _payChannel = RegExp(
    r'((phone ?pe|गूगल ?पे|फोन ?पे|ఫోన్\u200c?పే|ఫోన్ ?పే|ફોન ?પે|ফোন ?পে|ಫೋನ್ ?ಪೇ|ഫോൺ ?പേ|ਫੋਨ ?ਪੇ|google ?pay|gpay|paytm|पेटीएम|upi|यूपीआई) ?(kar|karo|karein|करा|करें|करो|कीजिए|पर|se|से|number|नंबर|no\.?|చేయండి|કરો|করুন|ಮಾಡಿ|ചെയ്യുക|ਕਰੋ)|(pay|send|transfer) (it )?(on|via|through|to) (phone ?pe|google ?pay|gpay|paytm|upi))',
    caseSensitive: false);
final _earn = RegExp(
    r'((earn|kamao|kamaye|कमाओ|कमाएं|कमाइए|சம்பாதியுங்கள்|సంపాదించండి|કમાઓ|ಗಳಿಸಿ|ਕਮਾਓ|উপার্জন করুন).{0,40}(daily|per day|a day|every day|roz|rozana|रोज|प्रतिदिन|दिन)|(daily|per day|roz|रोज).{0,25}(earn|kamao|कमाओ|कमाएं))',
    caseSensitive: false);
final _jobBait = RegExp(r'(recruitment|bharti|भर्ती|vacancy|naukri|नौकरी|joining letter|appointment letter|selection|चयन|job offer)', caseSensitive: false);
final _disconnect = RegExp(
    r'(disconnect|connection .{0,12}(cut|kat|band|block)|(cut|kat) (ho )?(jayega|jaayega|hoga)|कट जाएगा|कट जायेगा|कनेक्शन (कट|बंद)|सेवा बंद|will be (cut|blocked|suspended|deactivated|closed|disconnected))',
    caseSensitive: false);
final _newNumber = RegExp(r'(new number|naye number|naya number|नए नंबर|नया नंबर|नये नंबर|புதிய எண்|కొత్త నంబర్|નવા નંબર|ಹೊಸ ಸಂಖ್ಯೆ|പുതിയ നമ്പർ|ਨਵੇਂ ਨੰਬਰ)', caseSensitive: false);
final _monthly = RegExp(
    r'(per month|a month|every month|each month|monthly|every (two|2|three|3) months|har (do|teen) ?mahine|हर (दो|तीन) महीने|दो महीने (में|पर)|per week|weekly|har hafte|हर हफ्ते|har ?mahine|prati ?mah|हर महीने|प्रति माह|मासिक|প্রতি মাসে|মাসে|மாதம்|ప్రతి నెల|నెలకు|દર મહિને|ತಿಂಗಳಿಗೆ|മാസം|ਹਰ ਮਹੀਨੇ|ମାସକୁ|ہر مہینے|महिनाभर|दरमहा)',
    caseSensitive: false);
final _urgent = RegExp(
    r'(urgent|aaj raat|tonight|आज रात|immediately|last date|within \d+ ?(hours?|hrs|minutes|mins)|expires?|turant|jaldi|abhi|today only|'
    r'तुरंत|जल्दी|आज ही|अभी|फौरन|24 ?घंटे|तत्काल|এখনই|তাড়াতাড়ি|உடனடியாக|వెంటనే|તાત્કાલિક|ತಕ್ಷಣ|ഉടനെ|فوری)',
    caseSensitive: false);
final _apk = RegExp(r'(\.apk\b|\bapk\b|install (the )?app|download (the )?app|anydesk|teamviewer|एपीके|ऐप इंस्टॉल|ऐप डाउनलोड)', caseSensitive: false);
final _prize = RegExp(r'(lottery|\bbonus\b|cashback|बोनस|বোনাস|போனஸ்|బోనస్|બોનસ|ಬೋನಸ್|ബോണസ്|you (have )?won|prize|lucky draw|jackpot|kbc|लॉटरी|इनाम|जीते हैं|जीता है|पुरस्कार|লটারি|பரிசு|లాటరీ|લોટરી|ಲಾಟರಿ|ലോട്ടറി)', caseSensitive: false);
final _returnPromise = RegExp(
    r'(double|triple|guarantee[d]?|assured returns?|100% ?(safe|return)|wapas|vapas|'
    r'दोगुना|तिगुना|गारंटी|वापस|डबल|মুনাফা|দ্বিগুণ|இரட்டிப்பு|రెట్టింపు|બમણા|ದುಪ್ಪಟ್ಟು|ഇരട്ടി)',
    caseSensitive: false);
final _contactUnofficial = RegExp(r'(whatsapp|telegram|wa\.me|t\.me|व्हाट्सएप|टेलीग्राम)', caseSensitive: false);
final _lost = RegExp(
    r'((was|been|got|am|i was|were) (cheated|defrauded|duped|conned)|(took|taking|collected|taken) (rs\.?|rupees|₹)? ?\d[\d,]* from me|not answering (my )?calls|(रुपये|रुपए|रुपया|rupees|rs\.?|₹|টাকা|ரூபாய்|రూపాయలు|రూపాయ|રૂપિયા|ರೂಪಾಯಿ|രൂപ).{0,24}(काढले|काढून|काढ्या|કાઢી|કપાઈ|எடுக்கப்பட்|சரிய|పోయా|సరిగ్గా|সরিয়ে|তুলে|কেটে|ಹೋಗಿ|നഷ്ട|ਕਢਵਾ|نکال)|(खात्यातून|खाते से|ખાતામાંથી|கணக்கில் இருந்து|ఖాతా నుండి|অ্যাকাউন্ট থেকে|ব্যাংক থেকে|ಖಾತೆಯಿಂದ|അക്കൗണ്ടിൽ നിന്ന്).{0,30}(काढ|निकाल|कट|કાઢ|કપા|எடுக்க|పోయ|తీస|সরি|তুল|কেট|ತೆಗೆ|പോയ|എടുത്)|(withdrew|withdrawn|took|taken|transferred|debited|deducted|stolen|siphoned).{0,40}(from|out of) my (bank |jan dhan |savings |sbi |post office )?(account|wallet|card)|lost (rs\.?|₹|inr|rupees|\d)|नहीं उठाता|फोन नहीं उठा|nahi uthata|(chale|chala) (gaye|gaya|gayi)|mere naam se .{0,20}(loan|card|sim)|(loan|card|sim) .{0,20}in my name|তুলে নিয়েছে|তুলে নিল|প্রতারক|போய்விட்டது|போய்விட்டன|പണം പോയി|డబ్బులు పోయాయి|ಹಣ ಹೋಯಿತು|nikal (liye|liya|gaye|gaya)|उड़ा (लिए|लिये|लिया)|ठगों ने|ठग ने|disappeared|vanished|wrong (bank )?account|(has|have) been (debited|deducted|withdrawn)|(debited|deducted) from my|without my (knowledge|consent|permission)|used my aadhaar|kisi ne .{0,25}(nikal|kat|le liye)|clicked a link and|(is|are|was|were) gone|cannot withdraw|can.?t withdraw|unable to withdraw|निकाल लिए|निकाल लिये|खाते से .{0,12}(निकल|कट)|गायब हो|cheated me|paid .{0,30}(fake|fraud)|(fake|fraud) .{0,20}(agent|company|person|caller)|not picking up|switched off his|took .{0,25} from my account|(money|amount|rs\.?|rupees).{0,25}(stolen|was taken|got taken|withdrawn without)|ठग लिया|ठग लिए|ठगी|(पैसे|रुपये|रुपए|रकम).{0,12}(चले गए|कट गए|उड़ गए|निकल गए)|পাঠিয়ে.{0,20}প্রতারিত|টাকা কেটে নিয়েছে|பணம் எடுக்கப்பட்டது|மோசடி செய்தனர்|డబ్బు తీసేశారు|మోసం చేశారు|पैसे गेले|फसवणूक झाली|પૈસા કપાઈ ગયા|છેતરપિંડી થઈ|'
    r'sent .{0,30}(to|a) (a )?(scammer|fraudster|cheat)|scammer|fraudster|kat gaye|kat gaya|कट गए|कट गया|ठग ने|ठगा गया|lost (my )?money|money (is )?(gone|lost|debited|deducted)|got cheated|cheated|scammed|fraud (happened|with me)|paise (chale|kat) gaye|'
    r'पैसे चले गए|पैसे कट गए|ठगी हो गई|धोखा हो गया|पैसे कट|ঠকে গেছি|টাকা চলে গেছে|பணம் போய்விட்டது|డబ్బు పోయింది|પૈસા જતા રહ્યા|ಹಣ ಹೋಗಿದೆ|പണം നഷ്ടപ്പെട്ടു|پیسے چلے گئے)',
    caseSensitive: false);
final _notReceived = RegExp(
    r'(not (yet )?(reached|arrived)|stopped (coming|paying|arriving)|has stopped|refus(es|ed|ing) to|not (giving|releasing|disbursing|paying)|charged me|pay (him|her|them) something|extra (money|paise|payment)|mang (raha|rahi|rahe)|nahi (aaye|aae|mili|mile|mila)|పడలేదు|(where|whom|who).{0,30}(complain|complaint|grievance|contact|report)|(complain|complaint|grievance).{0,20}(where|whom|kahan|kahaan)|which office|(शिकायत|तक्रार|ফিরিয়াদ|অভিযোগ|புகார்|ఫిర్యాదు|ફરિયાદ|ದೂರು|പരാതി|ਸ਼ਿਕਾਇਤ|شکایت|complaint).{0,22}(कहाँ|कहां|किसे|कुठे|कोणाला|কোথায়|কাকে|எங்கே|யாரிடம்|ఎక్కడ|ఎవరికి|ఎవరిని|ક્યાં|કોને|ಎಲ್ಲಿ|ಯಾರಿಗೆ|എവിടെ|ആരോട്|ਕਿੱਥੇ|کہاں|kahan|kahaan)|(कहाँ|कहां|कुठे|কোথায়|எங்கே|ఎక్కడ|ક્યાં|ಎಲ್ಲಿ|എവിടെ|ਕਿੱਥੇ|کہاں).{0,14}(शिकायत|तक्रार|অভিযোগ|புகார்|ఫిర్యాదు|ફરિયાદ|ದೂರು|പരാതി|ਸ਼ਿਕਾਇਤ|شکایت)|(ఎవరిని|யாரிடம்|कोणाला|किसे|किससे|ಯಾರನ್ನು) ?(అడగాలి|கேட்பது|विचारू|पूछूँ|पूछें|ಕೇಳಬೇಕು)|never (reached|arrived)|did not reach|bribe|\brishwat\b|\bghoos\b|रिश्वत|घूस|ঘুষ|லஞ்சம்|లంచం|લાંચ|ಲಂಚ|കൈക്കൂലി|लाच\b|(asking|asked|demanding|demanded) (for )?(money|cash|a bribe|extra)|(पैसे|रुपये) माँग|డబ్బులు అడుగ|డబ్బు అడుగ|টাকা চাইছে|பணம் கேட்கிறார்|entry (nahi|not)|nahi (hui|hua|hue)\b|नहीं (हुई|हुआ|हुए)\b|not (been )?updated|taal rahe|টাল|আসছে না|আসছেনা|வரவில்லை|வருவதில்லை|வரலை|വരുന്നില്ല|వస్తలేదు|రావట్లేదు|ruk gay[ai]|ruka hua|ruki hui|नाम काट|मना कर दिया|refus(ed|ing) to (treat|give|provide)|(manga|maanga|mangi|mangte) (hai|hain|rahe|raha)|wrong .{0,12}account|cancel+ed without|name (was )?(deleted|removed)|removed from the list|no (grain|ration)|aana band|aa nahi rah|आना बंद|नहीं आ रह|मिळालेले नाहीत|not (yet )?(received|credited|come)|(haven.?t|have not|has not|did not|didn.?t) (received|got|get|receive)|not been (credited|received|paid|released)|yet to (receive|be credited)|'
    r'जमा नहीं|नहीं मिल रह|नहीं मिले|नहीं आये|नहीं आए|नाम कट|नाम हट|'
    r'आले नाहीत|आले नाही|आला नाही|आली नाही|मिळाले नाहीत|मिळाले नाही|मिळाला नाही|मिळाली नाही|जमा झाले नाहीत|'
    r'আসেনি|পাইনি|পাচ্ছি না|জমা হয়নি|கிடைக்கவில்லை|வந்து சேரவில்லை|வரலை|జమ కాలేదు|అందలేదు|రావడం లేదు|'
    r'આવ્યું નથી|આવી નથી|આવ્યો નથી|મળ્યા નથી|મળ્યું નથી|જમા થયા નથી|ಜಮೆ ಆಗಿಲ್ಲ|ಸಿಕ್ಕಿಲ್ಲ|കിട്ടിയിട്ടില്ല|കിട്ടിയില്ല|ലഭിച്ചില്ല|ലഭിച്ചിട്ടില്ല|'
    r'ਨਹੀਂ ਆਈ|ਨਹੀਂ ਆਇਆ|ਨਹੀਂ ਆਏ|ਨਹੀਂ ਮਿਲਿਆ|ਨਹੀਂ ਮਿਲੀ|ਨਹੀਂ ਮਿਲੇ|ଆସିନାହିଁ|ମିଳିନାହିଁ|ଆସି ନାହିଁ|ମିଳି ନାହିଁ|ଜମା ହୋଇନାହିଁ|'
    r'نہیں مل رہا|نہیں مل رہی|نہیں آئی|نہیں آیا|आएको छैन|आएन|पाएको छैन|पाएन|पाइएन|نہیں ملی|نہیں ملا|نہیں ملے|অহা নাই|পোৱা নাই|পোৱা নাছিল|'
    r'nahi aay[ai]|nahin aay[ai]|nahi mila|nahi mil raha|nahi mil rahi|naam kat|stuck|pending|rejected|refused|denied|asked me to pay|maang raha|maang rahe|maang rahi|मांग रहा|माँग रहा|मांग रहे|मना कर|नाम कट|'
    r'(?<!समझ )(नहीं आई|नहीं आया)|नहीं मिला|नहीं मिली|अटकी|अटका|रुकी|रुका|पैसा नहीं|किस्त नहीं|আসেনি|வரவில்லை|రాలేదు|આવ્યા નથી|ಬಂದಿಲ್ಲ|വന്നില്ല)',
    caseSensitive: false);
final _eligibility = RegExp(
    r'(eligib|எப்படி|ఎలా |কীভাবে|કેવી રીતે|ಹೇಗೆ|എങ്ങനെ|ਕਿਵੇਂ|कैसे|कसे |can i (get|apply)|where (to|do i|can i) (apply|register|enroll)|kahan (apply|se apply|aavedan)|कहाँ (आवेदन|अप्लाई)|कहां (आवेदन|अप्लाई)|कुठे (अर्ज|अर्ज करायचा)|কোথায় (আবেদন|আবেদন করব)|எங்கே விண்ணப்ப|ఎక్కడ (దరఖాస్తు|అప్లై)|ક્યાં (અરજી|અપ્લાય)|ಎಲ್ಲಿ (ಅರ್ಜಿ|ಅಪ್ಲೈ)|എവിടെ (അപേക്ഷ|അപേക്ഷി)|ਕਿੱਥੇ (ਅਰਜ਼ੀ|ਅਪਲਾਈ)|milega|mil sakta|kaise (apply|milega)|how (to|do i) apply|kya .* milega|am i|'
    r'मिलेगा|मिल सकता|कैसे (मिलेगा|आवेदन)|पात्र|योग्य|क्या मुझे|আমি কি পাব|கிடைக்குமா|వస్తుందా|મળશે|ಸಿಗುತ್ತದೆ|കിട്ടുമോ)',
    caseSensitive: false);
final _negation = RegExp(
    r"(no ([a-z]+ (or|and) )?(fee|fees|charge|charges|payment)|without (any )?(fee|fees|charge|charges)|free of charge|no need to pay|कोई (फीस|शुल्क|चार्ज) नहीं|बिना (किसी )?(फीस|शुल्क)|never|do not|don't|dont|not share|won't|will not|no one|nobody|kabhi nahi|kabhi nahin|mat |"
    r'कभी नहीं|कभी न|(?<![\u0900-\u097F])(न करें|न बताएं|न बताना|न बताये|न दें)|मत बताएं|नहीं बताएं|नहीं देना|किसी को न|do not tell|don.t tell|never tell|kisi ko nahi|kisi ko na|नहीं माँगता|नहीं मांगता|नहीं माँगती|नहीं मांगती|मत |किसी को नहीं|साझा न|শেয়ার করবেন না|பகிர வேண்டாம்|పంచుకోవద్దు|શેર ન કરો|ಹಂಚಿಕೊಳ್ಳಬೇಡಿ|പങ്കിടരുത്|شیئر نہ)',
    caseSensitive: false);

/// Endings that government sites do not use but scam pages often do.
final _riskyTldRe = RegExp(r'\.(xyz|top|online|site|club|live|shop|icu|click|link|buzz|work|cfd|sbs|vip|fun|store|apk)$');

final _urlRe = RegExp(
    r'((?:https?://|www\.)[^\s<>"।]+|\b[a-z0-9][a-z0-9-]*(?:\.[a-z0-9-]+)*\.(?:in|com|xyz|co|net|info|online|app|org|ly|me|link|site|top|club|shop|live|apk|gov|nic)(?:/[^\s<>"।]*)?)',
    caseSensitive: false);
final _phoneRe = RegExp(r'(?<!\d)(?:\+?91[\s-]?)?[6-9]\d{9}(?!\d)');
final _num = RegExp(r'\d[\d,]*(?:\.\d+)?');

/// True when [kw] at [start..end) sits inside a negated phrase ("never share OTP").
bool _negatedNear(String t, int start, int end) {
  final from = (start - 40).clamp(0, t.length);
  final to = (end + 40).clamp(0, t.length);
  return _negation.hasMatch(t.substring(from, to));
}

bool _hasUnnegated(RegExp re, String t) {
  for (final m in re.allMatches(t)) {
    if (!_negatedNear(t, m.start, m.end)) return true;
  }
  return false;
}

int? _parseAmount(String numStr, String after) {
  final v = double.tryParse(numStr.replaceAll(',', ''));
  if (v == null || !v.isFinite || v > 1e12) return null; // absurdly long digit strings are not money
  var mult = 1.0;
  final a = after.trimLeft().toLowerCase();
  if (RegExp(r'^(lakh|lac|lakhs|लाख|লক্ষ|லட்சம்|లక్ష|લાખ|ಲಕ್ಷ|ലക്ഷം)').hasMatch(a)) {
    mult = 100000;
  } else if (RegExp(r'^(crore|cr\b|करोड़|करोड|কোটি|கோடி|కోటి|કરોડ|ಕೋಟಿ|കോടി)').hasMatch(a)) {
    mult = 10000000;
  } else if (RegExp(r'^(thousand|k\b|hazar|hazaar|हज़ार|हजार|হাজার|ஆயிரம்|వేల|હજાર|ಸಾವಿರ|ആയിരം)').hasMatch(a)) {
    mult = 1000;
  }
  final out = v * mult;
  return out.isFinite && out < 1e14 ? out.round() : null;
}

Claims extractClaims(String raw) {
  // A pasted novel is not a forward: only the first 20,000 characters are read.
  final t = normalizeDigits(raw.length > 20000 ? raw.substring(0, 20000) : raw).toLowerCase();

  // links first, so their digits are not mistaken for amounts
  final links = <LinkInfo>[];
  var stripped = t;
  for (final m in _urlRe.allMatches(t)) {
    var u = m.group(0)!.replaceAll(RegExp(r'[.,;:!?)]+$'), '');
    var host = u.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'^www\.'), '');
    host = host.split(RegExp(r'[/?#]')).first;
    if (!host.contains('.')) continue;
    final gov = RegExp(r'(\.|^)(gov|nic)\.in$|\.gov$').hasMatch(host) || host.endsWith('.gov.in') || host.endsWith('.nic.in');
    links.add(LinkInfo(u, host, gov));
    stripped = stripped.replaceFirst(m.group(0)!, ' ');
  }
  final phones = _phoneRe.allMatches(stripped).map((m) => m.group(0)!.replaceAll(RegExp(r'\D'), '')).toList();
  for (final p in phones) {
    stripped = stripped.replaceFirst(RegExp(RegExp.escape(p)), ' ');
  }

  final amounts = <int>[];
  for (final m in _num.allMatches(stripped)) {
    final after = stripped.substring(m.end, (m.end + 12).clamp(0, stripped.length));
    final before = stripped.substring((m.start - 6).clamp(0, stripped.length), m.start);
    final a = _parseAmount(m.group(0)!, after);
    if (a == null) continue;
    final hasCur = RegExp(r'(₹|rs\.?|inr|rupee|rupay|रुपये|रुपए|रु\.?|টাকা|ரூபாய்|రూపాయ|રૂપિયા|ರೂಪಾಯಿ|രൂപ)').hasMatch(before + after);
    final hasUnit = after.trimLeft().startsWith(RegExp(r'(lakh|lac|crore|thousand|k\b|hazar|हज़ार|हजार|लाख|करोड़)'));
    // bare numbers count when big enough to be money; small ones need a currency mark
    if (a >= 100 || hasCur || hasUnit) amounts.add(a);
  }

  final flags = <String>{};
  if (links.any((l) => _riskyTldRe.hasMatch(l.host))) flags.add(Flag.riskyTld);
  if (_hasUnnegated(_fee, t) || _hasUnnegated(_payChannel, t)) flags.add(Flag.moneyFirst);
  if (_earn.hasMatch(t)) flags.add(Flag.earnPromise);
  if (_newNumber.hasMatch(t)) flags.add(Flag.newNumber);
  if (_jobBait.hasMatch(t)) flags.add(Flag.jobBait);
  if (_disconnect.hasMatch(t)) flags.add(Flag.disconnect);
  if (_hasUnnegated(_coerce, t)) flags.add(Flag.coercion);
  if (_urgent.hasMatch(t)) flags.add(Flag.urgency);
  if (_apk.hasMatch(t)) flags.add(Flag.apk);
  if (_prize.hasMatch(t)) flags.add(Flag.prize);
  if (_hasUnnegated(_returnPromise, t)) flags.add(Flag.returnPromise);
  if (_contactUnofficial.hasMatch(t)) flags.add(Flag.contactUnofficial);
  // An OTP is an ask unless it is plainly a ride/delivery hand-over code and nothing else in the message is scam-shaped
  // ("share OTP to reschedule your parcel", fees, links and APKs still count).
  if (_hasUnnegated(_otp, t)) {
    final benignHandover = _handoverOtp.hasMatch(t) && links.isEmpty && phones.isEmpty &&
        !flags.contains(Flag.moneyFirst) && !flags.contains(Flag.apk) && !flags.contains(Flag.coercion) &&
        !flags.contains(Flag.prize) && !flags.contains(Flag.disconnect) && !flags.contains(Flag.jobBait) && !_hasUnnegated(_feeWord, t);
    if (!benignHandover) flags.add(Flag.otpPin);
  }

  return Claims(t, amounts, links, phones, flags,
      lostMoney: _lost.hasMatch(t),
      notReceived: _notReceived.hasMatch(t),
      asksAboutEligibility: _eligibility.hasMatch(t),
      monthly: _monthly.hasMatch(t),
      feeWord: _hasUnnegated(_feeWord, t));
}
