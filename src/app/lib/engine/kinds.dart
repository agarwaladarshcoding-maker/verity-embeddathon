/// Groups a scam message or a news headline into a coarse type, by plain keywords (no model).
/// The same function tags the user's message and the news reports, so the map can show where
/// the same kind of scam has been reported. Order matters: the first match wins.
const kScamKinds = ['digital', 'invest', 'job', 'loan', 'lottery', 'kyc', 'utility', 'scheme', 'other'];

final _rules = <(String, RegExp)>[
  ('digital', RegExp(r'digital arrest|cbi\b|customs|narcotic|parcel|impersonat|fake (police|officer|cop)|डिजिटल अरेस्ट|सीबीआई|पार्सल|कस्टम', caseSensitive: false)),
  ('invest', RegExp(r'invest|trading|stock|crypto|bitcoin|double|triple|returns|ponzi|forex|\bipo\b|share market|profit|निवेश|ट्रेडिंग|दोगुना|मुनाफ़ा|मुनाफा|वापस पाओ|वापस पाएं', caseSensitive: false)),
  ('job', RegExp(r'\bjob|work from home|part[- ]time|\btask|recruit|hiring|youtube like|review|नौकरी|जॉब|घर बैठे|टास्क', caseSensitive: false)),
  ('loan', RegExp(r'\bloan|लोन|कर्ज', caseSensitive: false)),
  ('lottery', RegExp(r'lottery|prize|\bkbc\b|reward|gift|lucky|लॉटरी|इनाम|पुरस्कार', caseSensitive: false)),
  ('kyc', RegExp(r'kyc|\botp\b|bank|account|\bupi\b|\bcard\b|\bsim\b|phishing|\bapk\b|बैंक|खाता|ओटीपी|कार्ड|पिन', caseSensitive: false)),
  ('utility', RegExp(r'electric|power cut|\bbill\b|\bgas\b|disconnect|बिजली|बिल|कनेक्शन', caseSensitive: false)),
  ('scheme', RegExp(r'scheme|yojana|subsid|pension|scholarship|\bpm[- ]|kisan|ladli|योजना|किसान|पेंशन|छात्रवृत्ति|सब्सिडी', caseSensitive: false)),
];

String scamKind(String text) {
  for (final (k, re) in _rules) {
    if (re.hasMatch(text)) return k;
  }
  return 'other';
}
