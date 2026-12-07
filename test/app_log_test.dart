import 'package:agostinho_app/core/app_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le journal refuse un contenu libre', () {
    final lines = <String>[];
    logEvent('message_stored', sink: lines.add);
    logEvent('Bonjour, ceci est un message privé', sink: lines.add);
    logEvent('event=jeton-secret', sink: lines.add);

    expect(lines, ['event=message_stored']);
  });
}
