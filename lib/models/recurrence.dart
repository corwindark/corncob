/// Represents the frequency of a recurring task
enum RecurrenceType {
  none,
  daily,
  weekly,
  monthly,
  yearly,
}

/// Extension to provide display names and utility methods
extension RecurrenceTypeExtension on RecurrenceType {
  String get displayName {
    switch (this) {
      case RecurrenceType.none:
        return 'Does not repeat';
      case RecurrenceType.daily:
        return 'Daily';
      case RecurrenceType.weekly:
        return 'Weekly';
      case RecurrenceType.monthly:
        return 'Monthly';
      case RecurrenceType.yearly:
        return 'Yearly';
    }
  }

  /// Returns the next occurrence date based on the recurrence type
  DateTime? getNextOccurrence(DateTime from) {
    switch (this) {
      case RecurrenceType.none:
        return null;
      case RecurrenceType.daily:
        return from.add(const Duration(days: 1));
      case RecurrenceType.weekly:
        return from.add(const Duration(days: 7));
      case RecurrenceType.monthly:
        return DateTime(from.year, from.month + 1, from.day);
      case RecurrenceType.yearly:
        return DateTime(from.year + 1, from.month, from.day);
    }
  }
}

