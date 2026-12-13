import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:test/test.dart';
import 'package:wincalc_engine/wincalc_engine.dart';

import 'test_helpers.dart';

void main() {
  group('Upstream Version Metadata', () {
    test('MsCalculatorVersion matches ms_calculator_version.json', () {
      final file = File('ms_calculator_version.json');
      expect(file.existsSync(), isTrue);

      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      expect(MsCalculatorVersion.commit, equals(data['commit']));
      expect(MsCalculatorVersion.shortCommit, equals(data['shortCommit']));
      expect(
        MsCalculatorVersion.calcManagerLastCommit,
        equals(data['calcManagerLastCommit']),
      );
      expect(MsCalculatorVersion.commit.length, equals(40));
    });
  });

  group('Upstream CalcManager Fixes (#2529, #2511, #2491)', () {
    late Pointer<CalculatorInstance> calc;

    setUp(() {
      calc = calculator_create();
      calculator_set_scientific_mode(calc);
    });

    tearDown(() {
      calculator_destroy(calc);
    });

    test('implicit multiplication after ) preserves pending operator: 2+(3)4 = 14', () {
      sendNumber(calc, 2);
      calculator_send_command(calc, CMD_ADD);
      calculator_send_command(calc, CMD_OPENP);
      sendNumber(calc, 3);
      calculator_send_command(calc, CMD_CLOSEP);
      sendNumber(calc, 4);
      calculator_send_command(calc, CMD_EQUALS);

      expect(getDisplayResult(calc), equals('14'));
    });

    test('implicit multiplication after ) preserves outer parens: ((2)3) = 6', () {
      calculator_send_command(calc, CMD_OPENP);
      calculator_send_command(calc, CMD_OPENP);
      sendNumber(calc, 2);
      calculator_send_command(calc, CMD_CLOSEP);
      sendNumber(calc, 3);
      calculator_send_command(calc, CMD_CLOSEP);
      calculator_send_command(calc, CMD_EQUALS);

      expect(getDisplayResult(calc), equals('6'));
    });

    test('implicit multiplication with decimal point after ): (4).5 = 2', () {
      calculator_send_command(calc, CMD_OPENP);
      sendNumber(calc, 4);
      calculator_send_command(calc, CMD_CLOSEP);
      calculator_send_command(calc, CMD_DECIMAL);
      sendNumber(calc, 5);
      calculator_send_command(calc, CMD_EQUALS);

      expect(getDisplayResult(calc), equals('2'));
    });

    test('negative integer power: 2 ^ (-3) = 0.125', () {
      sendNumber(calc, 2);
      calculator_send_command(calc, CMD_POWER);
      sendNumber(calc, 3);
      calculator_send_command(calc, CMD_NEGATE);
      calculator_send_command(calc, CMD_EQUALS);

      expect(getDisplayResult(calc), equals('0.125'));
    });

    test('deep parenthesis nesting is safely bounded without crashing', () {
      for (int i = 0; i < 40; i++) {
        calculator_send_command(calc, CMD_OPENP);
      }
      sendNumber(calc, 1);
      calculator_send_command(calc, CMD_EQUALS);
      // Should recover cleanly after clear
      calculator_send_command(calc, CMD_CLEAR);
      expect(calculator_has_error(calc), equals(0));
    });

    test('reset restores Standard mode, DEG angle, QWORD width, and Decimal radix', () {
      calculator_set_scientific_mode(calc);
      calculator_set_angle_type(calc, CalcAngleType.CALC_ANGLE_RADIANS);
      expect(
        calculator_get_angle_type(calc),
        equals(CalcAngleType.CALC_ANGLE_RADIANS.value),
      );

      calculator_set_programmer_mode(calc);
      calculator_set_word_width(calc, CalcWordType.CALC_WORD_BYTE);
      calculator_set_radix(calc, CalcRadixType.CALC_RADIX_HEX);
      expect(
        calculator_get_word_width(calc),
        equals(CalcWordType.CALC_WORD_BYTE.value),
      );
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_HEX.value),
      );

      calculator_reset(calc, 1);

      expect(
        calculator_get_current_mode(calc),
        equals(CalcMode.CALC_MODE_STANDARD.value),
      );
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_DECIMAL.value),
      );
      expect(
        calculator_get_angle_type(calc),
        equals(CalcAngleType.CALC_ANGLE_DEGREES.value),
      );

      calculator_set_programmer_mode(calc);
      expect(
        calculator_get_word_width(calc),
        equals(CalcWordType.CALC_WORD_QWORD.value),
      );
    });
  });

  group('Calculator Wrapper Bug Fixes', () {
    late Pointer<CalculatorInstance> calc;

    setUp(() {
      calc = calculator_create();
    });

    tearDown(() {
      calculator_destroy(calc);
    });

    test('calculator_get_radix reflects CMD_HEX/OCT/BIN/DEC commands', () {
      calculator_set_programmer_mode(calc);
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_DECIMAL.value),
      );

      calculator_send_command(calc, CMD_HEX);
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_HEX.value),
      );

      calculator_send_command(calc, CMD_OCT);
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_OCTAL.value),
      );

      calculator_send_command(calc, CMD_BIN);
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_BINARY.value),
      );

      calculator_send_command(calc, CMD_DEC);
      expect(
        calculator_get_radix(calc),
        equals(CalcRadixType.CALC_RADIX_DECIMAL.value),
      );
    });

    test('carry flag is connected to engine ROLC and RORC operations', () {
      calculator_set_programmer_mode(calc);
      calculator_set_word_width(calc, CalcWordType.CALC_WORD_BYTE);
      calculator_set_radix(calc, CalcRadixType.CALC_RADIX_HEX);

      // 0x80 (1000 0000) with carry=1 -> ROLC shifts MSB=1 into carry and old carry=1 into LSB => 0x01, carry=1
      sendHexNumber(calc, 0x80);
      calculator_set_carry_flag(calc, 1);
      expect(calculator_get_carry_flag(calc), equals(1));

      calculator_send_command(calc, CMD_ROLC);
      expect(getResultInRadix(calc, 16).toUpperCase(), equals('1'));
      expect(calculator_get_carry_flag(calc), equals(1));

      // Now 0x01 with carry=0 -> RORC shifts LSB=1 into carry and old carry=0 into MSB => 0x00, carry=1
      calculator_set_carry_flag(calc, 0);
      calculator_send_command(calc, CMD_RORC);
      expect(getResultInRadix(calc, 16).toUpperCase(), equals('0'));
      expect(calculator_get_carry_flag(calc), equals(1));
    });

    test('history_load_at in Scientific mode preserves mode', () {
      calculator_set_scientific_mode(calc);
      sendNumber(calc, 2);
      calculator_send_command(calc, CMD_ADD);
      sendNumber(calc, 3);
      calculator_send_command(calc, CMD_MULTIPLY);
      sendNumber(calc, 4);
      calculator_send_command(calc, CMD_EQUALS);
      expect(getDisplayResult(calc), equals('14'));
      expect(calculator_history_get_count(calc), equals(1));

      calculator_history_load_at(calc, 0);
      expect(
        calculator_get_current_mode(calc),
        equals(CalcMode.CALC_MODE_SCIENTIFIC.value),
      );
      expect(getDisplayResult(calc), equals('14'));
    });
  });

  group('UnitConverter Bug Fixes', () {
    late UnitConverter converter;

    setUp(() {
      converter = UnitConverter();
      converter.setLocale('en');
    });

    tearDown(() {
      converter.dispose();
    });

    test('Temperature Fahrenheit to Celsius converts accurately', () {
      converter.setCategory(2); // Temperature
      converter.setFromUnit(301); // Fahrenheit
      converter.setToUnit(300); // Celsius

      // 32°F = 0°C
      converter.sendCommand(UNIT_CMD_3);
      converter.sendCommand(UNIT_CMD_2);
      expect(converter.toValue, equals('0'));

      // 212°F = 100°C
      converter.sendCommand(UNIT_CMD_CLEAR);
      converter.sendCommand(UNIT_CMD_2);
      converter.sendCommand(UNIT_CMD_1);
      converter.sendCommand(UNIT_CMD_2);
      expect(converter.toValue, equals('100'));
    });

    test('Angle conversions work bidirectionally with high precision', () {
      converter.setCategory(10); // Angle

      // 180 Degrees -> pi Radians (~3.141593)
      converter.setFromUnit(1100); // Degree
      converter.setToUnit(1101); // Radian
      converter.sendCommand(UNIT_CMD_1);
      converter.sendCommand(UNIT_CMD_8);
      converter.sendCommand(UNIT_CMD_0);
      expect(double.parse(converter.toValue), closeTo(3.14159265, 1e-5));

      // 1 Radian -> ~57.29578 Degrees
      converter.sendCommand(UNIT_CMD_CLEAR);
      converter.setFromUnit(1101); // Radian
      converter.setToUnit(1100); // Degree
      converter.sendCommand(UNIT_CMD_1);
      expect(double.parse(converter.toValue), closeTo(57.29578, 1e-4));

      // 200 Gradians -> 180 Degrees
      converter.sendCommand(UNIT_CMD_CLEAR);
      converter.setFromUnit(1102); // Gradian
      converter.setToUnit(1100); // Degree
      converter.sendCommand(UNIT_CMD_2);
      converter.sendCommand(UNIT_CMD_0);
      converter.sendCommand(UNIT_CMD_0);
      expect(double.parse(converter.toValue), closeTo(180.0, 1e-6));

      // Identity: 90 Degrees -> 90 Degrees
      converter.sendCommand(UNIT_CMD_CLEAR);
      converter.setFromUnit(1100);
      converter.setToUnit(1100);
      converter.sendCommand(UNIT_CMD_9);
      converter.sendCommand(UNIT_CMD_0);
      expect(converter.toValue, equals('90'));
    });

    test('whimsical units are properly marked across all categories', () {
      // Categories that have whimsical units: Length(0), Weight(1), Energy(3),
      // Area(4), Speed(5), Power(7), Data(8), Volume(11)
      const categoriesWithWhimsical = [0, 1, 3, 4, 5, 7, 8, 11];
      for (final catId in categoriesWithWhimsical) {
        converter.setCategory(catId);
        int whimsicalCount = 0;
        for (int i = 0; i < converter.unitCount; i++) {
          if (converter.isUnitWhimsical(i)) {
            whimsicalCount++;
          }
        }
        expect(
          whimsicalCount,
          greaterThan(0),
          reason: 'Category $catId should have whimsical units',
        );
      }
    });

    test('all unit names and abbreviations resolve to localized strings', () {
      converter.setLocale('zh');
      for (int c = 0; c < converter.categoryCount; c++) {
        final catName = converter.getCategoryName(c);
        expect(catName, isNot(startsWith('categoryName')));

        converter.setCategory(converter.getCategoryId(c));
        for (int u = 0; u < converter.unitCount; u++) {
          final name = converter.getUnitName(u);
          final abbr = converter.getUnitAbbreviation(u);
          final accName = converter.getUnitAccessibleName(u);
          expect(
            name,
            isNot(startsWith('unitName')),
            reason: 'Unlocalized unit name key: $name',
          );
          expect(
            abbr,
            isNot(startsWith('unitAbbreviation')),
            reason: 'Unlocalized unit abbr key: $abbr',
          );
          expect(
            accName,
            isNot(startsWith('unitName')),
            reason: 'Unlocalized accessible name key: $accName',
          );
        }
      }
    });

    test('swapUnits preserves converted value and updates display', () {
      converter.setCategory(0); // Length
      converter.setFromUnit(100); // Meter
      converter.setToUnit(102); // Centimeter

      converter.sendCommand(UNIT_CMD_1);
      expect(converter.fromValue, equals('1'));
      expect(converter.toValue, equals('100'));

      converter.swapUnits();
      expect(converter.fromUnit, equals(102));
      expect(converter.toUnit, equals(100));
      expect(converter.fromValue, equals('100'));
      expect(converter.toValue, equals('1'));
    });

    test('suggested values return localized unit names', () {
      converter.setLocale('zh');
      converter.setCategory(0); // Length
      converter.setFromUnit(100); // Meter
      converter.setToUnit(101); // Kilometer
      converter.sendCommand(UNIT_CMD_1);

      expect(converter.suggestedCount, greaterThan(0));
      for (int i = 0; i < converter.suggestedCount; i++) {
        final (_, unitName) = converter.getSuggestedValue(i);
        expect(unitName, isNot(startsWith('unitName')));
      }
    });

    test('setLocale supports scriptCode and countryCode variants', () {
      converter.setLocale('zh', scriptCode: 'Hant');
      expect(converter.getCategoryName(0), isNot(startsWith('categoryName')));
    });
  });
}
