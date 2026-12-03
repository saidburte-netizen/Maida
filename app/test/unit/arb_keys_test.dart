import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  Set<String> keysFor(String file) {
    final json =
        jsonDecode(File('lib/core/l10n/arb/$file').readAsStringSync())
            as Map<String, dynamic>;
    return json.keys.where((key) => !key.startsWith('@')).toSet();
  }

  test('all ARB files contain exactly the same keys', () {
    final english = keysFor('app_en.arb');
    expect(keysFor('app_am.arb'), english);
    expect(keysFor('app_om.arb'), english);
  });
}
