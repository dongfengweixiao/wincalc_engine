/// Bitmask flags selecting which calendar units to include in a
/// [DateDifference] calculation (matching Windows Calculator's `DateUnit`).
abstract final class DateUnit {
  static const int year = 0x01;
  static const int month = 0x02;
  static const int week = 0x04;
  static const int day = 0x08;

  /// Standard Windows Calculator breakdown: years, months, weeks, and days.
  static const int all = year | month | week | day;
}

/// Difference between two calendar dates, or a duration to add/subtract.
class DateDifference {
  final int years;
  final int months;
  final int weeks;
  final int days;

  const DateDifference({
    this.years = 0,
    this.months = 0,
    this.weeks = 0,
    this.days = 0,
  });

  bool get isZero => years == 0 && months == 0 && weeks == 0 && days == 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateDifference &&
          other.years == years &&
          other.months == months &&
          other.weeks == weeks &&
          other.days == days;

  @override
  int get hashCode => Object.hash(years, months, weeks, days);

  @override
  String toString() =>
      'DateDifference(years: $years, months: $months, weeks: $weeks, days: $days)';
}

/// Pure-Dart Gregorian date calculator modeled after Windows Calculator's
/// `DateCalculationEngine`.
///
/// All calculations normalize input [DateTime] values to midnight UTC so
/// daylight-saving-time transitions never introduce off-by-one day errors.
abstract final class DateCalculator {
  static DateTime _toUtcDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static int _daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  static int _daysInYear(int year) =>
      DateTime.utc(year + 1, 1, 1)
          .difference(DateTime.utc(year, 1, 1))
          .inDays;

  static DateTime _addMonthsClamped(DateTime date, int monthsDelta) {
    final totalMonths = date.year * 12 + (date.month - 1) + monthsDelta;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDay = _daysInMonth(targetYear, targetMonth);
    final targetDay = date.day <= maxDay ? date.day : maxDay;
    return DateTime.utc(targetYear, targetMonth, targetDay);
  }

  static DateTime _addYearsClamped(DateTime date, int yearsDelta) {
    final targetYear = date.year + yearsDelta;
    final maxDay = _daysInMonth(targetYear, date.month);
    final targetDay = date.day <= maxDay ? date.day : maxDay;
    return DateTime.utc(targetYear, date.month, targetDay);
  }

  static DateTime _adjustDate(DateTime date, int unit, int delta) {
    return switch (unit) {
      DateUnit.year => _addYearsClamped(date, delta),
      DateUnit.month => _addMonthsClamped(date, delta),
      DateUnit.week => date.add(Duration(days: delta * 7)),
      DateUnit.day => date.add(Duration(days: delta)),
      _ => date,
    };
  }

  /// Adds [duration] (years, months, weeks, days) to [startDate].
  ///
  /// Matches Windows Calculator's ordering: larger units (years -> months ->
  /// weeks -> days) are applied first, clamping day-of-month when needed
  /// (e.g., Jan 31 + 1 month = Feb 28/29).
  static DateTime addDuration(DateTime startDate, DateDifference duration) {
    var result = _toUtcDate(startDate);
    if (duration.years != 0) {
      result = _addYearsClamped(result, duration.years);
    }
    if (duration.months != 0) {
      result = _addMonthsClamped(result, duration.months);
    }
    final extraDays = duration.weeks * 7 + duration.days;
    if (extraDays != 0) {
      result = result.add(Duration(days: extraDays));
    }
    return result;
  }

  /// Subtracts [duration] (days, weeks, months, years) from [startDate].
  ///
  /// Matches Windows Calculator's ordering: smaller units (days -> weeks ->
  /// months -> years) are subtracted first.
  static DateTime subtractDuration(
    DateTime startDate,
    DateDifference duration,
  ) {
    var result = _toUtcDate(startDate);
    final extraDays = duration.weeks * 7 + duration.days;
    if (extraDays != 0) {
      result = result.subtract(Duration(days: extraDays));
    }
    if (duration.months != 0) {
      result = _addMonthsClamped(result, -duration.months);
    }
    if (duration.years != 0) {
      result = _addYearsClamped(result, -duration.years);
    }
    return result;
  }

  /// Calculates the non-negative difference between [date1] and [date2] using
  /// the requested [outputFormat] bitmask (defaults to [DateUnit.all]).
  ///
  /// The order of [date1] and [date2] does not matter; the smaller date is
  /// always treated as the start date.
  static DateDifference calculateDifference(
    DateTime date1,
    DateTime date2, {
    int outputFormat = DateUnit.all,
  }) {
    final d1 = _toUtcDate(date1);
    final d2 = _toUtcDate(date2);
    final startDate = d1.isBefore(d2) ? d1 : d2;
    final endDate = d1.isBefore(d2) ? d2 : d1;

    var pivotDate = startDate;
    var daysDiff = endDate.difference(startDate).inDays;
    final diff = List<int>.filled(4, 0);

    if ((outputFormat & 0x07) != 0) {
      final daysIn = <int>[
        _daysInYear(endDate.year),
        _daysInMonth(startDate.year, startDate.month),
        7,
        1,
      ];

      for (var unitIndex = 0; unitIndex < 3; unitIndex++) {
        final tempPivot = pivotDate;
        final unit = 1 << unitIndex;

        if ((outputFormat & unit) != 0) {
          var isEndDateHit = false;
          diff[unitIndex] = daysDiff ~/ daysIn[unitIndex];

          if (diff[unitIndex] != 0) {
            pivotDate = _adjustDate(tempPivot, unit, diff[unitIndex]);
          }

          int tempDaysDiff;
          do {
            tempDaysDiff = endDate.difference(pivotDate).inDays;
            if (tempDaysDiff < 0) {
              diff[unitIndex] -= 1;
              pivotDate = _adjustDate(tempPivot, unit, diff[unitIndex]);
              isEndDateHit = true;
            } else if (tempDaysDiff > 0) {
              if (isEndDateHit) break;
              pivotDate = _adjustDate(tempPivot, unit, diff[unitIndex] + 1);
              diff[unitIndex] += 1;
            }
          } while (tempDaysDiff != 0);

          daysDiff = endDate.difference(pivotDate).inDays;
        }
      }
    }

    diff[3] = (outputFormat & DateUnit.day) != 0 ? daysDiff : 0;

    return DateDifference(
      years: diff[0],
      months: diff[1],
      weeks: diff[2],
      days: diff[3],
    );
  }

  /// Returns the total absolute number of calendar days between [date1] and
  /// [date2].
  static int differenceInDays(DateTime date1, DateTime date2) {
    final d1 = _toUtcDate(date1);
    final d2 = _toUtcDate(date2);
    return d2.difference(d1).inDays.abs();
  }
}
