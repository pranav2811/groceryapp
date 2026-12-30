import 'package:flutter_test/flutter_test.dart';
import 'package:groceryapp/utils/catalog_csv.dart';
import 'package:groceryapp/utils/formatters.dart';
import 'package:groceryapp/utils/validators.dart';

void main() {
  group('CatalogCsv', () {
    test('parses either line ending, quotes, aliases and image lists', () {
      for (final eol in ['\n', '\r\n']) {
        final csv = CatalogCsv.parse(
          [
            '\uFEFFProduct Name,Category Name,Selling Price,Image URLs,Weight,MRP',
            '"Milk, toned",Dairy,"₹1,030.50","https://a/1, https://a/2",500 ml,"₹1,200"',
            'Bread,Bakery / Fresh,40,,,',
            '',
          ].join(eol),
        );
        expect(csv.errors, isEmpty);
        expect(csv.rows, hasLength(2));
        final milk = csv.rows.first;
        expect(milk.category, 'Dairy');
        expect(milk.id, 'milk-toned-500-ml');
        expect(milk.data['name'], 'Milk, toned');
        expect(milk.data['nameLower'], 'milk, toned');
        expect(milk.data['price'], 1030.5);
        expect(milk.data['mrp'], 1200);
        expect(milk.data['imageUrls'], ['https://a/1', 'https://a/2']);
        expect(csv.rows.last.category, 'Bakery - Fresh');
        expect(csv.rows.last.data.containsKey('imageUrls'), isFalse);
      }
    });

    test('reports bad rows and keeps the good ones', () {
      final csv = CatalogCsv.parse(
        'Name,Category,Price\nMilk,Dairy,30\n,Dairy,30\nTea,Drinks,free\nX',
      );
      expect(csv.rows, hasLength(1));
      expect(csv.errors, hasLength(3));
      expect(csv.errors.first, startsWith('Row 3'));
    });

    test('rejects files without the required columns', () {
      expect(
        () => CatalogCsv.parse('Name,Price\nMilk,30'),
        throwsFormatException,
      );
      expect(() => CatalogCsv.parse(''), throwsFormatException);
    });
  });

  test('validators', () {
    expect(Validators.phone('9876543210'), isNull);
    expect(Validators.phone('1234567890'), isNotNull);
    expect(Validators.phone('98765'), isNotNull);
    expect(Validators.email('a@b.co'), isNull);
    expect(Validators.email('a@b'), isNotNull);
    expect(Validators.price('12.5'), isNull);
    expect(Validators.price('0'), isNotNull);
    expect(Validators.price('NaN'), isNotNull);
    expect(Validators.amount('0'), isNull);
    expect(Validators.amount('-1'), isNotNull);
    expect(Validators.amount('NaN'), isNotNull);
    expect(Validators.required('  ', 'Name'), 'Name is required');
  });

  test('formatters', () {
    expect(formatRupees(30), '₹30');
    expect(formatRupees(30.5), '₹30.50');
    expect(formatRupees(29.999), '₹30');
    expect(formatDateTime(DateTime(2026, 3, 5, 0, 7)), '5 Mar 2026, 12:07 AM');
    expect(formatDateTime(DateTime(2026, 3, 5, 16, 7)), '5 Mar 2026, 4:07 PM');
    final now = DateTime(2026, 3, 5, 16, 7);
    expect(timeAgo(DateTime(2026, 3, 5, 16, 2), now), '5 min ago');
    expect(timeAgo(DateTime(2026, 3, 5, 13), now), '3 h ago');
    expect(timeAgo(DateTime(2026, 3, 1), now), '1 Mar 2026');
    expect(greetingFor(DateTime(2026, 1, 1, 12)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 1, 1, 5)), 'Good morning');
    expect(greetingFor(DateTime(2026, 1, 1, 2)), 'Good evening');
    expect(shortId('abcdefGHIJ'), 'EFGHIJ');
  });
}
