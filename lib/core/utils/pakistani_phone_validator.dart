class PakistaniPhoneValidator {
  PakistaniPhoneValidator._();

  static const String errorMessage =
      'Please enter a valid Pakistani mobile number (e.g., +92 300 1234567 or 03001234567).';

  static const Set<String> _sequentialNine = {
    '123456789',
    '012345678',
    '987654321',
    '876543210',
  };

  static String normalize(String value) {
    return value.trim().replaceAll(RegExp(r'[\s()-]'), '');
  }

  static String? validateOptional(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;

    final stripped = normalize(trimmed);
    if (!RegExp(r'^(03\d{9}|\+923\d{9})$').hasMatch(stripped)) {
      return errorMessage;
    }

    final after03 =
        stripped.startsWith('+92') ? stripped.substring(4) : stripped.substring(2);
    final subscriberDigits = after03.substring(2);

    if (RegExp(r'^(\d)\1{6}$').hasMatch(subscriberDigits)) {
      return errorMessage;
    }

    if (RegExp(r'^(\d)\1{8}$').hasMatch(after03) ||
        _sequentialNine.contains(after03)) {
      return errorMessage;
    }

    return null;
  }
}
