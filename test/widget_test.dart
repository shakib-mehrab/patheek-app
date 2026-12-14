import 'package:flutter_test/flutter_test.dart' hide matches;
import 'package:patheek/core/format.dart';
import 'package:patheek/core/i18n.dart';
import 'package:patheek/update/updater.dart';

void main() {
  test('Bangla digits and fares', () {
    I18n.lang.value = Lang.bn;
    expect(bn(41), '৪১');
    expect(taka(10), '৳১০');
    I18n.lang.value = Lang.en;
    expect(taka(10), '৳10');
  });

  test('release tags parse into version + build', () {
    expect(Updater.parseTag('v1.2.0+7'), ('1.2.0', 7));
    expect(Updater.parseTag('1.0.0+1'), ('1.0.0', 1));
    expect(Updater.parseTag('v1.2'), null);
  });

  test('forgiving search', () {
    expect(matches('mirpur 10', ['Mirpur 10', 'মিরপুর ১০']), true);
    expect(matches('kacchi', ['Star Kachi House']), true);
  });
}
