import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/label_size.dart';

void main() {
  void check(String? label, String category, String? expected) {
    test('»$label« pri kategoriji $category je $expected', () {
      expect(sizeFromLabel(label, category), expected);
    });
  }

  check('M', 'Pulover', 'M');
  check('size xl', 'Pulover', 'XL');
  check('2XL', 'Pulover', 'XXL');
  check('EUR 38 USA 6 UK 10 MEX 28', 'Poletna obleka', 'M');
  check('40', 'Bluza', 'L');
  check('52', 'Suknjič', 'XL');
  check('W28 L32', 'Kavbojke', 'M');
  check('W26', 'Kavbojke', 'S');
  check('EU 39', 'Superge', '39');
  check('38,5', 'Superge', '38');
  check('One size', 'Kapa', 'Univerzalna');

  check('UK 10', 'Bluza', null);
  check('3XL', 'Pulover', null);
  check('100% COTTON', 'Pulover', null);
  check('M', 'Superge', null);
  check(null, 'Pulover', null);
}
