import 'package:flutter/services.dart';

/// Shared input formatters and validation rules for registration and profile
/// editing across Customer and Driver apps.
abstract final class IdentityValidation {
  static const int phoneLength = 10;
  static const int idCardLength = 12;
  static const int driverLicenseMinLength = 9;
  static const int driverLicenseMaxLength = 12;
  static const int licensePlateMaxLength = 15;
  static const int fullNameMaxLength = 100;

  static final List<TextInputFormatter> phoneFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(phoneLength),
  ];

  static final List<TextInputFormatter> idCardFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(idCardLength),
  ];

  static final List<TextInputFormatter> driverLicenseFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(driverLicenseMaxLength),
  ];

  static final List<TextInputFormatter> licensePlateFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-\.\s]')),
    LengthLimitingTextInputFormatter(licensePlateMaxLength),
    const _UpperCaseTextFormatter(),
  ];

  static final List<TextInputFormatter> fullNameFormatters = [
    LengthLimitingTextInputFormatter(fullNameMaxLength),
  ];

  static final _phoneRegex = RegExp(r'^0\d{9}$');
  static final _idCardRegex = RegExp(r'^\d{12}$');
  static final _driverLicenseRegex = RegExp(r'^\d{9,12}$');
  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool isValidPhone(String value) => _phoneRegex.hasMatch(value.trim());

  static bool isValidIdCard(String value) =>
      _idCardRegex.hasMatch(value.trim());

  static bool isValidDriverLicense(String value) =>
      _driverLicenseRegex.hasMatch(value.trim());

  static bool isValidEmail(String value) {
    final trimmed = value.trim();
    return trimmed.length <= 254 && _emailRegex.hasMatch(trimmed);
  }

  static bool isValidLicensePlate(String value) {
    final compact = value.trim().replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return compact.length >= 6 && compact.length <= licensePlateMaxLength;
  }

  static String? validateFullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.length < 2 || name.length > fullNameMaxLength) {
      return 'Họ và tên cần từ 2 đến 100 ký tự.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Vui lòng nhập email.';
    if (!isValidEmail(email)) return 'Email không hợp lệ.';
    return null;
  }

  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return 'Vui lòng nhập số điện thoại.';
    if (!RegExp(r'^\d+$').hasMatch(phone)) {
      return 'Số điện thoại chỉ được chứa chữ số.';
    }
    if (!phone.startsWith('0') || phone.length != phoneLength) {
      return 'Số điện thoại phải gồm đúng 10 chữ số, bắt đầu bằng 0.';
    }
    return null;
  }

  static String? validateIdCard(String? value) {
    final idCard = value?.trim() ?? '';
    if (idCard.isEmpty) return 'Vui lòng nhập số CCCD.';
    if (!isValidIdCard(idCard)) {
      return 'Số CCCD phải gồm đúng 12 chữ số.';
    }
    return null;
  }

  static String? validateDriverLicense(String? value) {
    final license = value?.trim() ?? '';
    if (license.isEmpty) return 'Vui lòng nhập số giấy phép lái xe.';
    if (!isValidDriverLicense(license)) {
      return 'Số giấy phép lái xe chỉ gồm chữ số (9–12 chữ số).';
    }
    return null;
  }

  static String? validateLicensePlate(String? value) {
    final plate = value?.trim() ?? '';
    if (plate.isEmpty) return 'Vui lòng nhập biển số xe.';
    if (!isValidLicensePlate(plate)) {
      return 'Biển số xe không hợp lệ (ví dụ: 59A1-12345).';
    }
    return null;
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  const _UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    if (upper == newValue.text) return newValue;
    return newValue.copyWith(text: upper);
  }
}

class IdentityConflicts {
  const IdentityConflicts({
    this.emailTaken = false,
    this.phoneTaken = false,
    this.idCardTaken = false,
    this.driverLicenseTaken = false,
    this.licensePlateTaken = false,
  });

  final bool emailTaken;
  final bool phoneTaken;
  final bool idCardTaken;
  final bool driverLicenseTaken;
  final bool licensePlateTaken;

  bool get hasAny =>
      emailTaken ||
      phoneTaken ||
      idCardTaken ||
      driverLicenseTaken ||
      licensePlateTaken;

  String? get firstMessage {
    if (emailTaken) return 'Email này đã được đăng ký cho tài khoản khác.';
    if (phoneTaken) {
      return 'Số điện thoại này đã được sử dụng cho tài khoản khác.';
    }
    if (idCardTaken) return 'Số CCCD này đã tồn tại trên hệ thống.';
    if (driverLicenseTaken) {
      return 'Số giấy phép lái xe này đã tồn tại trên hệ thống.';
    }
    if (licensePlateTaken) return 'Biển số xe này đã được đăng ký trước đó.';
    return null;
  }

  factory IdentityConflicts.fromJson(Map<String, dynamic> json) =>
      IdentityConflicts(
        emailTaken: json['email_taken'] == true,
        phoneTaken: json['phone_taken'] == true,
        idCardTaken: json['id_card_taken'] == true,
        driverLicenseTaken: json['driver_license_taken'] == true,
        licensePlateTaken: json['license_plate_taken'] == true,
      );
}
