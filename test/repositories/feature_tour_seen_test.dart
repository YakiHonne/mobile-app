import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakihonne/repositories/localdatabase_repository.dart';

void main() {
  test('people who closed the earlier intro see the new one once', () async {
    SharedPreferences.setMockInitialValues({'feature_tour_v2': true});
    prefs = await SharedPreferences.getInstance();
    final repository = LocalDatabaseRepository();

    expect(repository.canDisplayFeatureTour(), isTrue);
    await repository.setFeatureTourSeen();
    expect(repository.canDisplayFeatureTour(), isFalse);
    expect(LocalDatabaseRepository().canDisplayFeatureTour(), isFalse);
  });
}
