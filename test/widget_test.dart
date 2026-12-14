import 'package:flutter_test/flutter_test.dart';

import 'package:banco_de_talentos/main.dart';

void main() {
  test('cria o aplicativo principal', () {
    expect(const TalentosApp(), isA<TalentosApp>());
  });
}
