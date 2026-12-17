// Component 5: the verdict engine. Rules over (claims, retrieval scores). No generated text.
import 'dart:typed_data';
import 'claims.dart';
import 'corpus.dart';

enum V { verified, distorted, scam, cant, grievance }

/// Every tunable number lives here so the eval harness can sweep them.
class Thresholds {
  double schemeSim; // embedding-only scheme match
  double scamHigh; // scam-minus-legit gap that alone indicates a scam
  double scamMid;
  double scamVeryHigh;
  double fakeSim; // match to a fact-checked fake claim
  double channelSim; // help-channel match for grievance routing
  double scamPoints; // points needed for SCAM-LIKE
  double confirmSim; // embedding-only scheme match strong enough to call a wrong amount
  double verifySim; // embedding-only scheme match strong enough to say VERIFIED (a name match needs none)
  double grievSim; // similarity to the complaint exemplars needed to call a message a complaint
  double grievMargin; // ...and how far it must beat the closest ordinary (legit) message
  Thresholds({
    this.schemeSim = 0.45,
    this.scamHigh = 0.12,
    this.scamMid = 0.05,
    this.scamVeryHigh = 0.18,
    this.fakeSim = 0.62,
    this.channelSim = 0.55,
    this.scamPoints = 3.0,
    this.confirmSim = 0.5,
    this.verifySim = 0.55,
    this.grievSim = 0.64,
    this.grievMargin = -1.0,
  });
}

class Verdict {
  final V v;
  final List<String> reasons; // reason codes, rendered from the strings table
  final String? schemeId, channelId, fakeId, scamType;
  final int? amountClaimed, amountOfficial; // for the "wrong amount" line
  final double scamGap, points, schemeSim;
  final double grievScore, legitTop;
  final bool limited; // true when no embedding was available (rules + aliases only)
  const Verdict(this.v, this.reasons,
      {this.schemeId, this.channelId, this.fakeId, this.scamType, this.amountClaimed, this.amountOfficial,
       this.scamGap = 0, this.points = 0, this.schemeSim = 0, this.grievScore = 0, this.legitTop = 0, this.limited = false});
}

/// Scheme-to-helpline map for "real scheme, but my payment is stuck".
const _schemeChannel = {
  'pm-kisan': 'c-pmkisan',
  'pmfby': 'c-pmfby',
  'pm-jay': 'c-pmjay',
  'ab-pmjay': 'c-pmjay',
  'pm-jay-vay-vandana': 'c-pmjay',
  'e-shram': 'c-eshram',
  'pmay-g': 'c-housing',
  'pmay-u': 'c-housing',
  'nsp': 'c-nsp',
};

bool _isOfficial(LinkInfo l, Map<String, dynamic>? scheme) {
  if (l.govDomain) return true;
  final doms = List<String>.from(scheme?['domains'] ?? []);
  return doms.any((d) => l.host == d || l.host.endsWith('.$d'));
}

final _nowWord = RegExp(r'(இப்போது|இனி|ఇప్పుడు|ఇకపై|এখন|હવે|ಈಗ|ಇನ್ನು|ഇനി|ഇപ്പോൾ|ਹੁਣ|आता|अब|\bab\b|\bnow\b)', caseSensitive: false);
final _changeClaim = RegExp(r'(\bnow (gives?|pays?|provides?|gets?|receives?|covers?|offers?)\b|has been (raised|increased|doubled|hiked|enhanced)|(raised|increased|hiked|enhanced) to|\bab (milega|milenge|milta|milte)\b|अब .{0,40}(मिलेगा|मिलेंगे|मिलते हैं|मिलता है|मिलेगी))', caseSensitive: false);
final _premiumWord = RegExp(r'(premium|प्रीमियम|প্রিমিয়াম|பிரீமியம்|ప్రీమియం|પ્રીમિયમ|ಪ್ರೀಮಿಯಂ|പ്രീമിയം)', caseSensitive: false);

/// Wrong-amount test. Strict for schemes with a clean short list of official amounts;
/// lenient (more than 1.5x the largest) when the registry list is long or noisy.
({int claimed, int official})? amountMismatch(Claims cl, Map<String, dynamic> scheme) {
  final off = List<int>.from((scheme['amounts_inr'] as List? ?? []).map((e) => (e as num).toInt()));
  if (off.isEmpty) return null;
  final maxOff = off.reduce((a, b) => a > b ? a : b);
  // a yearly benefit described as "per month" is a distortion even when the number looks small
  if (cl.monthly && scheme['period'] == 'year') {
    for (final a in cl.amounts) {
      if (a >= 1000 && a * 12 > maxOff * 1.5) return (claimed: a, official: maxOff);
    }
  }
  final minOff = off.reduce((a, b) => a < b ? a : b);
  // A premium is a small number: "premium 500" for a Rs 20 scheme is a distortion even though 500 < 1000.
  if (_premiumWord.hasMatch(cl.text) && off.any((o) => o < 1000)) {
    for (final a in cl.amounts) {
      if (a >= 100 && a < 1000 && !off.contains(a) && a > off.where((o) => o < 1000).reduce((x, y) => x > y ? x : y) * 1.5) {
        return (claimed: a, official: off.where((o) => o < 1000).reduce((x, y) => x > y ? x : y));
      }
    }
  }
  for (final a in cl.amounts) {
    if (a < 1000) continue; // small numbers are fees/ages/dates, handled by the fee rule
    if (off.length <= 3) {
      // monthly -> annual (x12) is only accepted when the scheme has a single official amount
      final ok = off.any((o) => a == o) || (off.length == 1 && a == off.first * 12);
      if (!ok && a > minOff * 2) return (claimed: a, official: maxOff);
    } else if (a > maxOff * 1.5) {
      return (claimed: a, official: maxOff);
    }
  }
  return null;
}

Verdict decide(Corpus c, Claims cl, Float32List? q, {Thresholds? t}) {
  final th = t ?? Thresholds();
  final limited = q == null;

  // ---- 1. which scheme (if any) does the message talk about? ----
  String? schemeId;
  final lex = c.lexicalSchemes(cl.text);
  if (lex.isNotEmpty) {
    schemeId = lex.first;
  }
  double schemeSim = 0;
  List<Hit> topSch = const [];
  if (q != null) {
    topSch = c.topK('schemes', q, 3);
    schemeSim = topSch.first.sim;
    if (schemeId == null && schemeSim >= th.schemeSim) {
      schemeId = topSch.first.id;
    }
  }
  final scheme = schemeId == null ? null : c.schemes[schemeId];

  // ---- 2. retrieval scores ----
  var gap = 0.0, grievSim = 0.0, legitTop = 0.0;
  String? scamType, fakeId;
  Hit? chan;
  if (q != null) {
    final sc = c.topK('scams', q, 3);
    final lg = c.topK('legit', q, 3);
    gap = Corpus.meanSim(sc) - Corpus.meanSim(lg);
    if (c.vecs.containsKey('grievance')) {
      grievSim = Corpus.meanSim(c.topK('grievance', q, 2));
      legitTop = lg.first.sim;
    }
    scamType = c.scams[sc.first.id]?['type'] as String?;
    final fk = c.topK('fakes', q, 1).first;
    if (fk.sim >= th.fakeSim) fakeId = fk.id;
    chan = c.topK('channels', q, 1).first;
  }

  // ---- 3. flags ----
  final flags = {...cl.flags};
  final reasons = <String>[];
  final contributory = scheme?['contributory'] == true;
  final asks = cl.flags.contains(Flag.moneyFirst);
  // a money verb only counts as a demand when it comes with an amount, link or phone
  // For a contributory scheme (Sukanya, APY, PMJJBY) an amount alone is a deposit rule, not a payment demand;
  // it counts only with a payee: a link or a phone number.
  final demand = asks && ((cl.amounts.isNotEmpty && (!contributory || cl.feeWord)) || cl.links.isNotEmpty || cl.phones.isNotEmpty) &&
      !(contributory && cl.asksAboutEligibility);
  final badLink = cl.links.any((l) => !_isOfficial(l, scheme));
  if (badLink) flags.add(Flag.linkNotOfficial);
  if (demand && scheme != null) flags.add(Flag.feeForFree);

  var pts = 0.0;
  if (cl.flags.contains(Flag.otpPin)) { pts += 3; reasons.add('rOtp'); }
  if (cl.flags.contains(Flag.apk)) { pts += 3; reasons.add('rApk'); }
  if (cl.flags.contains(Flag.coercion)) { pts += 3; reasons.add('rScamLike'); }
  if (demand) { pts += scheme != null ? 3 : 2; reasons.add('rMoney'); }
  if (badLink) { pts += 1; reasons.add('rLink'); }
  // an unofficial link inside a message about a real scheme is the classic phishing shape
  if (badLink && scheme != null) pts += 2;
  if (cl.flags.contains(Flag.riskyTld)) { pts += 2; reasons.add('rLink'); }
  if (cl.flags.contains(Flag.prize)) { pts += 1; reasons.add('rPrize'); }
  if (cl.flags.contains(Flag.returnPromise)) { pts += scheme == null ? 2.5 : 1; reasons.add('rReturn'); }
  if (cl.flags.contains(Flag.earnPromise)) { pts += 1; reasons.add('rReturn'); }
  if (cl.flags.contains(Flag.newNumber)) pts += 1;
  // recruitment + a payment ask on a page that is not an official government link
  final allOfficial = cl.links.isNotEmpty && cl.links.every((l) => _isOfficial(l, scheme));
  if (cl.flags.contains(Flag.jobBait) && demand && !allOfficial) pts += 1;
  // "pay now or the service is cut": a threat plus any payment ask
  if (cl.flags.contains(Flag.disconnect) && asks) { pts += 1.5; reasons.add('rUrgent'); }
  // an unofficial link in a money message that names no scheme
  if (badLink && scheme == null && cl.amounts.isNotEmpty) pts += 1;
  if (cl.flags.contains(Flag.urgency)) { pts += 0.5; reasons.add('rUrgent'); }
  if (cl.flags.contains(Flag.contactUnofficial)) pts += 0.5;
  if (gap >= th.scamVeryHigh) { pts += 3; reasons.add('rScamLike'); }
  else if (gap >= th.scamHigh) { pts += 2; reasons.add('rScamLike'); }
  else if (gap >= th.scamMid) { pts += 1; }
  if (fakeId != null) { pts += 3; reasons.add('rFake'); }

  // A scheme found only by embedding similarity is weak evidence. A wrong-amount call needs the name in the
  // message (alias match) or a strong match.
  final confirmed = lex.isNotEmpty || schemeSim >= th.confirmSim;
  final anyMismatch = scheme == null ? null : amountMismatch(cl, scheme);
  final mm = confirmed ? anyMismatch : null;
  // Hard signals: things a real scheme message does not do.
  final hard = cl.flags.contains(Flag.otpPin) || cl.flags.contains(Flag.coercion) || cl.flags.contains(Flag.apk) || demand || fakeId != null ||
      cl.flags.contains(Flag.prize) || cl.flags.contains(Flag.returnPromise) || cl.flags.contains(Flag.earnPromise) || cl.flags.contains(Flag.riskyTld) ||
      (badLink && scheme != null);
  if (mm != null) reasons.insert(0, 'rAmount');

  Verdict out(V v, {String? ch}) => Verdict(v, reasons.isEmpty ? ['rNone'] : reasons.toSet().toList(),
      schemeId: schemeId, channelId: ch ?? chan?.id, fakeId: fakeId, scamType: scamType,
      amountClaimed: mm?.claimed, amountOfficial: mm?.official, scamGap: gap, points: pts, schemeSim: schemeSim, grievScore: grievSim, legitTop: legitTop, limited: limited);

  // ---- 4. decision ----
  if (cl.lostMoney && !demand && fakeId == null) return out(V.grievance, ch: 'c-cyber');
  // right scheme, wrong amount, nothing else suspicious: a distorted claim, not a scam
  if (mm != null && !hard) return out(V.distorted);
  if (pts >= th.scamPoints) return out(V.scam, ch: 'c-cyber');
  // a message that reads like the complaint exemplars (and no scam signal outweighs it)
  final complaint = q != null && grievSim >= th.grievSim && grievSim - legitTop >= th.grievMargin && !hard && !cl.asksAboutEligibility;
  if (cl.notReceived || complaint) {
    final ch = _schemeChannel[schemeId] ?? (chan != null && chan.sim >= th.channelSim ? chan.id : 'c-cpgrams');
    return out(V.grievance, ch: ch);
  }
  if (chan != null && chan.sim >= th.channelSim && !cl.asksAboutEligibility && scheme != null &&
      (c.channels[chan.id]?['kind'] == 'scheme_helpline') && cl.notReceived) {
    return out(V.grievance, ch: chan.id);
  }
  if (scheme != null) {
    if (mm != null) return out(V.distorted);
    // an unconfirmed (embedding-only) match whose amounts contradict the record is not verified
    if (anyMismatch != null) return out(V.cant);
    if (!confirmed && schemeSim < th.verifySim && !cl.asksAboutEligibility) return out(V.cant);
    // Offline there is no similarity evidence against scams, so only a plain question is called verified.
    // a message that carries any hard scam signal is never called verified, even when the total stays under the scam bar
    if (hard) return out(V.cant);
    // "now gives X" / "has been raised": a claimed change to the scheme that the record does not support is not verified
    if (_nowWord.hasMatch(cl.text) && cl.amounts.any((x) => x >= 1000) && !cl.asksAboutEligibility && !RegExp(r'[?？؟]').hasMatch(cl.text)) return out(V.cant);
    if (_changeClaim.hasMatch(cl.text) && !cl.asksAboutEligibility && !RegExp(r'[?？؟]').hasMatch(cl.text)) return out(V.cant);
    if (limited && !(cl.asksAboutEligibility || RegExp(r'[?？؟]').hasMatch(cl.text))) return out(V.cant);
    return out(V.verified);
  }
  return out(V.cant);
}
