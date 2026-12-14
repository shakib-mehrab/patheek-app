import 'package:flutter_test/flutter_test.dart' hide matches;
import 'package:patheek/core/format.dart';
import 'package:patheek/core/i18n.dart';
import 'package:patheek/features/trips.dart';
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

  test('split-APK version codes compare by build number', () {
    expect(Updater.buildOf('1'), 1); // v1.0.0 universal APK
    expect(Updater.buildOf('2003'), 3); // arm64-v8a, build 3
    expect(Updater.buildOf('1003'), 3); // armeabi-v7a, build 3
  });

  test('trip cost split settles with the fewest payments', () {
    final t = Trip.fromDoc('x', {
      'members': ['A', 'B', 'C'],
      'expenses': [
        {'id': '1', 'description': 'bus', 'amount': 300, 'paidBy': 'A'},
        {'id': '2', 'description': 'food', 'amount': 0, 'paidBy': 'B'},
      ],
    });
    expect(t.balances(), {'A': 200.0, 'B': -100.0, 'C': -100.0});
    expect(t.settle(), [('B', 'A', 100.0), ('C', 'A', 100.0)]);
  });

  test('forgiving search', () {
    expect(matches('mirpur 10', ['Mirpur 10', 'মিরপুর ১০']), true);
    expect(matches('kacchi', ['Star Kachi House']), true);
  });
}
