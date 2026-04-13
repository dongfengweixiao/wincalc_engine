import 'dart:convert';
import 'package:test/test.dart';
import 'package:wincalc_engine/wincalc_engine.dart';

void main() {
  late UnitConverter converter;

  setUp(() {
    converter = UnitConverter();
    converter.setLocale('zh');
  });

  tearDown(() {
    converter.dispose();
  });

  test('List all unit conversion categories and their units (localized)', () {
    final categoryCount = converter.categoryCount;
    print('=== 单位转换类别 ===');
    print('共 $categoryCount 个类别\n');

    final Map<String, List<Map<String, dynamic>>> categoriesMap = {};

    for (int i = 0; i < categoryCount; i++) {
      final categoryName = converter.getCategoryName(i);
      final categoryId = converter.getCategoryId(i);

      converter.setCategory(categoryId);
      final unitCount = converter.unitCount;

      print('$categoryName (ID: $categoryId)');

      final List<Map<String, dynamic>> unitsList = [];

      for (int j = 0; j < unitCount; j++) {
        final unitName = converter.getUnitName(j);
        final unitAbbr = converter.getUnitAbbreviation(j);
        final unitId = converter.getUnitId(j);
        final unitOrder = converter.getUnitOrder(j);
        final isConversionSource = converter.isUnitConversionSource(j);
        final isConversionTarget = converter.isUnitConversionTarget(j);
        final isWhimsical = converter.isUnitWhimsical(j);

        print('  - $unitName ($unitAbbr) [ID: $unitId]');

        unitsList.add({
          'id': unitId,
          'name': unitName,
          'abbreviation': unitAbbr,
          'order': unitOrder,
          'isConversionSource': isConversionSource,
          'isConversionTarget': isConversionTarget,
          'isWhimsical': isWhimsical,
        });
      }

      categoriesMap[categoryName] = unitsList;
      print('');
    }

    print('=== JSON ===');
    print(const JsonEncoder.withIndent('  ').convert({
      'totalCategories': categoryCount,
      'categories': categoriesMap,
    }));

    expect(categoryCount, greaterThan(0));
  });
}
