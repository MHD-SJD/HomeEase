import 'package:flutter/material.dart';

enum WalletTxnType {
  topUp,
  serviceFee,
  payout,
  jobEarning,
}

class WalletTransaction {
  final String id;
  final String title;
  final String description;
  final double amount;
  final WalletTxnType type;
  final String method; // 'eZ Cash', 'Mobile Reload', 'Visa/Mastercard', 'Bank Transfer'
  final String dateTime;
  final String status; // 'Completed', 'Approved', 'Processing'
  final String? referenceNumber;
  final bool isCredit;

  const WalletTransaction({
    required this.id,
    required this.title,
    required this.description,
    required this.amount,
    required this.type,
    required this.method,
    required this.dateTime,
    required this.status,
    this.referenceNumber,
    required this.isCredit,
  });

  IconData get icon {
    switch (type) {
      case WalletTxnType.topUp:
        if (method.toLowerCase().contains('ez cash')) {
          return Icons.flash_on_rounded;
        } else if (method.toLowerCase().contains('reload')) {
          return Icons.phone_android_rounded;
        } else if (method.toLowerCase().contains('card')) {
          return Icons.credit_card_rounded;
        }
        return Icons.arrow_downward_rounded;
      case WalletTxnType.serviceFee:
        return Icons.percent_rounded;
      case WalletTxnType.payout:
        return Icons.account_balance_rounded;
      case WalletTxnType.jobEarning:
        return Icons.handyman_rounded;
    }
  }

  Color get color {
    switch (type) {
      case WalletTxnType.topUp:
        if (method.toLowerCase().contains('ez cash')) {
          return const Color(0xFFF59E0B); // Amber / eZ cash warm
        } else if (method.toLowerCase().contains('reload')) {
          return const Color(0xFF0284C7); // Blue
        }
        return const Color(0xFF10B981); // Emerald
      case WalletTxnType.serviceFee:
        return const Color(0xFFEF4444); // Red
      case WalletTxnType.payout:
        return const Color(0xFF6366F1); // Indigo
      case WalletTxnType.jobEarning:
        return const Color(0xFF10B981);
    }
  }
}

class WalletService extends ChangeNotifier {
  static final WalletService _instance = WalletService._internal();
  factory WalletService() => _instance;
  static WalletService get instance => _instance;

  WalletService._internal();

  // Provider Money Wallet Balance (in LKR)
  double _walletBalance = 15400.0;

  // Available from completed customer jobs (ready for bank payout)
  double _pendingPayout = 48250.0;

  // Gross Lifetime Revenue
  final double _lifetimeGross = 96400.0;

  final List<WalletTransaction> _transactions = [
    WalletTransaction(
      id: 'TXN-EZ-9014',
      title: 'eZ Cash Wallet Top-Up',
      description: 'Instant deposit from Dialog eZ Cash (077 •••• 891)',
      amount: 5000.0,
      type: WalletTxnType.topUp,
      method: 'eZ Cash',
      dateTime: 'Today • 02:45 PM',
      status: 'Completed',
      referenceNumber: 'EZC-884920',
      isCredit: true,
    ),
    WalletTransaction(
      id: 'TXN-CRD-8821',
      title: 'Visa Debit Card Top-Up',
      description: 'Deposited via Commercial Bank Visa (•••• 4242)',
      amount: 10000.0,
      type: WalletTxnType.topUp,
      method: 'Bank Card',
      dateTime: 'Yesterday • 11:20 AM',
      status: 'Completed',
      referenceNumber: 'COM-VS-991204',
      isCredit: true,
    ),
    WalletTransaction(
      id: 'TXN-RLD-7712',
      title: 'Mobile Reload Top-Up',
      description: 'Instant carrier reload top-up via SLT-Mobitel',
      amount: 1000.0,
      type: WalletTxnType.topUp,
      method: 'Mobile Reload',
      dateTime: '28 Oct • 05:10 PM',
      status: 'Completed',
      referenceNumber: 'MOB-RLD-40192',
      isCredit: true,
    ),
    WalletTransaction(
      id: 'TXN-FEE-6610',
      title: 'Platform Service Fee (Job #ORD-104)',
      description: '10% platform commission deducted upon quote acceptance',
      amount: 850.0,
      type: WalletTxnType.serviceFee,
      method: 'Platform Fee',
      dateTime: '27 Oct • 04:30 PM',
      status: 'Completed',
      referenceNumber: 'FEE-104-COMM',
      isCredit: false,
    ),
    WalletTransaction(
      id: 'TXN-PAY-5501',
      title: 'Bank Payout Transferred',
      description: 'Withdrawn to Commercial Bank A/C •••• 9102',
      amount: 25000.0,
      type: WalletTxnType.payout,
      method: 'Bank Payout',
      dateTime: '24 Oct • 09:15 AM',
      status: 'Completed',
      referenceNumber: 'CEFT-CB-881902',
      isCredit: false,
    ),
  ];

  double get walletBalance => _walletBalance;
  String get formattedWalletBalance => _walletBalance.toStringAsFixed(2);

  double get pendingPayout => _pendingPayout;
  String get formattedPendingPayout => _pendingPayout.toStringAsFixed(2);

  double get lifetimeGross => _lifetimeGross;
  String get formattedLifetimeGross => _lifetimeGross.toStringAsFixed(2);

  List<WalletTransaction> get transactions => List.unmodifiable(_transactions);

  /// Top-up via Dialog eZ Cash
  void topUpViaEzCash({
    required double amount,
    required String mobileNumber,
    required String pin,
  }) {
    _walletBalance += amount;
    final txn = WalletTransaction(
      id: 'TXN-EZ-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: 'eZ Cash Wallet Top-Up',
      description: 'Instant deposit from Dialog eZ Cash ($mobileNumber)',
      amount: amount,
      type: WalletTxnType.topUp,
      method: 'eZ Cash',
      dateTime: 'Just now',
      status: 'Completed',
      referenceNumber: 'EZC-${DateTime.now().millisecondsSinceEpoch.toString().substring(5, 11)}',
      isCredit: true,
    );
    _transactions.insert(0, txn);
    notifyListeners();
  }

  /// Top-up via Mobile Carrier Reload (Dialog, SLTMobitel, Airtel, Hutch)
  void topUpViaReload({
    required double amount,
    required String carrier,
    required String mobileNumber,
  }) {
    _walletBalance += amount;
    final txn = WalletTransaction(
      id: 'TXN-RLD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: 'Mobile Reload Top-Up ($carrier)',
      description: 'Carrier balance recharge for $mobileNumber',
      amount: amount,
      type: WalletTxnType.topUp,
      method: 'Mobile Reload',
      dateTime: 'Just now',
      status: 'Completed',
      referenceNumber: '${carrier.substring(0, 3).toUpperCase()}-RLD-${DateTime.now().millisecondsSinceEpoch.toString().substring(6, 12)}',
      isCredit: true,
    );
    _transactions.insert(0, txn);
    notifyListeners();
  }

  /// Top-up via Visa / Mastercard Debit or Credit Card
  void topUpViaBankCard({
    required double amount,
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
  }) {
    _walletBalance += amount;
    final last4 = cardNumber.replaceAll(' ', '').length >= 4
        ? cardNumber.replaceAll(' ', '').substring(cardNumber.replaceAll(' ', '').length - 4)
        : '9921';
    final isVisa = cardNumber.trim().startsWith('4');
    final cardBrand = isVisa ? 'Visa' : 'Mastercard';

    final txn = WalletTransaction(
      id: 'TXN-CRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: '$cardBrand Card Top-Up',
      description: 'Processed securely via $cardBrand ending in $last4 ($cardHolder)',
      amount: amount,
      type: WalletTxnType.topUp,
      method: 'Bank Card',
      dateTime: 'Just now',
      status: 'Completed',
      referenceNumber: 'PG-${cardBrand.toUpperCase()}-${DateTime.now().millisecondsSinceEpoch.toString().substring(6, 12)}',
      isCredit: true,
    );
    _transactions.insert(0, txn);
    notifyListeners();
  }

  /// Top-up via Direct Bank Transfer / Deposit Slip (Subject to Admin Approval)
  void topUpViaBankTransfer({
    required double amount,
    required String bankName,
    required String refNumber,
  }) {
    _walletBalance += amount;
    final txn = WalletTransaction(
      id: 'TXN-BNK-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: 'Bank Transfer Top-Up ($bankName)',
      description: 'Transfer slip verified & approved: $refNumber',
      amount: amount,
      type: WalletTxnType.topUp,
      method: 'Bank Transfer',
      dateTime: 'Just now',
      status: 'Completed',
      referenceNumber: refNumber,
      isCredit: true,
    );
    _transactions.insert(0, txn);
    notifyListeners();
  }

  /// Request a payout to bank account
  bool requestPayout({
    required double amount,
    required String bankName,
    required String accountNumber,
  }) {
    if (amount > _pendingPayout || amount <= 0) {
      return false;
    }
    _pendingPayout -= amount;
    final txn = WalletTransaction(
      id: 'TXN-PAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: 'Payout Request ($bankName)',
      description: 'Requested transfer to A/C $accountNumber',
      amount: amount,
      type: WalletTxnType.payout,
      method: 'Bank Payout',
      dateTime: 'Just now',
      status: 'Processing',
      referenceNumber: 'PAY-REQ-${DateTime.now().millisecondsSinceEpoch.toString().substring(6, 12)}',
      isCredit: false,
    );
    _transactions.insert(0, txn);
    notifyListeners();
    return true;
  }

  /// Deduct 10% platform fee when quotation is accepted
  bool deductPlatformFee({
    required double orderAmount,
    required String orderId,
    required String serviceTitle,
  }) {
    final fee = orderAmount * 0.10;
    if (_walletBalance < fee) {
      return false; // Insufficient wallet balance
    }
    _walletBalance -= fee;
    final txn = WalletTransaction(
      id: 'TXN-FEE-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      title: 'Platform Fee (Order #$orderId)',
      description: '10% service fee for "$serviceTitle"',
      amount: fee,
      type: WalletTxnType.serviceFee,
      method: 'Platform Fee',
      dateTime: 'Just now',
      status: 'Completed',
      referenceNumber: 'FEE-$orderId',
      isCredit: false,
    );
    _transactions.insert(0, txn);
    notifyListeners();
    return true;
  }
}
