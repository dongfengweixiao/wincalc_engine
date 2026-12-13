import 'package:flutter/widgets.dart';

/// Typed error kinds reported by the Windows Calculator engine (`CalcManager`).
enum CalculatorError {
  divideByZero,
  invalidInput,
  resultUndefined,
  positiveInfinity,
  negativeInfinity,
  aborted,
  outOfMemory,
  tooMany,
  overflow,
  noResult,
  insufficientData;

  /// Parses an English error string emitted by the native wrapper's
  /// `ResourceProviderImpl` into a [CalculatorError], or `null` if [display]
  /// is not a recognized engine error message.
  static CalculatorError? fromEngineDisplay(String display) {
    return switch (display.trim()) {
      'Cannot divide by zero' => CalculatorError.divideByZero,
      'Invalid input' => CalculatorError.invalidInput,
      'Result is undefined' => CalculatorError.resultUndefined,
      'Positive infinity' => CalculatorError.positiveInfinity,
      'Negative infinity' => CalculatorError.negativeInfinity,
      'Aborted' => CalculatorError.aborted,
      'Out of memory' || 'Not enough memory' => CalculatorError.outOfMemory,
      'Too many' => CalculatorError.tooMany,
      'Overflow' => CalculatorError.overflow,
      'No result' || 'Result not defined' => CalculatorError.noResult,
      'Insufficient data' => CalculatorError.insufficientData,
      _ => null,
    };
  }
}

/// Resolves [CalculatorError] values to localized display strings modeled after
/// Windows Calculator's `CEngineStrings.resw`.
abstract final class CalculatorErrorLocalizer {
  static const Map<String, Map<CalculatorError, String>> _translations = {
    'en': {
      CalculatorError.divideByZero: 'Cannot divide by zero',
      CalculatorError.invalidInput: 'Invalid input',
      CalculatorError.resultUndefined: 'Result is undefined',
      CalculatorError.positiveInfinity: 'Positive infinity',
      CalculatorError.negativeInfinity: 'Negative infinity',
      CalculatorError.aborted: 'Aborted',
      CalculatorError.outOfMemory: 'Not enough memory',
      CalculatorError.tooMany: 'Too many',
      CalculatorError.overflow: 'Overflow',
      CalculatorError.noResult: 'Result is undefined',
      CalculatorError.insufficientData: 'Insufficient data',
    },
    'zh': {
      CalculatorError.divideByZero: '除数不能为零',
      CalculatorError.invalidInput: '无效输入',
      CalculatorError.resultUndefined: '结果未定义',
      CalculatorError.positiveInfinity: '正无穷大',
      CalculatorError.negativeInfinity: '负无穷大',
      CalculatorError.aborted: '已中止',
      CalculatorError.outOfMemory: '存储器空间不足',
      CalculatorError.tooMany: '输入过多',
      CalculatorError.overflow: '溢出',
      CalculatorError.noResult: '结果未定义',
      CalculatorError.insufficientData: '数据不足',
    },
    'zh_Hant': {
      CalculatorError.divideByZero: '無法除以零',
      CalculatorError.invalidInput: '無效的輸入',
      CalculatorError.resultUndefined: '結果未定義',
      CalculatorError.positiveInfinity: '正無限大',
      CalculatorError.negativeInfinity: '負無限大',
      CalculatorError.aborted: '已中止',
      CalculatorError.outOfMemory: '記憶體不足',
      CalculatorError.tooMany: '輸入過多',
      CalculatorError.overflow: '溢位',
      CalculatorError.noResult: '結果未定義',
      CalculatorError.insufficientData: '資料不足',
    },
    'ja': {
      CalculatorError.divideByZero: '0 で割ることはできません',
      CalculatorError.invalidInput: '無効な入力です',
      CalculatorError.resultUndefined: '結果が定義されていません',
      CalculatorError.positiveInfinity: '正の無限大',
      CalculatorError.negativeInfinity: '負の無限大',
      CalculatorError.aborted: '中止されました',
      CalculatorError.outOfMemory: 'メモリ不足',
      CalculatorError.tooMany: '数が多すぎます',
      CalculatorError.overflow: 'オーバーフロー',
      CalculatorError.noResult: '結果が定義されていません',
      CalculatorError.insufficientData: 'データが不十分です',
    },
    'ko': {
      CalculatorError.divideByZero: '0으로 나눌 수 없습니다',
      CalculatorError.invalidInput: '입력이 잘못되었습니다',
      CalculatorError.resultUndefined: '결과가 정의되지 않았습니다',
      CalculatorError.positiveInfinity: '양의 무한대',
      CalculatorError.negativeInfinity: '음의 무한대',
      CalculatorError.aborted: '중단됨',
      CalculatorError.outOfMemory: '메모리가 부족합니다',
      CalculatorError.tooMany: '너무 많음',
      CalculatorError.overflow: '오버플로',
      CalculatorError.noResult: '결과가 정의되지 않았습니다',
      CalculatorError.insufficientData: '데이터 부족',
    },
    'de': {
      CalculatorError.divideByZero: 'Teilen durch Null nicht möglich',
      CalculatorError.invalidInput: 'Ungültige Eingabe',
      CalculatorError.resultUndefined: 'Ergebnis nicht definiert',
      CalculatorError.positiveInfinity: 'Positiv unendlich',
      CalculatorError.negativeInfinity: 'Negativ unendlich',
      CalculatorError.aborted: 'Abgebrochen',
      CalculatorError.outOfMemory: 'Nicht genügend Arbeitsspeicher',
      CalculatorError.tooMany: 'Zu viele',
      CalculatorError.overflow: 'Überlauf',
      CalculatorError.noResult: 'Ergebnis nicht definiert',
      CalculatorError.insufficientData: 'Unzureichende Daten',
    },
    'fr': {
      CalculatorError.divideByZero: 'Nous ne pouvons pas diviser par zéro',
      CalculatorError.invalidInput: 'Entrée non valide',
      CalculatorError.resultUndefined: 'Résultat indéfini',
      CalculatorError.positiveInfinity: 'Infini positif',
      CalculatorError.negativeInfinity: 'Infini négatif',
      CalculatorError.aborted: 'Abandonné',
      CalculatorError.outOfMemory: 'Mémoire insuffisante',
      CalculatorError.tooMany: 'Trop nombreux',
      CalculatorError.overflow: 'Dépassement de capacité',
      CalculatorError.noResult: 'Résultat indéfini',
      CalculatorError.insufficientData: 'Données insuffisantes',
    },
    'es': {
      CalculatorError.divideByZero: 'No se puede dividir entre cero',
      CalculatorError.invalidInput: 'Entrada no válida',
      CalculatorError.resultUndefined: 'Resultado indefinido',
      CalculatorError.positiveInfinity: 'Infinito positivo',
      CalculatorError.negativeInfinity: 'Infinito negativo',
      CalculatorError.aborted: 'Anulado',
      CalculatorError.outOfMemory: 'Memoria insuficiente',
      CalculatorError.tooMany: 'Demasiados',
      CalculatorError.overflow: 'Desbordamiento',
      CalculatorError.noResult: 'Resultado indefinido',
      CalculatorError.insufficientData: 'Datos insuficientes',
    },
    'ru': {
      CalculatorError.divideByZero: 'Деление на ноль невозможно',
      CalculatorError.invalidInput: 'Недопустимый ввод',
      CalculatorError.resultUndefined: 'Результат не определен',
      CalculatorError.positiveInfinity: 'Плюс бесконечность',
      CalculatorError.negativeInfinity: 'Минус бесконечность',
      CalculatorError.aborted: 'Прервано',
      CalculatorError.outOfMemory: 'Недостаточно памяти',
      CalculatorError.tooMany: 'Слишком много',
      CalculatorError.overflow: 'Переполнение',
      CalculatorError.noResult: 'Результат не определен',
      CalculatorError.insufficientData: 'Недостаточно данных',
    },
    'pt': {
      CalculatorError.divideByZero: 'Não é possível dividir por zero',
      CalculatorError.invalidInput: 'Entrada inválida',
      CalculatorError.resultUndefined: 'Resultado indefinido',
      CalculatorError.positiveInfinity: 'Infinito positivo',
      CalculatorError.negativeInfinity: 'Infinito negativo',
      CalculatorError.aborted: 'Anulado',
      CalculatorError.outOfMemory: 'Memória insuficiente',
      CalculatorError.tooMany: 'Muitos itens',
      CalculatorError.overflow: 'Estouro',
      CalculatorError.noResult: 'Resultado indefinido',
      CalculatorError.insufficientData: 'Dados insuficientes',
    },
  };

  /// Returns the localized message for [error] in [locale], falling back to
  /// English if [locale] is not available.
  static String localize(CalculatorError error, Locale locale) {
    final table = _resolveTable(locale);
    return table[error] ?? _translations['en']![error]!;
  }

  /// If [display] matches a known engine error string, returns its localized
  /// message for [locale]; otherwise returns [display] unchanged.
  static String localizeDisplay(String display, Locale locale) {
    final err = CalculatorError.fromEngineDisplay(display);
    if (err == null) return display;
    return localize(err, locale);
  }

  static Map<CalculatorError, String> _resolveTable(Locale locale) {
    if (locale.languageCode == 'zh' &&
        (locale.scriptCode == 'Hant' ||
            locale.countryCode == 'TW' ||
            locale.countryCode == 'HK' ||
            locale.countryCode == 'MO')) {
      return _translations['zh_Hant']!;
    }
    return _translations[locale.languageCode] ?? _translations['en']!;
  }
}
