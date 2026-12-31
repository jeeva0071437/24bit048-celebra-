/// Input validation helpers for calculator form fields.
abstract final class AppValidators {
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
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid positive number';
    }
    if (maxValue != null && parsed > maxValue) {
      return '$fieldName exceeds supported range';
    }
    return null;
  }
}
