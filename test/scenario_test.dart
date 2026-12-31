import 'package:flutter_test/flutter_test.dart';

import 'support/scenario.dart';

void main() {
  test('parcours complet du cahier des charges (couche données)', runScenario);
  test('trois espaces : permissions, synchronisation, notifications', runRolesScenario);
}
