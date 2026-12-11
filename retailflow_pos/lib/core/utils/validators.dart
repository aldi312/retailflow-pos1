class Validators {
  Validators._();

  static String? requiredField(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required.';
    }
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? nonNegativeDecimal(String? value, {String label = 'Amount'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative $label.';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {String label = 'Quantity'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative integer.';
    }
    return null;
  }

  static String? positiveInt(String? value, {String label = 'Quantity'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return '$label must be greater than zero.';
    }
    return null;
  }
}
