import 'package:flutter_test/flutter_test.dart';
import 'package:verity/engine/kinds.dart';

void main() {
  test('scam kinds are tagged by plain keywords', () {
    expect(scamKind('Double money in 3 months: fake Indore firm cheats investors'), 'invest');
    expect(scamKind('Digital arrest: fake CBI officer calls, asks for money'), 'digital');
    expect(scamKind('Share your OTP to keep your SBI account active'), 'kyc');
    expect(scamKind('work from home task, earn 5000 daily'), 'job');
    expect(scamKind('लॉटरी जीती है, इनाम पाने के लिए फीस भरें'), 'lottery');
    expect(scamKind('PM Kisan 4000 रुपये, लिंक खोलें'), 'scheme');
    expect(scamKind('something unrelated happened today'), 'other');
  });
}
