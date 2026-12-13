import 'package:wincalc_engine/wincalc_engine.dart';

/// Validates and translates clipboard / text expressions into calculator
/// commands, modeled after Windows Calculator's `CopyPasteManager` and
/// `StandardCalculatorViewModel.OnPaste`.
abstract final class PasteValidator {
  static const int maxPasteableLength = 512;
  static const int maxExponentLength = 4;

  static final RegExp _decimalNumberRe = RegExp(
    r'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d{1,4})?$',
  );
  static final RegExp _standardExprRe = RegExp(
    r'^[0-9+\-*/.eE]+$',
  );
  static final RegExp _scientificExprRe = RegExp(
    r'^[0-9+\-*/().^%eE]+$',
  );
  static final RegExp _hexTokenRe = RegExp(
    r'^(?:0[xX])?([0-9a-fA-F]+)(?:[uU]?[lL]{0,2}|[hH])?$',
  );
  static final RegExp _decTokenRe = RegExp(
    r'^[+-]?(?:0[nN])?([0-9]+)(?:[uU]?[lL]{0,2})?$',
  );
  static final RegExp _octTokenRe = RegExp(
    r'^(?:0[oOtT])?([0-7]+)(?:[uU]?[lL]{0,2})?$',
  );
  static final RegExp _binTokenRe = RegExp(
    r'^(?:0[bByY])?([01]+)(?:[uU]?[lL]{0,2}|[bB])?$',
  );

  /// Validates and normalizes [rawText] for the given calculator [mode],
  /// [radix], and [wordWidth].
  ///
  /// Returns a normalized string ready for [toCommands], or `null` if invalid.
  static String? validate(
    String rawText, {
    required CalcMode mode,
    CalcRadixType radix = CalcRadixType.CALC_RADIX_DECIMAL,
    CalcWordType wordWidth = CalcWordType.CALC_WORD_QWORD,
    String decimalSeparator = '.',
    String thousandSeparator = ',',
  }) {
    if (rawText.isEmpty || rawText.length > maxPasteableLength) {
      return null;
    }

    var text = rawText.trim();
    if (text.isEmpty) return null;

    // Normalize common Unicode math symbols
    text = text
        .replaceAll('\u2212', '-') // minus sign
        .replaceAll('\u00D7', '*') // multiplication sign
        .replaceAll('\u00F7', '/'); // division sign

    // Strip whitespace & grouping separators
    text = text.replaceAll(RegExp(r'\s+'), '');
    if (thousandSeparator.isNotEmpty && thousandSeparator != decimalSeparator) {
      text = text.replaceAll(thousandSeparator, '');
    }

    // Normalize custom decimal separator to '.'
    if (decimalSeparator != '.' && decimalSeparator.isNotEmpty) {
      if (text.contains('.')) return null;
      text = text.replaceAll(decimalSeparator, '.');
    }

    // Strip optional trailing '='
    if (text.endsWith('=')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.isEmpty) return null;

    switch (mode) {
      case CalcMode.CALC_MODE_STANDARD:
        if (_decimalNumberRe.hasMatch(text)) {
          return text;
        }
        if (!_standardExprRe.hasMatch(text)) return null;
        return _validateArithmeticExpression(text, allowParens: false)
            ? text
            : null;

      case CalcMode.CALC_MODE_SCIENTIFIC:
        if (_decimalNumberRe.hasMatch(text)) {
          return text;
        }
        if (!_scientificExprRe.hasMatch(text)) return null;
        return _validateArithmeticExpression(text, allowParens: true)
            ? text
            : null;

      case CalcMode.CALC_MODE_PROGRAMMER:
        return _validateProgrammer(text, radix, wordWidth);
    }
  }

  static bool _validateArithmeticExpression(
    String text, {
    required bool allowParens,
  }) {
    var depth = 0;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == '(') {
        if (!allowParens) return false;
        depth++;
      } else if (ch == ')') {
        if (!allowParens || depth == 0) return false;
        depth--;
      }
    }
    if (depth != 0) return false;

    // Must contain at least one digit
    if (!RegExp(r'\d').hasMatch(text)) return false;

    // Disallow multiple decimal points in a single operand
    final tokens = text.split(RegExp(r'[+\-*/()^%]'));
    for (final tok in tokens) {
      if (tok.isEmpty) continue;
      if ('.'.allMatches(tok).length > 1) return false;
      final eCount = RegExp(r'[eE]').allMatches(tok).length;
      if (eCount > 1) return false;
    }
    return true;
  }

  static String? _validateProgrammer(
    String rawText,
    CalcRadixType radix,
    CalcWordType wordWidth,
  ) {
    // Allow C/C++/Dart digit separators in programmer mode
    final cleaned = rawText.replaceAll(RegExp(r"[_'`]"), '');
    if (cleaned.isEmpty) return null;

    final maxBits = switch (wordWidth) {
      CalcWordType.CALC_WORD_QWORD => 64,
      CalcWordType.CALC_WORD_DWORD => 32,
      CalcWordType.CALC_WORD_WORD => 16,
      CalcWordType.CALC_WORD_BYTE => 8,
    };

    String? normalizedDigits;
    var isNegative = false;

    switch (radix) {
      case CalcRadixType.CALC_RADIX_HEX:
        final m = _hexTokenRe.firstMatch(cleaned);
        if (m == null) return null;
        normalizedDigits = m.group(1)!.toUpperCase();
        final parsed = BigInt.tryParse(normalizedDigits, radix: 16);
        if (parsed == null || parsed.bitLength > maxBits) return null;
      case CalcRadixType.CALC_RADIX_DECIMAL:
        final m = _decTokenRe.firstMatch(cleaned);
        if (m == null) return null;
        isNegative = cleaned.startsWith('-');
        normalizedDigits = m.group(1)!;
        final parsed = BigInt.tryParse(
          isNegative ? '-$normalizedDigits' : normalizedDigits,
        );
        if (parsed == null) return null;
        final minSigned = -(BigInt.one << (maxBits - 1));
        final maxUnsigned = (BigInt.one << maxBits) - BigInt.one;
        if (parsed < minSigned || parsed > maxUnsigned) return null;
      case CalcRadixType.CALC_RADIX_OCTAL:
        final m = _octTokenRe.firstMatch(cleaned);
        if (m == null) return null;
        normalizedDigits = m.group(1)!;
        final parsed = BigInt.tryParse(normalizedDigits, radix: 8);
        if (parsed == null || parsed.bitLength > maxBits) return null;
      case CalcRadixType.CALC_RADIX_BINARY:
        final m = _binTokenRe.firstMatch(cleaned);
        if (m == null) return null;
        normalizedDigits = m.group(1)!;
        final parsed = BigInt.tryParse(normalizedDigits, radix: 2);
        if (parsed == null || parsed.bitLength > maxBits) return null;
    }

    return isNegative ? '-$normalizedDigits' : normalizedDigits;
  }

  /// Translates a normalized string returned by [validate] into engine
  /// command codes (`CMD_*`), mirroring `StandardCalculatorViewModel.OnPaste`.
  static List<int> toCommands(
    String validated, {
    required CalcMode mode,
  }) {
    final commands = <int>[];
    final isProgrammer = mode == CalcMode.CALC_MODE_PROGRAMMER;

    var isFirstLegalChar = true;
    var isPreviousOperator = false;
    var sendNegate = false;
    final negateStack = <bool>[];

    var i = 0;
    while (i < validated.length) {
      final ch = validated[i];
      var sendCommand = true;
      final mapped = _mapChar(ch, isProgrammer: isProgrammer);
      if (mapped == null) {
        i++;
        continue;
      }

      var cmd = mapped.$1;
      var canSendNegate = mapped.$2;

      if (isFirstLegalChar || isPreviousOperator) {
        isFirstLegalChar = false;
        isPreviousOperator = false;

        if (cmd == CMD_SUBTRACT) {
          sendNegate = true;
          sendCommand = false;
        } else if (cmd == CMD_ADD) {
          sendCommand = false;
        }
      }

      switch (cmd) {
        case CMD_OPENP:
          negateStack.add(sendNegate);
          sendNegate = false;
        case CMD_CLOSEP:
          if (negateStack.isNotEmpty) {
            sendNegate = negateStack.removeLast();
            canSendNegate = true;
          } else {
            sendCommand = false;
          }
        case CMD_ADD:
        case CMD_SUBTRACT:
        case CMD_MULTIPLY:
        case CMD_DIVIDE:
        case CMD_POWER:
        case CMD_MOD:
          isPreviousOperator = true;
      }

      if (sendCommand) {
        commands.add(cmd);
        if (sendNegate) {
          if (canSendNegate) {
            commands.add(CMD_NEGATE);
          }
          if (cmd != CMD_0 && cmd != CMD_DECIMAL) {
            sendNegate = false;
          }
        }
      }

      if (cmd == CMD_EXP && i + 1 < validated.length) {
        final next = validated[i + 1];
        if (next == '-') {
          commands.add(CMD_NEGATE);
          i++;
        } else if (next == '+') {
          i++;
        }
      }

      i++;
    }

    return commands;
  }

  static (int command, bool canSendNegate)? _mapChar(
    String ch, {
    required bool isProgrammer,
  }) {
    return switch (ch) {
      '0' => (CMD_0, false),
      '1' => (CMD_1, true),
      '2' => (CMD_2, true),
      '3' => (CMD_3, true),
      '4' => (CMD_4, true),
      '5' => (CMD_5, true),
      '6' => (CMD_6, true),
      '7' => (CMD_7, true),
      '8' => (CMD_8, true),
      '9' => (CMD_9, true),
      '.' => (CMD_DECIMAL, false),
      '+' => (CMD_ADD, false),
      '-' => (CMD_SUBTRACT, false),
      '*' => (CMD_MULTIPLY, false),
      '/' => (CMD_DIVIDE, false),
      '^' => (CMD_POWER, false),
      '%' => (CMD_MOD, false),
      '(' => (CMD_OPENP, false),
      ')' => (CMD_CLOSEP, false),
      'a' || 'A' => (CMD_A, true),
      'b' || 'B' => (CMD_B, true),
      'c' || 'C' => (CMD_C, true),
      'd' || 'D' => (CMD_D, true),
      'e' || 'E' => isProgrammer ? (CMD_E, true) : (CMD_EXP, false),
      'f' || 'F' => (CMD_F, true),
      _ => null,
    };
  }
}
