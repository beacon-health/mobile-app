import 'package:beacon_app/core/services/local_user_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('answers an older version kept on the device are removed', () async {
    SharedPreferences.setMockInitialValues({
      'elig.accepts_medicaid': true,
      'elig.apply_to_search': true,
      'pref.open_to_immigrants': true,
      'user_zip_code': '60601',
      'a11y.larger_pins': true,
    });

    await forgetRetiredAnswers();

    final prefs = await SharedPreferences.getInstance();
    // Only those: everything else on the device is still in use.
    expect(prefs.getKeys(), {'user_zip_code', 'a11y.larger_pins'});
  });
}
