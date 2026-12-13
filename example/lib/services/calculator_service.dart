import 'package:wincalc_engine/wincalc_engine.dart';

/// Calculator mode
enum CalculatorMode { standard, scientific, programmer }

/// Convert CalculatorMode to CalcMode (for engine calls)
CalcMode _toCalcMode(CalculatorMode mode) {
  switch (mode) {
    case CalculatorMode.standard:
      return CalcMode.CALC_MODE_STANDARD;
    case CalculatorMode.scientific:
      return CalcMode.CALC_MODE_SCIENTIFIC;
    case CalculatorMode.programmer:
      return CalcMode.CALC_MODE_PROGRAMMER;
  }
}

/// Calculator service backed by the high-level [Calculator] wrapper.
class CalculatorService {
  Calculator? _calculator;

  /// Whether the calculator is initialized
  bool get isInitialized => _calculator != null && !_calculator!.isDisposed;

  /// Initialize the calculator
  void initialize() {
    if (isInitialized) return;
    _calculator = Calculator(initialMode: CalcMode.CALC_MODE_STANDARD);
  }

  /// Dispose the calculator
  void dispose() {
    _calculator?.dispose();
    _calculator = null;
  }

  /// Set calculator mode
  void setMode(CalculatorMode mode) {
    _calculator?.setMode(_toCalcMode(mode));
  }

  /// Send a command to the calculator
  void sendCommand(int command) {
    _calculator?.sendCommand(command);
  }

  /// Get the primary display text
  String getPrimaryDisplay() {
    if (!isInitialized) return '0';
    final display = _calculator!.primaryDisplay;
    return display.isEmpty ? '0' : display;
  }

  /// Get the expression display text
  String getExpression() {
    if (!isInitialized) return '';
    return _calculator!.expression;
  }

  /// Check if the calculator has an error
  bool hasError() {
    if (!isInitialized) return false;
    return _calculator!.hasError;
  }

  /// Reset the calculator
  void reset({bool clearMemory = true}) {
    _calculator?.reset(clearMemory: clearMemory);
  }

  /// Check if input is empty
  bool isInputEmpty() {
    if (!isInitialized) return true;
    return _calculator!.isInputEmpty;
  }

  // ============================================================================
  // Memory Functions
  // ============================================================================

  void memoryStore() => _calculator?.memoryStore();
  void memoryRecall() => _calculator?.memoryRecall();
  void memoryAdd() => _calculator?.memoryAdd();
  void memorySubtract() => _calculator?.memorySubtract();
  void memoryClear() => _calculator?.memoryClear();

  int getMemoryCount() => isInitialized ? _calculator!.memoryCount : 0;

  String? getMemoryAt(int index) {
    if (!isInitialized || index < 0 || index >= _calculator!.memoryCount) {
      return null;
    }
    return _calculator!.getMemoryAt(index);
  }

  void memoryRecallAt(int index) => _calculator?.memoryLoadAt(index);
  void memoryClearAt(int index) => _calculator?.memoryClearAt(index);
  void memoryAddAt(int index) => _calculator?.memoryAddAt(index);
  void memorySubtractAt(int index) => _calculator?.memorySubtractAt(index);

  // ============================================================================
  // History Functions
  // ============================================================================

  int getHistoryCount() => isInitialized ? _calculator!.historyCount : 0;

  String? getHistoryExpressionAt(int index) {
    if (!isInitialized || index < 0 || index >= _calculator!.historyCount) {
      return null;
    }
    return _calculator!.getHistoryItemAt(index).expression;
  }

  String? getHistoryResultAt(int index) {
    if (!isInitialized || index < 0 || index >= _calculator!.historyCount) {
      return null;
    }
    return _calculator!.getHistoryItemAt(index).result;
  }

  void loadHistoryAt(int index) => _calculator?.loadHistoryAt(index);
  void clearHistory() => _calculator?.clearHistory();

  // ============================================================================
  // Per-Mode History Functions
  // ============================================================================

  int getHistoryCountForMode(CalculatorMode mode) {
    if (!isInitialized) return 0;
    return _calculator!.getHistoryCountForMode(_toCalcMode(mode));
  }

  String? getHistoryExpressionAtForMode(CalculatorMode mode, int index) {
    if (!isInitialized) return null;
    final items = _calculator!.getHistoryItemsForMode(_toCalcMode(mode));
    if (index < 0 || index >= items.length) return null;
    return items[index].expression;
  }

  String? getHistoryResultAtForMode(CalculatorMode mode, int index) {
    if (!isInitialized) return null;
    final items = _calculator!.getHistoryItemsForMode(_toCalcMode(mode));
    if (index < 0 || index >= items.length) return null;
    return items[index].result;
  }

  void clearHistoryForMode(CalculatorMode mode) {
    _calculator?.clearHistoryForMode(_toCalcMode(mode));
  }

  // ============================================================================
  // Parenthesis
  // ============================================================================

  int getParenthesisCount() =>
      isInitialized ? _calculator!.parenthesisCount : 0;
}
