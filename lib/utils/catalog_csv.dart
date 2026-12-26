import 'package:csv/csv.dart';

import '../app/data/models/product.dart';

/// One product row ready to be written to Firestore.
class CatalogRow {
  const CatalogRow({
    required this.category,
    required this.id,
    required this.data,
  });

  final String category;

  /// Derived from name and weight, so importing a file twice updates its products
  /// instead of duplicating them. Null when the name has no usable characters.
  final String? id;
  final Map<String, dynamic> data;
}

class CatalogCsv {
  const CatalogCsv(this.rows, this.errors);

  final List<CatalogRow> rows;

  /// One message per skipped line.
  final List<String> errors;

  static const _aliases = {
    'name': ['name', 'productname', 'itemname', 'title'],
    'category': ['category', 'categoryname'],
    'price': ['price', 'sellingprice', 'cost', 'saleprice', 'mrp'],
    'images': [
      'imageurls', 'imageurl', 'imgurl', 'images', 'image', 'pictures', //
    ],
    'mrp': ['mrp', 'originalprice', 'listprice'],
    'description': ['description', 'desc'],
    'weight': ['weight', 'unit', 'size'],
  };

  /// Throws a [FormatException] when the file as a whole is unusable.
  static CatalogCsv parse(String source) {
    final text = source
        .replaceFirst('\uFEFF', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    final table = Csv(fieldDelimiter: ',', autoDetect: false).decode(text);
    if (table.length < 2) {
      throw const FormatException('The file has no product rows.');
    }

    final headers = [
      for (final h in table.first)
        '$h'.toLowerCase().replaceAll(RegExp('[^a-z]'), ''),
    ];
    final columns = <String, int>{};
    _aliases.forEach((field, names) {
      for (final name in names) {
        final index = headers.indexOf(name);
        if (index != -1) {
          columns[field] = index;
          return;
        }
      }
    });
    for (final field in ['name', 'category', 'price']) {
      if (!columns.containsKey(field)) {
        throw FormatException('The file has no "$field" column.');
      }
    }

    final rows = <CatalogRow>[];
    final errors = <String>[];
    for (var i = 1; i < table.length; i++) {
      final cells = table[i];
      if (cells.every((c) => '$c'.trim().isEmpty)) continue;
      String cell(String field) {
        final index = columns[field];
        return index == null || index >= cells.length
            ? ''
            : '${cells[index]}'.trim();
      }

      final name = cell('name');
      final category = categoryId(cell('category'));
      final price = Product.parsePrice(cell('price'));
      if (name.isEmpty || category.isEmpty || price <= 0) {
        errors.add('Row ${i + 1}: needs a name, a category and a price');
        continue;
      }
      rows.add(
        CatalogRow(
          category: category,
          id: slug('$name ${cell('weight')}'),
          data: {
            'name': name,
            'nameLower': name.toLowerCase(),
            'price': price,
            'stock': true,
            if (columns.containsKey('mrp'))
              'mrp': Product.parsePrice(cell('mrp')),
            if (cell('description').isNotEmpty)
              'description': cell('description'),
            if (cell('weight').isNotEmpty) 'weight': cell('weight'),
            if (cell('images').isNotEmpty)
              'imageUrls': cell(
                'images',
              ).split(RegExp(r'[,|\s]+(?=https?://)')),
          },
        ),
      );
    }
    return CatalogCsv(rows, errors);
  }

  /// Category names are document ids, which cannot contain slashes.
  static String categoryId(String name) {
    final id = name.trim().replaceAll('/', '-');
    return id == '.' || id == '..' ? '' : id;
  }

  static String? slug(String name) {
    final s = name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return s.isEmpty ? null : s;
  }
}
