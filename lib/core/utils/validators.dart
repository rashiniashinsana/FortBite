import 'package:flutter/foundation.dart';

abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email address.';
    if (!_email.hasMatch(text)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Enter your password.';
    if (text.length < 6) return 'Password must be at least 6 characters.';
    if (text.length > 128) return 'Password must be 128 characters or fewer.';
    return null;
  }

  static String? personName(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 2) return 'Enter your name (at least 2 characters).';
    if (text.length > 80) return 'Name must be 80 characters or fewer.';
    return null;
  }

  static String? requiredText(String? value, String field, {int min = 1, int max = 100}) {
    final text = value?.trim() ?? '';
    if (text.length < min) {
      return min <= 1 ? 'Enter $field.' : '$field needs at least $min characters.';
    }
    if (text.length > max) return '$field must be $max characters or fewer.';
    return null;
  }

  static String? optionalText(String? value, String field, {int max = 140}) {
    if ((value?.trim().length ?? 0) > max) {
      return '$field must be $max characters or fewer.';
    }
    return null;
  }

  static String? priceLkr(String? value) {
    final parsed = double.tryParse(value?.trim().replaceAll(',', '') ?? '');
    if (parsed == null) return 'Enter a price in LKR.';
    if (parsed <= 0 || parsed > 100000) return 'Price must be between 1 and 100,000 LKR.';
    return null;
  }

  /// Released apps must never send passwords or tokens over plain HTTP.
  static String? serverUrl(String? value, {bool httpsOnly = kReleaseMode}) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) {
      return httpsOnly
          ? 'Enter a full URL such as https://api.example.com'
          : 'Enter a full URL such as http://192.168.1.20:3000';
    }
    if (httpsOnly && !uri.isScheme('https')) return 'The address must start with https://';
    return null;
  }
}

String formatLkr(num amount) {
  final whole = amount.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }
  return 'LKR $buffer';
}
