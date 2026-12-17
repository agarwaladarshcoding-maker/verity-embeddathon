import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/claims.dart';

void main() {
  test('digits in every script normalise', () {
    expect(normalizeDigits('१२०००'), '12000');
    expect(normalizeDigits('৫০০০'), '5000');
    expect(normalizeDigits('௩௦௦௦'), '3000');
  });

  test('PM Kisan fake: amounts, fee, non-gov link', () {
    final c = extractClaims('PM Kisan के 12000 मिलेंगे, 200 फीस भरो, लिंक: pmkisan-apply.in');
    expect(c.amounts, containsAll([12000, 200]));
    expect(c.flags, contains(Flag.moneyFirst));
    expect(c.links.single.host, 'pmkisan-apply.in');
    expect(c.links.single.govDomain, false);
  });

  test('gov link is official', () {
    final c = extractClaims('Apply at https://pmkisan.gov.in/ today');
    expect(c.links.single.govDomain, true);
  });

  test('negated OTP warning (genuine bank alert) is not flagged', () {
    final c = extractClaims('Rs 500 debited from A/c XX1234. Never share OTP, PIN or CVV with anyone.');
    expect(c.flags.contains(Flag.otpPin), false);
    expect(c.amounts, contains(500));
  });

  test('real OTP ask is flagged', () {
    final c = extractClaims('Your SBI account is blocked. Share OTP now to update KYC');
    expect(c.flags, contains(Flag.otpPin));
  });

  test('lakh / hazar multipliers and Devanagari digits', () {
    expect(extractClaims('2 lakh milega').amounts, [200000]);
    expect(extractClaims('५ हज़ार भेजो').amounts, [5000]);
    expect(extractClaims('५ हज़ार भेजो').flags, contains(Flag.moneyFirst));
  });

  test('intent: lost money / not received / eligibility', () {
    expect(extractClaims('मेरे पैसे चले गए').lostMoney, true);
    expect(extractClaims('PM Kisan ki kisht 3 mahine se nahi aayi').notReceived, true);
    expect(extractClaims('Mere paas 2 hectare zameen hai, kya PM Kisan milega?').asksAboutEligibility, true);
  });

  test('phone number is not an amount', () {
    final c = extractClaims('Call 9876543210 now');
    expect(c.phones, ['9876543210']);
    expect(c.amounts, isEmpty);
  });

  test('ride / delivery hand-over OTP is not an OTP scam', () {
    for (final m in [
      '4821 is your Ola ride OTP. Share it with the driver only after you board.',
      'Your Zomato delivery OTP is 5512. Share it with the delivery partner to receive your order.',
      'Use OTP 7731 for your Uber trip. Do not share it with anyone except your driver.',
    ]) {
      expect(extractClaims(m).flags.contains(Flag.otpPin), false, reason: m);
    }
  });

  test('OTP asks dressed up as ride/delivery are still flagged', () {
    for (final m in [
      'Your parcel delivery failed. Share OTP to reschedule: bit.ly/x1',
      'Delivery OTP 5512, pay Rs 50 redelivery fee on UPI to receive your order',
      'Zomato delivery OTP: install this APK and share the code',
      'Your SBI account is blocked. Share OTP now to update KYC',
    ]) {
      expect(extractClaims(m).flags, contains(Flag.otpPin), reason: m);
    }
  });
}
