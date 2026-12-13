import 'dart:convert';

import 'package:test/test.dart';
import 'package:wincalc_engine/wincalc_engine.dart';

void main() {
  group('High-level Calculator class', () {
    late Calculator calc;

    setUp(() {
      calc = Calculator();
    });

    tearDown(() {
      calc.dispose();
    });

    test('basic arithmetic and recording state', () {
      expect(calc.currentMode, equals(CalcMode.CALC_MODE_STANDARD));
      expect(calc.isInputEmpty, isTrue);

      calc.sendNumber(12);
      expect(calc.isEngineRecording, isTrue);
      expect(calc.isInputEmpty, isFalse);

      calc.sendCommand(CMD_ADD);
      calc.sendNumber(30);
      calc.sendCommand(CMD_EQUALS);

      expect(calc.primaryDisplay, equals('42'));
      expect(calc.hasError, isFalse);
      expect(calc.isEngineRecording, isFalse);
    });

    test('dispose is idempotent and guards subsequent calls', () {
      final temp = Calculator();
      expect(temp.isDisposed, isFalse);
      temp.dispose();
      expect(temp.isDisposed, isTrue);
      // Calling dispose again is a no-op
      expect(() => temp.dispose(), returnsNormally);
      expect(() => temp.primaryDisplay, throwsStateError);
    });

    test('CMD_CHOP computes integer and fractional parts', () {
      calc.setScientificMode();
      calc.sendNumber(3.75);
      calc.sendCommand(CMD_CHOP);
      expect(calc.primaryDisplay, equals('3'));

      calc.sendCommand(CMD_CLEAR);
      calc.sendNumber(3.75);
      calc.sendCommand(CMD_INV);
      calc.sendCommand(CMD_CHOP);
      expect(calc.primaryDisplay, equals('0.75'));
    });

    test('displayPasteError sets error state', () {
      expect(calc.hasError, isFalse);
      calc.displayPasteError();
      expect(calc.hasError, isTrue);
    });

    test('setPrecision limits result precision', () {
      calc.setScientificMode();
      calc.setPrecision(8);
      calc.sendNumber(1);
      calc.sendCommand(CMD_DIVIDE);
      calc.sendNumber(3);
      calc.sendCommand(CMD_EQUALS);
      // 0.33333333 -> at most 8 significant digits
      expect(calc.primaryDisplay.length, lessThanOrEqualTo(11));
      expect(calc.primaryDisplay, startsWith('0.3333333'));
    });

    test('setLocaleSettings updates decimal and thousand separators', () {
      expect(calc.decimalSeparator, equals('.'));

      calc.setLocaleSettings(
        decimalSeparator: ',',
        thousandSeparator: '.',
        grouping: '3;0',
      );
      expect(calc.decimalSeparator, equals(','));

      calc.sendNumber(1234.5);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, equals('1.234,5'));
    });

    test('programmer mode helpers work end-to-end', () {
      calc.setProgrammerMode();
      calc.wordWidth = CalcWordType.CALC_WORD_BYTE;
      calc.radix = CalcRadixType.CALC_RADIX_HEX;

      expect(calc.currentMode, equals(CalcMode.CALC_MODE_PROGRAMMER));
      expect(calc.wordWidth, equals(CalcWordType.CALC_WORD_BYTE));
      expect(calc.radix, equals(CalcRadixType.CALC_RADIX_HEX));

      calc.toggleBit(0);
      calc.toggleBit(3);
      expect(calc.decResult, equals('9'));
      expect(calc.hexResult.toUpperCase(), equals('9'));
      expect(calc.binaryDisplay.endsWith('1001'), isTrue);

      calc.carryFlag = true;
      expect(calc.carryFlag, isTrue);
      calc.sendCommand(CMD_ROLC);
      // 0b00001001 rotated left with carry 1 -> 0b00010011 = 0x13, carry = 0
      expect(calc.hexResult.toUpperCase(), equals('13'));
      expect(calc.carryFlag, isFalse);
    });

    test('history export/import JSON round-trip preserves replayable items', () {
      calc.setScientificMode();
      expect(calc.maxHistorySize, equals(20));

      calc.sendNumber(2);
      calc.sendCommand(CMD_ADD);
      calc.sendNumber(3);
      calc.sendCommand(CMD_MULTIPLY);
      calc.sendNumber(4);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, equals('14'));
      expect(calc.historyCount, equals(1));

      final json = calc.exportHistoryJson(CalcMode.CALC_MODE_SCIENTIFIC);
      final parsed = jsonDecode(json) as List<dynamic>;
      expect(parsed.length, equals(1));
      expect((parsed.first as Map<String, dynamic>)['result'], equals('14'));

      // Restore into a completely fresh Calculator instance
      final restored = Calculator(initialMode: CalcMode.CALC_MODE_SCIENTIFIC);
      try {
        restored.importHistoryJson(json);
        expect(restored.historyCount, equals(1));
        expect(restored.getHistoryItemAt(0).result, equals('14'));

        // Replay the restored history item and verify display updates
        restored.loadHistoryAt(0);
        expect(restored.primaryDisplay, equals('14'));
      } finally {
        restored.dispose();
      }
    });

    test('getDisplayCommandsSnapshotJson returns valid command snapshot JSON', () {
      calc.setScientificMode();
      calc.sendNumber(5);
      calc.sendCommand(CMD_ADD);
      calc.sendNumber(7);

      final snapshotJson = calc.getDisplayCommandsSnapshotJson();
      final decoded = jsonDecode(snapshotJson) as List<dynamic>;
      expect(decoded, isNotEmpty);
    });

    test('memory operations and callbacks work cleanly', () {
      final displays = <(String, bool)>[];
      final memorizedEvents = <List<String>>[];
      var historyAddedCount = 0;
      var inputChangedCount = 0;

      calc.setPrimaryDisplayCallback((text, isError) {
        displays.add((text, isError));
      });
      calc.setMemorizedNumbersCallback((nums) {
        memorizedEvents.add(nums);
      });
      calc.setHistoryItemAddedCallback((_) {
        historyAddedCount++;
      });
      calc.setInputChangedCallback(() {
        inputChangedCount++;
      });

      calc.sendNumber(5);
      calc.sendCommand(CMD_ADD);
      calc.sendNumber(8);
      calc.sendCommand(CMD_EQUALS);
      calc.memoryStore();

      expect(displays, isNotEmpty);
      expect(displays.last.$1, equals('13'));
      expect(displays.last.$2, isFalse);
      expect(historyAddedCount, equals(1));
      expect(inputChangedCount, greaterThan(0));
      expect(calc.memoryCount, equals(1));
      expect(calc.memorizedNumbers, equals(['13']));
      expect(memorizedEvents.last, equals(['13']));

      // Unregister callbacks
      calc.setPrimaryDisplayCallback(null);
      calc.setMemorizedNumbersCallback(null);
      calc.setHistoryItemAddedCallback(null);
      calc.setInputChangedCallback(null);
    });
  });

  group('Enhanced UnitConverter features', () {
    late UnitConverter converter;

    setUp(() {
      converter = UnitConverter();
      converter.setLocale('en');
    });

    tearDown(() {
      converter.dispose();
    });

    test('categorySupportsNegative matches Windows Calculator rules', () {
      // Temperature (2), Power (7), Angle (10) support negative; others do not
      const negativeIds = {2, 7, 10};
      for (var i = 0; i < converter.categoryCount; i++) {
        final id = converter.getCategoryId(i);
        expect(
          converter.categorySupportsNegative(i),
          equals(negativeIds.contains(id)),
          reason: 'Category $id supportsNegative mismatch',
        );
      }

      converter.setCategory(2); // Temperature
      expect(converter.currentCategorySupportsNegative, isTrue);

      converter.setCategory(0); // Length
      expect(converter.currentCategorySupportsNegative, isFalse);
    });

    test('isSwitchedActive reflects swap state', () {
      converter.setCategory(0); // Length
      converter.setFromUnit(100); // Meter
      converter.setToUnit(102); // Centimeter
      converter.sendCommand(UNIT_CMD_5);
      expect(converter.isSwitchedActive, isFalse);

      converter.swapUnits();
      expect(converter.isSwitchedActive, isTrue);

      converter.sendCommand(UNIT_CMD_2);
      expect(converter.isSwitchedActive, isFalse);
      expect(converter.fromValue, equals('2'));
    });

    test('saveUserPreferences and restoreUserPreferences round-trip', () {
      converter.setCategory(2); // Temperature
      converter.setFromUnit(301); // Fahrenheit
      converter.setToUnit(300); // Celsius

      final saved = converter.saveUserPreferences();
      expect(saved, isNotEmpty);

      final other = UnitConverter();
      try {
        other.restoreUserPreferences(saved);
        expect(other.currentCategory, equals(2));
        expect(other.fromUnit, equals(301));
        expect(other.toUnit, equals(300));

        other.sendCommand(UNIT_CMD_3);
        other.sendCommand(UNIT_CMD_2);
        expect(other.toValue, equals('0'));
      } finally {
        other.dispose();
      }
    });

    test('display and maxDigits callbacks fire properly', () {
      final events = <(String, String)>[];
      var maxDigitsFired = false;

      converter.setDisplayCallback((from, to) {
        events.add((from, to));
      });
      converter.setMaxDigitsCallback(() {
        maxDigitsFired = true;
      });

      converter.setCategory(0); // Length
      converter.setFromUnit(100); // Meter
      converter.setToUnit(102); // Centimeter

      // Enter 16 digits (> MAXIMUMDIGITSALLOWED = 15) to trigger maxDigits
      for (var i = 0; i < 16; i++) {
        converter.sendCommand(UNIT_CMD_1);
      }

      expect(events, isNotEmpty);
      expect(maxDigitsFired, isTrue);
    });
  });

  group('DateCalculator', () {
    test('difference between identical dates is zero', () {
      final d = DateTime(2026, 6, 15);
      final diff = DateCalculator.calculateDifference(d, d);
      expect(diff.isZero, isTrue);
      expect(DateCalculator.differenceInDays(d, d), equals(0));
    });

    test('difference is order-independent and handles leap years', () {
      final d1 = DateTime(2024, 1, 1);
      final d2 = DateTime(2025, 1, 1);

      expect(
        DateCalculator.calculateDifference(d1, d2),
        equals(const DateDifference(years: 1)),
      );
      expect(
        DateCalculator.calculateDifference(d2, d1),
        equals(const DateDifference(years: 1)),
      );
      expect(DateCalculator.differenceInDays(d1, d2), equals(366));
    });

    test('multi-unit breakdown matches Windows Calculator', () {
      final d1 = DateTime(2020, 1, 15);
      final d2 = DateTime(2023, 4, 25);

      // 2020-01-15 -> 2023-01-15 (3y) -> 2023-04-15 (3m) -> 2023-04-22 (1w) -> 2023-04-25 (3d)
      expect(
        DateCalculator.calculateDifference(d1, d2),
        equals(const DateDifference(years: 3, months: 3, weeks: 1, days: 3)),
      );

      // Days-only format
      expect(
        DateCalculator.calculateDifference(d1, d2, outputFormat: DateUnit.day),
        equals(DateDifference(days: DateCalculator.differenceInDays(d1, d2))),
      );
    });

    test('addDuration clamps month-end dates properly', () {
      expect(
        DateCalculator.addDuration(
          DateTime(2024, 1, 31),
          const DateDifference(months: 1),
        ),
        equals(DateTime.utc(2024, 2, 29)),
      );
      expect(
        DateCalculator.addDuration(
          DateTime(2023, 1, 31),
          const DateDifference(months: 1),
        ),
        equals(DateTime.utc(2023, 2, 28)),
      );
    });

    test('subtractDuration applies smaller units before larger units', () {
      // 2024-03-31 - 1 month = 2024-02-29
      expect(
        DateCalculator.subtractDuration(
          DateTime(2024, 3, 31),
          const DateDifference(months: 1),
        ),
        equals(DateTime.utc(2024, 2, 29)),
      );
      // 2024-03-01 - 1 day - 1 month: 2024-02-29 - 1 month = 2024-01-29
      expect(
        DateCalculator.subtractDuration(
          DateTime(2024, 3, 1),
          const DateDifference(months: 1, days: 1),
        ),
        equals(DateTime.utc(2024, 1, 29)),
      );
    });
  });
}
