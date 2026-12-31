/// Input validation helpers for calculator form fields.
abstract final class AppValidators {
  static String? requiredText(
    String? rawValue, {
    required String fieldName,
    int maxLength = 60,
  }) {
    final trimmed = rawValue?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter $fieldName';
    }
    if (trimmed.length > maxLength) {
      return '$fieldName must be $maxLength characters or fewer';
    }
    return null;
  }

  static String? positiveNumber(
    String? rawValue, {
    required String fieldName,
    double? maxValue,
  }) {
    final trimmed = rawValue?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter $fieldName';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0 || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid positive number';
    }
    if (maxValue != null && parsed > maxValue) {
      return '$fieldName exceeds supported range';
    }
    return null;
  }

  static String? optionalPositiveNumber(
    String? rawValue, {
    required String fieldName,
    double? maxValue,
  }) {
    final trimmed = rawValue?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    return positiveNumber(
      trimmed,
      fieldName: fieldName,
      maxValue: maxValue,
    );
  }

  static String? optionalPositiveInt(
    String? rawValue, {
    required String fieldName,
    int maxValue = 100,
  }) {
    final trimmed = rawValue?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid whole number';
    }
    if (parsed > maxValue) {
      return '$fieldName must be $maxValue or fewer';
    }
    return null;
  }
}
