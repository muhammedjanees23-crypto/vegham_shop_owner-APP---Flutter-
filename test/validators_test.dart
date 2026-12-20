import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_shop_owner/core/utils/validators.dart';

void main() {
  test('validates email and mobile formats', () {
    expect(Validators.email('owner@example.com'), isNull);
    expect(Validators.email('invalid'), isNotNull);
    expect(Validators.mobile('+91 9876543210'), isNull);
    expect(Validators.mobile('123'), isNotNull);
    expect(Validators.password('1234567'), isNotNull);
  });
  test('price limits match NUMERIC(10,2)', () {
    expect(Validators.price('40.00'), isNull);
    expect(Validators.price('0'), isNotNull);
    expect(Validators.price('NaN'), isNotNull);
    expect(Validators.price('5.000'), isNotNull);
    expect(Validators.price('100000000'), isNotNull);
    expect(Validators.price('', optional: true), isNull);
    expect(Validators.price('42', maximum: 40), isNotNull);
    expect(Validators.price('40', maximum: 40), isNull);
  });
  test('quantity limits and formatting', () {
    expect(Validators.quantity('0'), isNull);
    expect(Validators.quantity('2.125'), isNull);
    expect(Validators.quantity('-1'), isNotNull);
    expect(Validators.quantity('1.1234'), isNotNull);
    expect(Validators.quantity('Infinity'), isNotNull);
    expect(formatNumber(25), '25');
    expect(formatNumber(0.5), '0.5');
    expect(formatNumber(0), '0');
  });
}
