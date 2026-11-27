class DriverDemoWallet {
  static const startingBalance = 500000;

  final _withdrawals = <DriverDemoWithdrawal>[];

  List<DriverDemoWithdrawal> get withdrawals => List.unmodifiable(_withdrawals);

  int get balance =>
      _withdrawals.isEmpty ? startingBalance : _withdrawals.first.balanceAfter;

  bool withdraw(int amount, DateTime now) {
    if (amount <= 0 || amount > balance) return false;
    _withdrawals.insert(
      0,
      DriverDemoWithdrawal(
        amount: amount,
        balanceAfter: balance - amount,
        createdAt: now,
      ),
    );
    return true;
  }
}

class DriverDemoWithdrawal {
  const DriverDemoWithdrawal({
    required this.amount,
    required this.balanceAfter,
    required this.createdAt,
  });

  final int amount;
  final int balanceAfter;
  final DateTime createdAt;
}
