enum ClipType {
  text,
  url,
  email,
  phone,
  address,
  dateTime,
  flightNumber,
  payment, // IBAN, Credit Card
  color,
  code,
  otp,
  crypto,
  image,
  unknown;

  String get name {
    switch (this) {
      case ClipType.text:
        return 'Text';
      case ClipType.url:
        return 'URL';
      case ClipType.email:
        return 'Email';
      case ClipType.phone:
        return 'Phone';
      case ClipType.address:
        return 'Address';
      case ClipType.dateTime:
        return 'Date/Time';
      case ClipType.flightNumber:
        return 'Flight';
      case ClipType.payment:
        return 'Payment';
      case ClipType.color:
        return 'Color';
      case ClipType.code:
        return 'Code';
      case ClipType.otp:
        return 'OTP';
      case ClipType.crypto:
        return 'Crypto';
      case ClipType.image:
        return 'Image';
      case ClipType.unknown:
        return 'Unknown';
    }
  }

  // Helper to convert from string stored in DB
  static ClipType fromString(String? value) {
    if (value == null) return ClipType.text;
    try {
      return ClipType.values.firstWhere(
        (e) => e.toString().split('.').last == value,
        orElse: () => ClipType.text,
      );
    } catch (_) {
      return ClipType.text;
    }
  }
}
