import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/widgets.dart';
import 'package:test/test.dart';
import 'package:wincalc_engine/wincalc_engine.dart';

void main() {
  group('Part 1: High-Priority Bug Fixes', () {
    test('History replay preserves negative operands (-5 + 3 = -2)', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      // Compute (-5) + 3 = -2
      calc.sendDigit(5);
      calc.sendCommand(CMD_NEGATE);
      calc.sendCommand(CMD_ADD);
      calc.sendDigit(3);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '-2');
      expect(calc.historyCount, 1);

      // Clear and replay from history directly
      calc.sendCommand(CMD_CLEAR);
      expect(calc.primaryDisplay, '0');
      calc.loadHistoryAt(0);
      expect(calc.primaryDisplay, '-2');

      // Export -> clear -> import -> replay round-trip
      final exported = calc.exportHistoryJson();
      calc.clearHistory();
      expect(calc.historyCount, 0);
      calc.importHistoryJson(exported);
      expect(calc.historyCount, 1);

      calc.sendCommand(CMD_CLEAR);
      calc.loadHistoryAt(0);
      expect(calc.primaryDisplay, '-2');
    });

    test('History replay ignores disallowed commands in imported JSON', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      // Produce a real exported history item for "4 + 5 =" and inject
      // disallowed commands: ModeProgrammer (209) and Clear (81)
      calc.sendDigit(4);
      calc.sendCommand(CMD_ADD);
      calc.sendDigit(5);
      calc.sendCommand(CMD_EQUALS);
      final exported = jsonDecode(calc.exportHistoryJson()) as List<dynamic>;
      final item = exported[0] as Map<String, dynamic>;
      final cmds = (item['commands'] as List<dynamic>).toList();
      // Insert UnaryCommand (type 0) with ModeProgrammer (209) and Clear (81)
      cmds.insert(2, {'type': 0, 'commands': [209]});
      cmds.insert(3, {'type': 0, 'commands': [81]});
      item['commands'] = cmds;

      calc.clearHistory();
      calc.sendCommand(CMD_CLEAR);
      calc.importHistoryJson(jsonEncode(exported));
      expect(calc.historyCount, 1);
      expect(calc.currentMode, CalcMode.CALC_MODE_STANDARD);

      calc.loadHistoryAt(0);
      expect(calc.currentMode, CalcMode.CALC_MODE_STANDARD);
      expect(calc.primaryDisplay, '9');
    });

    test('clearHistoryForMode clears target mode without side effects', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      // Standard mode: 2 + 3 = 5
      calc.sendDigit(2);
      calc.sendCommand(CMD_ADD);
      calc.sendDigit(3);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.historyCount, 1);

      // Switch to Scientific mode: 4 * 5 = 20, then type 99
      calc.setScientificMode();
      calc.sendDigit(4);
      calc.sendCommand(CMD_MULTIPLY);
      calc.sendDigit(5);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.historyCount, 1);

      calc.sendNumber(99);
      expect(calc.primaryDisplay, '99');

      // Clear Standard history while active in Scientific mode
      calc.clearHistoryForMode(CalcMode.CALC_MODE_STANDARD);
      expect(calc.currentMode, CalcMode.CALC_MODE_SCIENTIFIC);
      expect(calc.primaryDisplay, '99');
      expect(calc.historyCount, 1);
      expect(calc.getHistoryCountForMode(CalcMode.CALC_MODE_STANDARD), 0);

      // Clearing Programmer mode does not affect Scientific mode
      calc.clearHistoryForMode(CalcMode.CALC_MODE_PROGRAMMER);
      expect(calc.currentMode, CalcMode.CALC_MODE_SCIENTIFIC);
      expect(calc.historyCount, 1);
    });

    test('UnitConverter sets distinct default from/to units for all 12 categories', () {
      final converter = UnitConverter();
      addTearDown(converter.dispose);

      expect(converter.categoryCount, 12);
      for (var i = 0; i < converter.categoryCount; i++) {
        final catId = converter.getCategoryId(i);
        converter.setCategory(catId);
        expect(
          converter.fromUnit,
          isNot(equals(converter.toUnit)),
          reason: 'Category $catId should have distinct default from/to units',
        );
      }
    });

    test('UnitConverter handles negative and zero temperatures safely in suggested values', () {
      final converter = UnitConverter();
      addTearDown(converter.dispose);

      // Category 2 = Temperature (default Celsius -> Fahrenheit)
      converter.setCategory(2);
      converter.sendCommand(4);
      converter.sendCommand(0);
      converter.sendCommand(11); // Negate -> -40
      expect(converter.fromValue, '-40');
      expect(converter.toValue, '-40');
      expect(converter.suggestedCount, greaterThanOrEqualTo(0));

      // Verify zero value does not produce NaN/crash in log10
      converter.reset();
      expect(converter.fromValue, '0');
      expect(converter.suggestedCount, greaterThanOrEqualTo(0));
    });

    test('Calculator.sendNumber supports scientific notation and rejects non-finite values', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      expect(() => calc.sendNumber(double.nan), throwsArgumentError);
      expect(() => calc.sendNumber(double.infinity), throwsArgumentError);
      expect(
        () => calc.sendNumber(double.negativeInfinity),
        throwsArgumentError,
      );

      // Positive small scientific notation: 1e-7 * 10000000 = 1
      calc.setScientificMode();
      calc.sendNumber(1e-7);
      calc.sendCommand(CMD_MULTIPLY);
      calc.sendNumber(10000000);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '1');

      // Negative small scientific notation: -2.5e-3 * 1000 = -2.5
      calc.sendCommand(CMD_CLEAR);
      calc.sendNumber(-2.5e-3);
      calc.sendCommand(CMD_MULTIPLY);
      calc.sendNumber(1000);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '-2.5');

      // Large positive exponent: 1.5e22 / 1.5e21 = 10
      calc.sendCommand(CMD_CLEAR);
      calc.sendNumber(1.5e22);
      calc.sendCommand(CMD_DIVIDE);
      calc.sendNumber(1.5e21);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '10');
    });

    test('C wrapper supports null-buffer length query and UTF-8 boundary-safe truncation', () {
      final raw = calculator_create();
      addTearDown(() => calculator_destroy(raw));

      // Produce an expression containing multi-byte UTF-8: "√(2)" or "5 × 3 ="
      calculator_send_command(raw, CMD_5);
      calculator_send_command(raw, CMD_MULTIPLY);
      calculator_send_command(raw, CMD_3);
      calculator_send_command(raw, CMD_EQUALS);

      final exactLen = calculator_get_expression(raw, nullptr, 0);
      expect(exactLen, greaterThan(0));

      // Probe every buffer size from 1..exactLen+1 to guarantee valid UTF-8
      for (var bufSize = 1; bufSize <= exactLen + 1; bufSize++) {
        final buf = calloc<Char>(bufSize);
        try {
          final written = calculator_get_expression(raw, buf, bufSize);
          expect(written, greaterThanOrEqualTo(0));
          expect(written, lessThan(bufSize));
          final decoded = buf.cast<Utf8>().toDartString();
          expect(decoded.length, greaterThanOrEqualTo(0));
        } finally {
          calloc.free(buf);
        }
      }
    });
  });

  group('Part 3: New Features & Optimizations', () {
    test('PasteValidator & Calculator.paste in Standard, Scientific, and Programmer modes', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      // Standard: thousand separator + trailing '='
      expect(calc.paste('1,234.5 + 2.5 ='), isTrue);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '1,237');

      // Standard: Unicode operators
      calc.sendCommand(CMD_CLEAR);
      expect(calc.paste('10 × 3 − 4 ÷ 2'), isTrue);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '13');

      // Scientific: parentheses and unary minus
      calc.setScientificMode();
      expect(calc.paste('-(2 + 3) * 4'), isTrue);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '-20');

      // Scientific: exponential notation
      calc.sendCommand(CMD_CLEAR);
      expect(calc.paste('1.5e-3'), isTrue);
      calc.sendCommand(CMD_MULTIPLY);
      calc.sendNumber(1000);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.primaryDisplay, '1.5');

      // Programmer: Hex, Bin, Oct with prefixes and digit separators
      calc.setProgrammerMode();
      calc.radix = CalcRadixType.CALC_RADIX_HEX;
      expect(calc.paste('0xFF_00'), isTrue);
      expect(calc.hexResult.replaceAll(' ', ''), 'FF00');

      calc.radix = CalcRadixType.CALC_RADIX_BINARY;
      expect(calc.paste('0b1010_0101'), isTrue);
      expect(calc.decResult, '165');

      calc.radix = CalcRadixType.CALC_RADIX_OCTAL;
      expect(calc.paste('0o77'), isTrue);
      expect(calc.decResult, '63');

      // Programmer: overflow rejected for BYTE width
      calc.wordWidth = CalcWordType.CALC_WORD_BYTE;
      calc.radix = CalcRadixType.CALC_RADIX_HEX;
      expect(calc.paste('0x1FF'), isFalse);
      expect(calc.hasError, isTrue);

      // Invalid text triggers paste error
      calc.setStandardMode();
      expect(calc.paste('not a valid expression'), isFalse);
      expect(calc.hasError, isTrue);
    });

    test('Structured expressionTokens getter and callback', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      List<ExpressionToken>? lastCallbackTokens;
      calc.setExpressionTokensCallback((tokens) {
        lastCallbackTokens = tokens;
      });

      calc.sendDigit(5);
      calc.sendCommand(CMD_ADD);
      calc.sendDigit(3);
      calc.sendCommand(CMD_EQUALS);

      final tokens = calc.expressionTokens;
      expect(tokens, isNotEmpty);
      expect(lastCallbackTokens, isNotNull);
      expect(lastCallbackTokens, equals(tokens));

      final texts = tokens.map((t) => t.text).toList();
      expect(texts, containsAllInOrder(['5', '+', '3', '=']));
    });

    test('Pluggable Currency Converter category, conversion, symbols, ratio, and disable', () {
      final converter = UnitConverter();
      addTearDown(converter.dispose);

      expect(converter.categoryCount, 12);

      final loaded = converter.setCurrencyRates(
        const [
          CurrencyRate(
            id: 2001,
            code: 'USD',
            name: 'US Dollar',
            country: 'United States',
            symbol: r'$',
            rate: 1.0,
            isSource: true,
          ),
          CurrencyRate(
            id: 2002,
            code: 'EUR',
            name: 'Euro',
            country: 'European Union',
            symbol: '€',
            rate: 0.92,
          ),
          CurrencyRate(
            id: 2003,
            code: 'CNY',
            name: 'Chinese Yuan',
            country: 'China',
            symbol: '¥',
            rate: 7.25,
            isTarget: true,
          ),
        ],
        timestamp: '2026-12-13T00:00:00Z',
      );
      expect(loaded, 3);
      expect(converter.categoryCount, 13);

      converter.setCategory(UnitConverter.currencyCategoryId);
      expect(converter.currentCategory, UnitConverter.currencyCategoryId);
      expect(converter.unitCount, 3);
      expect(converter.currencySymbols, (r'$', '¥'));
      expect(converter.currencyRatioEquality, contains('USD'));
      expect(converter.currencyRatioEquality, contains('CNY'));
      expect(converter.currencyRatioEquality, contains('7.25'));
      expect(converter.currencyTimestamp, '2026-12-13T00:00:00Z');

      // Convert 100 USD -> 725 CNY
      converter.sendCommand(1);
      converter.sendCommand(0);
      converter.sendCommand(0);
      expect(converter.fromValue, '100');
      expect(converter.toValue, '725');

      // Switch target to EUR (id 2002) -> 92 EUR
      converter.setToUnit(2002);
      expect(converter.toValue, '92');
      expect(converter.currencySymbols, (r'$', '€'));

      // Disable currency category with empty list
      expect(converter.setCurrencyRates(const []), 0);
      expect(converter.categoryCount, 12);
      expect(
        converter.currentCategory,
        isNot(equals(UnitConverter.currencyCategoryId)),
      );
    });

    test('CalculatorError and CalculatorErrorLocalizer', () {
      final calc = Calculator();
      addTearDown(calc.dispose);

      // Normal value passes through unchanged
      calc.sendNumber(42);
      expect(calc.hasError, isFalse);
      expect(calc.currentError, isNull);
      expect(calc.localizedPrimaryDisplay(const Locale('zh')), '42');

      // Divide by zero
      calc.sendCommand(CMD_DIVIDE);
      calc.sendDigit(0);
      calc.sendCommand(CMD_EQUALS);
      expect(calc.hasError, isTrue);
      expect(calc.currentError, CalculatorError.divideByZero);
      expect(
        calc.localizedPrimaryDisplay(const Locale('en')),
        'Cannot divide by zero',
      );
      expect(
        calc.localizedPrimaryDisplay(const Locale('zh')),
        '除数不能为零',
      );
      expect(
        calc.localizedPrimaryDisplay(
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        ),
        '無法除以零',
      );
      expect(
        calc.localizedPrimaryDisplay(const Locale('zh', 'TW')),
        '無法除以零',
      );
      expect(
        calc.localizedPrimaryDisplay(const Locale('ja')),
        '0 で割ることはできません',
      );
      expect(
        calc.localizedPrimaryDisplay(const Locale('fr')),
        'Nous ne pouvons pas diviser par zéro',
      );
      // Unknown locale falls back to English
      expect(
        calc.localizedPrimaryDisplay(const Locale('zz')),
        'Cannot divide by zero',
      );
    });
  });
}
