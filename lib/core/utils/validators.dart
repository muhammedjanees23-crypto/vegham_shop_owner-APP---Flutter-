abstract final class Validators {
  static String? requiredText(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Enter email address';
    }

    if (value.contains(RegExp(r'\s'))) {
      return 'Email cannot contain spaces';
    }

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      return 'Enter a valid email address';
    }

    return null;
  }

  static String? mobile(String? value) {
    if (value == null || value.isEmpty) {
      return 'Enter mobile number';
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
      return 'Enter a valid 10-digit mobile number';
    }

    return null;
  }

  static String? password(String? value) =>
      (value ?? '').length >= 8 ? null : 'Use at least 8 characters';
  static String? price(
    String? value, {
    bool optional = false,
    double? maximum,
  }) {
    final raw = value?.trim() ?? '';
    if (optional && raw.isEmpty) return null;
    final n = double.tryParse(raw);
    if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(raw) ||
        n == null ||
        !n.isFinite ||
        n <= 0) {
      return 'Enter a valid price greater than 0';
    }
    if (maximum != null && n > maximum)
      return 'Offer cannot exceed selling price';
    return null;
  }

  static String? quantity(String? value) {
    final raw = value?.trim() ?? '';
    final n = double.tryParse(raw);
    if (!RegExp(r'^\d{1,9}(\.\d{1,3})?$').hasMatch(raw) ||
        n == null ||
        !n.isFinite ||
        n < 0) {
      return 'Enter a non-negative quantity (up to 3 decimals)';
    }
    return null;
  }
}

String formatNumber(num n) {
  final s = n.toStringAsFixed(3);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

String rupees(num n) => '₹${n.toStringAsFixed(2)}';
