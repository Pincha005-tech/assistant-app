import 'package:agostinho_app/data/local/records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('activer une source ne la marque pas connectée', () {
    expect(
      sourceAfterToggle(enabled: true, current: SourceLink.off),
      SourceLink.authorizationRequired,
    );
    expect(
      sourceAfterToggle(enabled: false, current: SourceLink.authorizationRequired),
      SourceLink.off,
    );
    expect(
      sourceAfterToggle(enabled: true, current: SourceLink.connected),
      SourceLink.connected,
    );
  });
}
