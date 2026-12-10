import 'package:flutter/material.dart';
import 'api_client.dart';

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
  final String method;
  final String dateTime;
  final String status;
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

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? 'TOPUP').toString().toUpperCase();
    WalletTxnType parsedType;
    bool credit;
    switch (rawType) {
      case 'PLATFORM_FEE':
        parsedType = WalletTxnType.serviceFee;
        credit = false;
        break;
      case 'PAYOUT':
        parsedType = WalletTxnType.payout;
        credit = false;
        break;
      case 'JOB_PAYMENT':
        parsedType = WalletTxnType.jobEarning;
        credit = true;
        break;
      case 'TOPUP':
      default:
        parsedType = WalletTxnType.topUp;
        credit = true;
        break;
    }

    final methodStr = (json['method'] ?? 'Wallet').toString();
    final titleStr = (json['title'] ??
            (parsedType == WalletTxnType.topUp
                ? '$methodStr Top-Up'
                : parsedType == WalletTxnType.jobEarning
                    ? 'Job Earnings Credited'
                    : parsedType == WalletTxnType.payout
                        ? 'Bank Payout'
                        : 'Platform Service Fee'))
        .toString();

    return WalletTransaction(
      id: (json['id'] ?? '').toString(),
      title: titleStr,
      description: (json['description'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: parsedType,
      method: methodStr,
      dateTime: (json['date'] ?? '').toString(),
      status: (json['status'] ?? 'Completed').toString(),
      referenceNumber: json['reference']?.toString(),
      isCredit: json['isCredit'] is bool ? json['isCredit'] as bool : credit,
    );
  }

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
          return const Color(0xFFF59E0B);
        } else if (method.toLowerCase().contains('reload')) {
          return const Color(0xFF0284C7);
        }
        return const Color(0xFFD97706);
      case WalletTxnType.serviceFee:
        return const Color(0xFFEF4444);
      case WalletTxnType.payout:
        return const Color(0xFF6366F1);
      case WalletTxnType.jobEarning:
        return const Color(0xFFD97706);
    }
  }
}

class WalletService extends ChangeNotifier {
  static final WalletService _instance = WalletService._internal();
  factory WalletService() => _instance;
  static WalletService get instance => _instance;

  WalletService._internal();

  final ApiClient _apiClient = ApiClient();

  double _walletBalance = 0.0;
  double _pendingPayout = 0.0;
  double _lifetimeGross = 0.0;
  bool _isLoading = false;
  final List<WalletTransaction> _transactions = [];

  double get walletBalance => _walletBalance;
  String get formattedWalletBalance => _walletBalance.toStringAsFixed(2);

  double get pendingPayout => _pendingPayout;
  String get formattedPendingPayout => _pendingPayout.toStringAsFixed(2);

  double get lifetimeGross => _lifetimeGross;
  String get formattedLifetimeGross => _lifetimeGross.toStringAsFixed(2);

  bool get isLoading => _isLoading;
  List<WalletTransaction> get transactions => List.unmodifiable(_transactions);

  /// Fetch real wallet balance, payout balance, lifetime earnings, and transactions from PostgreSQL
  Future<void> fetchWallet() async {
    if (!_apiClient.isAuthenticated) return;
    _isLoading = true;
    try {
      final res = await _apiClient.get('/provider/wallet');
      if (res is Map<String, dynamic>) {
        _walletBalance = (res['balance'] as num?)?.toDouble() ?? 0.0;
        _pendingPayout = (res['pendingPayout'] as num?)?.toDouble() ?? 0.0;
        _lifetimeGross = (res['lifetimeEarnings'] as num?)?.toDouble() ?? 0.0;

        if (res['transactions'] is List) {
          final rawTxns = res['transactions'] as List;
          _transactions
            ..clear()
            ..addAll(
              rawTxns
                  .whereType<Map<String, dynamic>>()
                  .map(WalletTransaction.fromJson),
            );
        }
      }
    } catch (e) {
      debugPrint('[WalletService] Failed to fetch wallet from DB: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Top-up via Dialog eZ Cash (persisted to PostgreSQL)
  Future<Map<String, dynamic>> topUpViaEzCash({
    required double amount,
    required String mobileNumber,
    required String pin,
  }) async {
    final res = await _apiClient.post(
      '/provider/wallet/topup',
      body: {
        'amount': amount,
        'payment_method': 'Dialog eZ Cash',
        'account_number': mobileNumber,
        'notes': 'Instant deposit from Dialog eZ Cash ($mobileNumber)',
      },
    );
    await fetchWallet();
    return res is Map<String, dynamic> ? res : {'status': 'Pending'};
  }

  /// Top-up via Mobile Carrier Reload (persisted to PostgreSQL)
  Future<Map<String, dynamic>> topUpViaReload({
    required double amount,
    required String carrier,
    required String mobileNumber,
  }) async {
    final res = await _apiClient.post(
      '/provider/wallet/topup',
      body: {
        'amount': amount,
        'payment_method': '$carrier Mobile Reload',
        'account_number': mobileNumber,
        'notes': 'Carrier balance recharge ($carrier: $mobileNumber)',
      },
    );
    await fetchWallet();
    return res is Map<String, dynamic> ? res : {'status': 'Pending'};
  }

  /// Top-up via Visa / Mastercard Debit or Credit Card (persisted to PostgreSQL)
  Future<Map<String, dynamic>> topUpViaBankCard({
    required double amount,
    required String cardNumber,
    required String cardHolder,
    required String expiry,
    required String cvv,
  }) async {
    final clean = cardNumber.replaceAll(' ', '');
    final last4 = clean.length >= 4 ? clean.substring(clean.length - 4) : clean;
    final cardBrand = cardNumber.trim().startsWith('4') ? 'Visa' : 'Mastercard';
    final res = await _apiClient.post(
      '/provider/wallet/topup',
      body: {
        'amount': amount,
        'payment_method': '$cardBrand Bank Card',
        'account_number': '•••• $last4',
        'notes': 'Processed via $cardBrand ending in $last4 ($cardHolder)',
      },
    );
    await fetchWallet();
    return res is Map<String, dynamic> ? res : {'status': 'Pending'};
  }

  /// Top-up via Direct Bank Transfer / Deposit Slip (saved to PostgreSQL for Admin Approval)
  Future<Map<String, dynamic>> topUpViaBankTransfer({
    required double amount,
    required String bankName,
    required String refNumber,
  }) async {
    final res = await _apiClient.post(
      '/provider/wallet/topup',
      body: {
        'amount': amount,
        'payment_method': 'Bank Transfer (Slip Upload)',
        'bank_name': bankName,
        'reference_number': refNumber,
        'notes': 'Bank slip submitted ($bankName, Ref: $refNumber)',
      },
    );
    await fetchWallet();
    return res is Map<String, dynamic> ? res : {'status': 'Pending'};
  }

  /// Request a payout to bank account (persisted to PostgreSQL)
  Future<bool> requestPayout({
    required double amount,
    required String bankName,
    required String accountNumber,
    String accountName = 'Service Provider',
    String branch = 'Main',
  }) async {
    if (amount > _pendingPayout || amount <= 0) {
      return false;
    }
    try {
      await _apiClient.post(
        '/provider/wallet/payout',
        body: {
          'amount': amount,
          'bank_name': bankName,
          'account_number': accountNumber,
          'account_name': accountName,
          'branch': branch,
        },
      );
      await fetchWallet();
      return true;
    } catch (e) {
      debugPrint('[WalletService] Payout request error: $e');
      return false;
    }
  }
}
