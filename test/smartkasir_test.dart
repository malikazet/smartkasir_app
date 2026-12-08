import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Perhitungan subtotal belanja', () {
    expect(14000 + 25000, 39000);
  });

  test('Perhitungan diskon member 5 persen', () {
    expect(39000 * 0.05, 1950);
  });

  test('Perhitungan total pembayaran', () {
    expect(39000 - 1950, 37050);
  });

  test('Perhitungan uang kembalian', () {
    expect(50000 - 37050, 12950);
  });
}
