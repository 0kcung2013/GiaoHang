part of 'business_repository.dart';

typedef BusinessWalletLimits = ({int minimum, int maximum});
typedef BusinessWalletCheckout = ({
  int amount,
  String reference,
  Uri url,
  DateTime expiresAt,
});

class BusinessWalletException implements Exception {
  const BusinessWalletException(this.message);

  final String message;
}
