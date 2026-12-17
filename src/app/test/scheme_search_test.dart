// Typed scheme names with spelling mistakes must still find the scheme; nonsense must find nothing.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:verity/screens/schemes.dart';
import 'package:verity/state.dart';

void main() {
  final all = <Scheme>[
    for (final f in ['schemes', 'schemes_handadded'])
      for (final j in (jsonDecode(File('assets/data/$f.json').readAsStringSync())['schemes'] as List))
        Scheme.fromJson(j as Map<String, dynamic>),
  ];
  List<String> find(String q) => [for (final s in all) if (fuzzyName(s, q)) s.id];

  test('misspelt names still find the scheme', () {
    expect(find('pradham mantri kishan'), contains('pm-kisan'));
    expect(find('sukanya samridhi'), contains('sukanya'));
    expect(find('ayushman bharath'), isNotEmpty);
    expect(find('mudhra yojna'), isNotEmpty);
  });
  test('nonsense or very short text finds nothing', () {
    expect(find('zxqvw'), isEmpty);
    expect(find('ab'), isEmpty);
    expect(find('free scooty for all girls'), isEmpty);
  });
}
