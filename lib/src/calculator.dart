import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/widgets.dart';
import 'package:wincalc_engine/wincalc_engine.dart';

/// A single token in the calculator's formatted expression display.
class ExpressionToken {
  /// Display text of this token (e.g. `"5"`, `"+"`, `"("`, `"sin"`).
  final String text;

  /// Index into the underlying expression command list (`-1` for spacing or
  /// non-command punctuation).
  final int commandIndex;

  const ExpressionToken({
    required this.text,
    required this.commandIndex,
  });

  factory ExpressionToken.fromJson(Map<String, dynamic> json) =>
      ExpressionToken(
        text: json['text'] as String? ?? '',
        commandIndex: (json['commandIndex'] as num?)?.toInt() ?? -1,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpressionToken &&
          other.text == text &&
          other.commandIndex == commandIndex;

  @override
  int get hashCode => Object.hash(text, commandIndex);

  @override
  String toString() => 'ExpressionToken("$text", cmdIndex: $commandIndex)';
}

/// A single calculation history entry.
class CalculatorHistoryItem {
  /// Formatted expression string (e.g. `"5 + 3 ="`).
  final String expression;

  /// Formatted result string (e.g. `"8"`).
  final String result;

  const CalculatorHistoryItem({
    required this.expression,
    required this.result,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalculatorHistoryItem &&
          other.expression == expression &&
          other.result == result;

  @override
  int get hashCode => Object.hash(expression, result);

  @override
  String toString() => 'CalculatorHistoryItem($expression => $result)';
}

/// High-level, memory-safe Dart wrapper around the native Windows Calculator
/// engine (`CalcManager`).
///
/// Automatically attaches a [NativeFinalizer] to prevent native memory leaks,
/// while still supporting deterministic cleanup via [dispose].
///
/// **Concurrency note**: Upstream `Ratpack` maintains process-global radix,
/// precision, and decimal separator constants. Use [Calculator] sequentially
/// on a single isolate and avoid interleaving multiple instances with
/// conflicting radices, precisions, or locale separators concurrently.
class Calculator implements Finalizable {
  static final NativeFinalizer _finalizer = NativeFinalizer(
    Native.addressOf<NativeFunction<Void Function(Pointer<CalculatorInstance>)>>(
      calculator_destroy,
    ).cast(),
  );

  final Pointer<CalculatorInstance> _instance;
  bool _disposed = false;

  // Managed native callables so they can be closed cleanly on dispose/replace
  NativeCallable<CalcDisplaySetPrimaryDisplayCallbackFunction>? _primaryCb;
  NativeCallable<CalcDisplaySetIsInErrorCallbackFunction>? _isInErrorCb;
  NativeCallable<CalcDisplaySetExpressionCallbackFunction>? _expressionCb;
  NativeCallable<CalcDisplaySetExpressionTokensCallbackFunction>?
      _expressionTokensCb;
  NativeCallable<CalcDisplaySetParenthesisCallbackFunction>? _parenthesisCb;
  NativeCallable<CalcDisplayOnNoRightParenAddedCallbackFunction>? _noRightParenCb;
  NativeCallable<CalcDisplayMaxDigitsReachedCallbackFunction>? _maxDigitsCb;
  NativeCallable<CalcDisplayBinaryOperatorReceivedCallbackFunction>? _binaryOpCb;
  NativeCallable<CalcDisplayOnHistoryItemAddedCallbackFunction>? _historyAddedCb;
  NativeCallable<CalcDisplaySetMemorizedNumbersCallbackFunction>? _memorizedNumsCb;
  NativeCallable<CalcDisplayMemoryItemChangedCallbackFunction>? _memoryChangedCb;
  NativeCallable<CalcDisplayInputChangedCallbackFunction>? _inputChangedCb;

  /// Creates a new calculator instance in Standard mode.
  Calculator({CalcMode initialMode = CalcMode.CALC_MODE_STANDARD})
    : _instance = calculator_create() {
    _finalizer.attach(this, _instance.cast(), detach: this);
    if (initialMode != CalcMode.CALC_MODE_STANDARD) {
      setMode(initialMode);
    }
  }

  /// Whether this instance has been disposed.
  bool get isDisposed => _disposed;

  /// Releases the underlying native calculator instance and any registered
  /// callbacks. Safe to call more than once.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _clearAllCallbacks();
    _finalizer.detach(this);
    calculator_destroy(_instance);
  }

  void _checkNotDisposed() {
    if (_disposed) {
      throw StateError('Calculator instance has already been disposed.');
    }
  }

  // ── Mode ────────────────────────────────────────────────────────────

  /// Switches the calculator to [mode].
  void setMode(CalcMode mode) {
    _checkNotDisposed();
    switch (mode) {
      case CalcMode.CALC_MODE_STANDARD:
        calculator_set_standard_mode(_instance);
      case CalcMode.CALC_MODE_SCIENTIFIC:
        calculator_set_scientific_mode(_instance);
      case CalcMode.CALC_MODE_PROGRAMMER:
        calculator_set_programmer_mode(_instance);
    }
  }

  void setStandardMode() => setMode(CalcMode.CALC_MODE_STANDARD);
  void setScientificMode() => setMode(CalcMode.CALC_MODE_SCIENTIFIC);
  void setProgrammerMode() => setMode(CalcMode.CALC_MODE_PROGRAMMER);

  /// The currently active calculator mode.
  CalcMode get currentMode {
    _checkNotDisposed();
    return CalcMode.fromValue(calculator_get_current_mode(_instance));
  }

  // ── Commands & Input ────────────────────────────────────────────────

  /// Sends a raw engine command (see `CMD_*` constants).
  void sendCommand(int command) {
    _checkNotDisposed();
    calculator_send_command(_instance, command);
  }

  /// Sends a single decimal digit (`0`-`9`).
  void sendDigit(int digit) {
    if (digit < 0 || digit > 9) {
      throw RangeError.range(digit, 0, 9, 'digit');
    }
    sendCommand(CMD_0 + digit);
  }

  /// Sends a single hexadecimal digit (`0`-`15`).
  void sendHexDigit(int digit) {
    if (digit < 0 || digit > 15) {
      throw RangeError.range(digit, 0, 15, 'digit');
    }
    sendCommand(CMD_0 + digit);
  }

  /// Sends a finite numeric value (digits, optional `.`, leading `-`, and
  /// scientific notation such as `1e-7` or `-2.5e+10`).
  ///
  /// Throws [ArgumentError] if [value] is `NaN` or infinite.
  void sendNumber(num value) {
    if (value is double && !value.isFinite) {
      throw ArgumentError.value(value, 'value', 'Number must be finite');
    }
    final str = value.toString().toLowerCase();
    final parts = str.split('e');
    final mantissa = parts[0];

    var mantissaNegative = false;
    for (var i = 0; i < mantissa.length; i++) {
      final ch = mantissa[i];
      if (ch == '-') {
        mantissaNegative = true;
      } else if (ch == '.') {
        sendCommand(CMD_DECIMAL);
      } else {
        final digit = int.tryParse(ch);
        if (digit != null) {
          sendDigit(digit);
        }
      }
    }
    if (mantissaNegative) {
      sendCommand(CMD_NEGATE);
    }

    if (parts.length == 2) {
      final expStr = parts[1];
      sendCommand(CMD_EXP);
      var expStart = 0;
      if (expStr.startsWith('-')) {
        sendCommand(CMD_NEGATE);
        expStart = 1;
      } else if (expStr.startsWith('+')) {
        expStart = 1;
      }
      for (var i = expStart; i < expStr.length; i++) {
        final digit = int.tryParse(expStr[i]);
        if (digit != null) {
          sendDigit(digit);
        }
      }
    }
  }

  /// Toggles bit at [bitPosition] (`0`-`63`) in Programmer mode.
  void toggleBit(int bitPosition) {
    if (bitPosition < 0 || bitPosition > 63) {
      throw RangeError.range(bitPosition, 0, 63, 'bitPosition');
    }
    sendCommand(calc_cmd_binpos(bitPosition));
  }

  // ── Display & State ─────────────────────────────────────────────────

  /// Current primary display text.
  String get primaryDisplay {
    _checkNotDisposed();
    return _readString(
      1024,
      (b, s) => calculator_get_primary_display(_instance, b, s),
    );
  }

  /// Current expression display text.
  String get expression {
    _checkNotDisposed();
    return _readString(
      2048,
      (b, s) => calculator_get_expression(_instance, b, s),
    );
  }

  /// Structured tokens of the current expression display (matching Windows
  /// Calculator's `HistoryToken[]`), including each token's command index.
  List<ExpressionToken> get expressionTokens {
    _checkNotDisposed();
    final json = _readString(
      4096,
      (b, s) => calculator_get_expression_tokens_json(_instance, b, s),
    );
    if (json.isEmpty) return const [];
    final decoded = jsonDecode(json);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ExpressionToken.fromJson)
        .toList();
  }

  /// Validates and pastes [rawText] into the calculator (mirroring Windows
  /// Calculator's `CopyPasteManager` + `OnPaste`).
  ///
  /// Returns `true` if the text was valid and applied; otherwise triggers
  /// [displayPasteError] and returns `false`.
  bool paste(String rawText, {String thousandSeparator = ','}) {
    _checkNotDisposed();
    final mode = currentMode;
    final validated = PasteValidator.validate(
      rawText,
      mode: mode,
      radix: radix,
      wordWidth: wordWidth,
      decimalSeparator: decimalSeparator,
      thousandSeparator: thousandSeparator,
    );
    if (validated == null) {
      displayPasteError();
      return false;
    }

    sendCommand(CMD_CENTR);
    final commands = PasteValidator.toCommands(validated, mode: mode);
    for (final cmd in commands) {
      sendCommand(cmd);
    }
    return true;
  }

  /// Whether the engine is currently in an error state.
  bool get hasError {
    _checkNotDisposed();
    return calculator_has_error(_instance) != 0;
  }

  /// Structured [CalculatorError] when [hasError] is true, or `null`.
  CalculatorError? get currentError {
    if (!hasError) return null;
    return CalculatorError.fromEngineDisplay(primaryDisplay);
  }

  /// Returns [primaryDisplay], translating engine error strings into [locale]
  /// when [hasError] is true.
  String localizedPrimaryDisplay(Locale locale) {
    final raw = primaryDisplay;
    if (!hasError) return raw;
    return CalculatorErrorLocalizer.localizeDisplay(raw, locale);
  }

  /// Whether the current input buffer is empty.
  bool get isInputEmpty {
    _checkNotDisposed();
    return calculator_is_input_empty(_instance) != 0;
  }

  /// Whether the engine is currently recording digit input.
  bool get isEngineRecording {
    _checkNotDisposed();
    return calculator_is_engine_recording(_instance) != 0;
  }

  /// Number of currently open parentheses.
  int get parenthesisCount {
    _checkNotDisposed();
    return calculator_get_parenthesis_count(_instance);
  }

  /// Active decimal separator character (default `"."`).
  String get decimalSeparator {
    _checkNotDisposed();
    return _readString(
      16,
      (b, s) => calculator_get_decimal_separator(_instance, b, s),
    );
  }

  /// Resets the calculator to Standard mode, clears state, and optionally
  /// clears memory slots.
  void reset({bool clearMemory = true}) {
    _checkNotDisposed();
    calculator_reset(_instance, clearMemory ? 1 : 0);
  }

  /// Triggers the engine's invalid-paste error state.
  void displayPasteError() {
    _checkNotDisposed();
    calculator_display_paste_error(_instance);
  }

  /// Overrides the calculation precision (number of significant digits).
  void setPrecision(int precision) {
    _checkNotDisposed();
    if (precision <= 0) {
      throw ArgumentError.value(precision, 'precision', 'Must be positive');
    }
    calculator_set_precision(_instance, precision);
  }

  /// Configures locale-specific number formatting separators.
  ///
  /// Example for German formatting:
  /// ```dart
  /// calc.setLocaleSettings(
  ///   decimalSeparator: ',',
  ///   thousandSeparator: '.',
  ///   grouping: '3;0',
  /// );
  /// ```
  void setLocaleSettings({
    String? decimalSeparator,
    String? thousandSeparator,
    String? grouping,
  }) {
    _checkNotDisposed();
    final decPtr = decimalSeparator?.toNativeUtf8().cast<Char>() ?? nullptr;
    final thouPtr = thousandSeparator?.toNativeUtf8().cast<Char>() ?? nullptr;
    final grpPtr = grouping?.toNativeUtf8().cast<Char>() ?? nullptr;
    try {
      calculator_set_locale_settings(_instance, decPtr, thouPtr, grpPtr);
    } finally {
      if (decPtr != nullptr) calloc.free(decPtr);
      if (thouPtr != nullptr) calloc.free(thouPtr);
      if (grpPtr != nullptr) calloc.free(grpPtr);
    }
  }

  /// Returns a JSON snapshot of the current display expression commands.
  String getDisplayCommandsSnapshotJson() {
    _checkNotDisposed();
    return _readString(
      8192,
      (b, s) => calculator_get_display_commands_snapshot(_instance, b, s),
    );
  }

  // ── Programmer Mode ─────────────────────────────────────────────────

  CalcRadixType get radix {
    _checkNotDisposed();
    return CalcRadixType.fromValue(calculator_get_radix(_instance));
  }

  set radix(CalcRadixType value) {
    _checkNotDisposed();
    calculator_set_radix(_instance, value);
  }

  String get hexResult {
    _checkNotDisposed();
    return _readString(
      256,
      (b, s) => calculator_get_result_hex(_instance, b, s),
    );
  }

  String get decResult {
    _checkNotDisposed();
    return _readString(
      256,
      (b, s) => calculator_get_result_dec(_instance, b, s),
    );
  }

  String get octResult {
    _checkNotDisposed();
    return _readString(
      256,
      (b, s) => calculator_get_result_oct(_instance, b, s),
    );
  }

  String get binResult {
    _checkNotDisposed();
    return _readString(
      256,
      (b, s) => calculator_get_result_bin(_instance, b, s),
    );
  }

  /// 64-character binary representation (`'0'` / `'1'`) for bit panels.
  String get binaryDisplay {
    _checkNotDisposed();
    return _readString(
      65,
      (b, s) => calculator_get_binary_display(_instance, b, s),
    );
  }

  CalcWordType get wordWidth {
    _checkNotDisposed();
    return CalcWordType.fromValue(calculator_get_word_width(_instance));
  }

  set wordWidth(CalcWordType value) {
    _checkNotDisposed();
    calculator_set_word_width(_instance, value);
  }

  bool get carryFlag {
    _checkNotDisposed();
    return calculator_get_carry_flag(_instance) != 0;
  }

  set carryFlag(bool value) {
    _checkNotDisposed();
    calculator_set_carry_flag(_instance, value ? 1 : 0);
  }

  // ── Scientific Mode ─────────────────────────────────────────────────

  CalcAngleType get angleType {
    _checkNotDisposed();
    return CalcAngleType.fromValue(calculator_get_angle_type(_instance));
  }

  set angleType(CalcAngleType value) {
    _checkNotDisposed();
    calculator_set_angle_type(_instance, value);
  }

  // ── Memory ──────────────────────────────────────────────────────────

  void memoryStore() {
    _checkNotDisposed();
    calculator_memory_store(_instance);
  }

  void memoryRecall() {
    _checkNotDisposed();
    calculator_memory_recall(_instance);
  }

  void memoryAdd() {
    _checkNotDisposed();
    calculator_memory_add(_instance);
  }

  void memorySubtract() {
    _checkNotDisposed();
    calculator_memory_subtract(_instance);
  }

  void memoryClear() {
    _checkNotDisposed();
    calculator_memory_clear(_instance);
  }

  int get memoryCount {
    _checkNotDisposed();
    return calculator_memory_get_count(_instance);
  }

  String getMemoryAt(int index) {
    _checkNotDisposed();
    return _readString(
      256,
      (b, s) => calculator_memory_get_at(_instance, index, b, s),
    );
  }

  List<String> get memorizedNumbers {
    final count = memoryCount;
    return List.generate(count, getMemoryAt);
  }

  void memoryLoadAt(int index) {
    _checkNotDisposed();
    calculator_memory_load_at(_instance, index);
  }

  void memoryAddAt(int index) {
    _checkNotDisposed();
    calculator_memory_add_at(_instance, index);
  }

  void memorySubtractAt(int index) {
    _checkNotDisposed();
    calculator_memory_subtract_at(_instance, index);
  }

  void memoryClearAt(int index) {
    _checkNotDisposed();
    calculator_memory_clear_at(_instance, index);
  }

  void memoryClearAll() {
    _checkNotDisposed();
    calculator_memory_clear_all(_instance);
  }

  // ── History ─────────────────────────────────────────────────────────

  int get historyCount {
    _checkNotDisposed();
    return calculator_history_get_count(_instance);
  }

  int get maxHistorySize {
    _checkNotDisposed();
    return calculator_history_get_max_size(_instance);
  }

  bool get isInHistoryLoadMode {
    _checkNotDisposed();
    return calculator_is_in_history_load_mode(_instance) != 0;
  }

  set isInHistoryLoadMode(bool value) {
    _checkNotDisposed();
    calculator_set_history_load_mode(_instance, value ? 1 : 0);
  }

  CalculatorHistoryItem getHistoryItemAt(int index) {
    _checkNotDisposed();
    final expr = _readString(
      2048,
      (b, s) => calculator_history_get_expression_at(_instance, index, b, s),
    );
    final res = _readString(
      1024,
      (b, s) => calculator_history_get_result_at(_instance, index, b, s),
    );
    return CalculatorHistoryItem(expression: expr, result: res);
  }

  List<CalculatorHistoryItem> get historyItems {
    final count = historyCount;
    return List.generate(count, getHistoryItemAt);
  }

  void loadHistoryAt(int index) {
    _checkNotDisposed();
    calculator_history_load_at(_instance, index);
  }

  bool removeHistoryAt(int index) {
    _checkNotDisposed();
    return calculator_history_remove_at(_instance, index) != 0;
  }

  void clearHistory() {
    _checkNotDisposed();
    calculator_history_clear(_instance);
  }

  int getHistoryCountForMode(CalcMode mode) {
    _checkNotDisposed();
    return calculator_history_get_count_for_mode(_instance, mode);
  }

  List<CalculatorHistoryItem> getHistoryItemsForMode(CalcMode mode) {
    _checkNotDisposed();
    final count = getHistoryCountForMode(mode);
    return List.generate(count, (i) {
      final expr = _readString(
        2048,
        (b, s) => calculator_history_get_expression_at_for_mode(
          _instance,
          mode,
          i,
          b,
          s,
        ),
      );
      final res = _readString(
        1024,
        (b, s) => calculator_history_get_result_at_for_mode(
          _instance,
          mode,
          i,
          b,
          s,
        ),
      );
      return CalculatorHistoryItem(expression: expr, result: res);
    });
  }

  void clearHistoryForMode(CalcMode mode) {
    _checkNotDisposed();
    calculator_history_clear_for_mode(_instance, mode);
  }

  /// Serializes history items for [mode] to a JSON string (including replay
  /// commands) so they can be persisted and restored via [importHistoryJson].
  String exportHistoryJson([CalcMode? mode]) {
    _checkNotDisposed();
    final targetMode = mode ?? currentMode;
    return _readString(
      65536,
      (b, s) => calculator_history_get_json_for_mode(_instance, targetMode, b, s),
    );
  }

  /// Restores history items for the current mode from JSON produced by
  /// [exportHistoryJson].
  void importHistoryJson(String json) {
    _checkNotDisposed();
    final ptr = json.toNativeUtf8().cast<Char>();
    try {
      calculator_history_set_from_vector(_instance, ptr);
    } finally {
      calloc.free(ptr);
    }
  }

  // ── Callbacks ───────────────────────────────────────────────────────

  void setPrimaryDisplayCallback(
    void Function(String display, bool isError)? callback,
  ) {
    _checkNotDisposed();
    _primaryCb?.close();
    _primaryCb = null;
    if (callback == null) {
      calculator_set_primary_display_callback(_instance, nullptr);
      return;
    }
    _primaryCb =
        NativeCallable<CalcDisplaySetPrimaryDisplayCallbackFunction>.isolateLocal(
          (Pointer<Char> text, int isError, Pointer<Void> _) {
            callback(text.cast<Utf8>().toDartString(), isError != 0);
          },
        );
    calculator_set_primary_display_callback(
      _instance,
      _primaryCb!.nativeFunction,
    );
  }

  void setIsInErrorCallback(void Function(bool isInError)? callback) {
    _checkNotDisposed();
    _isInErrorCb?.close();
    _isInErrorCb = null;
    if (callback == null) {
      calculator_set_is_in_error_callback(_instance, nullptr);
      return;
    }
    _isInErrorCb =
        NativeCallable<CalcDisplaySetIsInErrorCallbackFunction>.isolateLocal(
          (int isInError, Pointer<Void> _) {
            callback(isInError != 0);
          },
        );
    calculator_set_is_in_error_callback(
      _instance,
      _isInErrorCb!.nativeFunction,
    );
  }

  void setExpressionCallback(void Function(String expression)? callback) {
    _checkNotDisposed();
    _expressionCb?.close();
    _expressionCb = null;
    if (callback == null) {
      calculator_set_expression_callback(_instance, nullptr);
      return;
    }
    _expressionCb =
        NativeCallable<CalcDisplaySetExpressionCallbackFunction>.isolateLocal(
          (Pointer<Char> expr, Pointer<Void> _) {
            callback(expr.cast<Utf8>().toDartString());
          },
        );
    calculator_set_expression_callback(
      _instance,
      _expressionCb!.nativeFunction,
    );
  }

  void setExpressionTokensCallback(
    void Function(List<ExpressionToken> tokens)? callback,
  ) {
    _checkNotDisposed();
    _expressionTokensCb?.close();
    _expressionTokensCb = null;
    if (callback == null) {
      calculator_set_expression_tokens_callback(_instance, nullptr);
      return;
    }
    _expressionTokensCb =
        NativeCallable<
          CalcDisplaySetExpressionTokensCallbackFunction
        >.isolateLocal((Pointer<Char> jsonStr, Pointer<Void> _) {
          final decoded = jsonDecode(jsonStr.cast<Utf8>().toDartString());
          if (decoded is List) {
            callback(
              decoded
                  .whereType<Map<String, dynamic>>()
                  .map(ExpressionToken.fromJson)
                  .toList(),
            );
          }
        });
    calculator_set_expression_tokens_callback(
      _instance,
      _expressionTokensCb!.nativeFunction,
    );
  }

  void setParenthesisCallback(void Function(int count)? callback) {
    _checkNotDisposed();
    _parenthesisCb?.close();
    _parenthesisCb = null;
    if (callback == null) {
      calculator_set_parenthesis_callback(_instance, nullptr);
      return;
    }
    _parenthesisCb =
        NativeCallable<CalcDisplaySetParenthesisCallbackFunction>.isolateLocal(
          (int count, Pointer<Void> _) {
            callback(count);
          },
        );
    calculator_set_parenthesis_callback(
      _instance,
      _parenthesisCb!.nativeFunction,
    );
  }

  void setNoRightParenCallback(void Function()? callback) {
    _checkNotDisposed();
    _noRightParenCb?.close();
    _noRightParenCb = null;
    if (callback == null) {
      calculator_set_no_right_paren_callback(_instance, nullptr);
      return;
    }
    _noRightParenCb =
        NativeCallable<
          CalcDisplayOnNoRightParenAddedCallbackFunction
        >.isolateLocal((Pointer<Void> _) {
          callback();
        });
    calculator_set_no_right_paren_callback(
      _instance,
      _noRightParenCb!.nativeFunction,
    );
  }

  void setMaxDigitsCallback(void Function()? callback) {
    _checkNotDisposed();
    _maxDigitsCb?.close();
    _maxDigitsCb = null;
    if (callback == null) {
      calculator_set_max_digits_callback(_instance, nullptr);
      return;
    }
    _maxDigitsCb =
        NativeCallable<
          CalcDisplayMaxDigitsReachedCallbackFunction
        >.isolateLocal((Pointer<Void> _) {
          callback();
        });
    calculator_set_max_digits_callback(_instance, _maxDigitsCb!.nativeFunction);
  }

  void setBinaryOperatorCallback(void Function()? callback) {
    _checkNotDisposed();
    _binaryOpCb?.close();
    _binaryOpCb = null;
    if (callback == null) {
      calculator_set_binary_operator_callback(_instance, nullptr);
      return;
    }
    _binaryOpCb =
        NativeCallable<
          CalcDisplayBinaryOperatorReceivedCallbackFunction
        >.isolateLocal((Pointer<Void> _) {
          callback();
        });
    calculator_set_binary_operator_callback(
      _instance,
      _binaryOpCb!.nativeFunction,
    );
  }

  void setHistoryItemAddedCallback(void Function(int addedIndex)? callback) {
    _checkNotDisposed();
    _historyAddedCb?.close();
    _historyAddedCb = null;
    if (callback == null) {
      calculator_set_history_item_added_callback(_instance, nullptr);
      return;
    }
    _historyAddedCb =
        NativeCallable<
          CalcDisplayOnHistoryItemAddedCallbackFunction
        >.isolateLocal((int addedIndex, Pointer<Void> _) {
          callback(addedIndex);
        });
    calculator_set_history_item_added_callback(
      _instance,
      _historyAddedCb!.nativeFunction,
    );
  }

  void setMemorizedNumbersCallback(void Function(List<String> numbers)? callback) {
    _checkNotDisposed();
    _memorizedNumsCb?.close();
    _memorizedNumsCb = null;
    if (callback == null) {
      calculator_set_memorized_numbers_callback(_instance, nullptr);
      return;
    }
    _memorizedNumsCb =
        NativeCallable<
          CalcDisplaySetMemorizedNumbersCallbackFunction
        >.isolateLocal((Pointer<Char> jsonStr, Pointer<Void> _) {
          final decoded = jsonDecode(jsonStr.cast<Utf8>().toDartString());
          if (decoded is List) {
            callback(decoded.map((e) => e.toString()).toList());
          }
        });
    calculator_set_memorized_numbers_callback(
      _instance,
      _memorizedNumsCb!.nativeFunction,
    );
  }

  void setMemoryItemChangedCallback(void Function(int index)? callback) {
    _checkNotDisposed();
    _memoryChangedCb?.close();
    _memoryChangedCb = null;
    if (callback == null) {
      calculator_set_memory_item_changed_callback(_instance, nullptr);
      return;
    }
    _memoryChangedCb =
        NativeCallable<
          CalcDisplayMemoryItemChangedCallbackFunction
        >.isolateLocal((int index, Pointer<Void> _) {
          callback(index);
        });
    calculator_set_memory_item_changed_callback(
      _instance,
      _memoryChangedCb!.nativeFunction,
    );
  }

  void setInputChangedCallback(void Function()? callback) {
    _checkNotDisposed();
    _inputChangedCb?.close();
    _inputChangedCb = null;
    if (callback == null) {
      calculator_set_input_changed_callback(_instance, nullptr);
      return;
    }
    _inputChangedCb =
        NativeCallable<CalcDisplayInputChangedCallbackFunction>.isolateLocal(
          (Pointer<Void> _) {
            callback();
          },
        );
    calculator_set_input_changed_callback(
      _instance,
      _inputChangedCb!.nativeFunction,
    );
  }

  void _clearAllCallbacks() {
    calculator_set_primary_display_callback(_instance, nullptr);
    calculator_set_is_in_error_callback(_instance, nullptr);
    calculator_set_expression_callback(_instance, nullptr);
    calculator_set_expression_tokens_callback(_instance, nullptr);
    calculator_set_parenthesis_callback(_instance, nullptr);
    calculator_set_no_right_paren_callback(_instance, nullptr);
    calculator_set_max_digits_callback(_instance, nullptr);
    calculator_set_binary_operator_callback(_instance, nullptr);
    calculator_set_history_item_added_callback(_instance, nullptr);
    calculator_set_memorized_numbers_callback(_instance, nullptr);
    calculator_set_memory_item_changed_callback(_instance, nullptr);
    calculator_set_input_changed_callback(_instance, nullptr);

    _primaryCb?.close();
    _isInErrorCb?.close();
    _expressionCb?.close();
    _expressionTokensCb?.close();
    _parenthesisCb?.close();
    _noRightParenCb?.close();
    _maxDigitsCb?.close();
    _binaryOpCb?.close();
    _historyAddedCb?.close();
    _memorizedNumsCb?.close();
    _memoryChangedCb?.close();
    _inputChangedCb?.close();

    _primaryCb = null;
    _isInErrorCb = null;
    _expressionCb = null;
    _expressionTokensCb = null;
    _parenthesisCb = null;
    _noRightParenCb = null;
    _maxDigitsCb = null;
    _binaryOpCb = null;
    _historyAddedCb = null;
    _memorizedNumsCb = null;
    _memoryChangedCb = null;
    _inputChangedCb = null;
  }

  // ── Private Helpers ─────────────────────────────────────────────────

  String _readString(int initialSize, int Function(Pointer<Char>, int) ffiFunc) {
    final needed = ffiFunc(nullptr, 0);
    final size =
        (needed >= 0 && needed + 1 > initialSize) ? needed + 1 : initialSize;
    final buffer = calloc<Char>(size);
    try {
      final len = ffiFunc(buffer, size);
      if (len < 0) return '';
      return buffer.cast<Utf8>().toDartString();
    } finally {
      calloc.free(buffer);
    }
  }
}
