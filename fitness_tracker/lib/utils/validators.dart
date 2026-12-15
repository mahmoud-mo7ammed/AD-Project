/// Form validators. Each returns an error message, or null when the value is valid.
class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  static String? requiredField(String? value, [String field = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? name(String? value) {
    final error = requiredField(value, 'Name');
    if (error != null) return error;
    if (value!.trim().length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  static String? email(String? value) {
    final error = requiredField(value, 'Email');
    if (error != null) return error;
    if (!_emailRegex.hasMatch(value!.trim())) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  /// A required whole number between [min] and [max].
  static String? positiveInt(
    String? value, {
    String field = 'Value',
    int min = 1,
    int max = 1000,
  }) {
    final error = requiredField(value, field);
    if (error != null) return error;
    final n = int.tryParse(value!.trim());
    if (n == null) return '$field must be a whole number';
    if (n < min || n > max) return '$field must be between $min and $max';
    return null;
  }

  /// An optional number; empty is allowed, otherwise it must be in range.
  static String? optionalNumber(
    String? value, {
    String field = 'Value',
    double min = 0,
    double max = 1000,
  }) {
    if (value == null || value.trim().isEmpty) return null;
    final n = double.tryParse(value.trim());
    if (n == null) return '$field must be a number';
    if (n < min || n > max) return '$field must be between $min and $max';
    return null;
  }
}
