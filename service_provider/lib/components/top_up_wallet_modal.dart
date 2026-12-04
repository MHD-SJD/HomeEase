import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/wallet_service.dart';
import '../theme/app_colors.dart';

class TopUpWalletModal extends StatefulWidget {
  final String? initialMethod; // 'ezCash', 'reload', 'card', 'bank'
  final VoidCallback? onTopUpSuccess;

  const TopUpWalletModal({
    super.key,
    this.initialMethod,
    this.onTopUpSuccess,
  });

  static Future<void> show(
    BuildContext context, {
    String? initialMethod,
    VoidCallback? onTopUpSuccess,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TopUpWalletModal(
        initialMethod: initialMethod,
        onTopUpSuccess: onTopUpSuccess,
      ),
    );
  }

  @override
  State<TopUpWalletModal> createState() => _TopUpWalletModalState();
}

class _TopUpWalletModalState extends State<TopUpWalletModal> {
  final _amountCtrl = TextEditingController(text: '5000');
  late String _selectedMethod; // 'ezCash', 'reload', 'card', 'bank'

  // eZ Cash Controllers
  final _ezCashMobileCtrl = TextEditingController(text: '077 458 9120');
  final _ezCashPinCtrl = TextEditingController(text: '1234');

  // Mobile Reload Controllers
  String _selectedCarrier = 'Dialog';
  final _reloadMobileCtrl = TextEditingController(text: '071 884 1029');

  // Bank Card Controllers
  final _cardNumberCtrl = TextEditingController(text: '4532 8901 2345 7890');
  final _cardHolderCtrl = TextEditingController(text: 'KASUN BANDARA');
  final _cardExpiryCtrl = TextEditingController(text: '08/28');
  final _cardCvvCtrl = TextEditingController(text: '882');

  // Bank Transfer Controllers
  String _selectedBank = 'Commercial Bank of Ceylon';
  final _bankRefCtrl = TextEditingController();

  bool _isProcessing = false;

  final List<double> _presets = [1000, 2500, 5000, 10000, 20000];

  final List<String> _carriers = [
    'Dialog',
    'SLTMobitel',
    'Airtel',
    'Hutch',
  ];

  final List<String> _banks = [
    'Commercial Bank of Ceylon',
    'Sampath Bank (Vishwa)',
    'Bank of Ceylon (BOC SmartPay)',
    'Hatton National Bank (HNB)',
    'Nations Trust Bank (FriMi)',
  ];

  @override
  void initState() {
    super.initState();
    _selectedMethod = widget.initialMethod ?? 'ezCash';
    _bankRefCtrl.text =
        'TXN-COMB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _ezCashMobileCtrl.dispose();
    _ezCashPinCtrl.dispose();
    _reloadMobileCtrl.dispose();
    _cardNumberCtrl.dispose();
    _cardHolderCtrl.dispose();
    _cardExpiryCtrl.dispose();
    _cardCvvCtrl.dispose();
    _bankRefCtrl.dispose();
    super.dispose();
  }

  void _handleTopUp() async {
    final amt = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amt < 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a minimum top-up amount of LKR 100.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);
    HapticFeedback.mediumImpact();

    final wallet = WalletService.instance;
    String methodLabel = '';
    String topUpStatus = 'Approved';

    try {
      Map<String, dynamic> res;
      if (_selectedMethod == 'ezCash') {
        methodLabel = 'Dialog eZ Cash';
        res = await wallet.topUpViaEzCash(
          amount: amt,
          mobileNumber: _ezCashMobileCtrl.text.trim(),
          pin: _ezCashPinCtrl.text.trim(),
        );
      } else if (_selectedMethod == 'reload') {
        methodLabel = '$_selectedCarrier Mobile Reload';
        res = await wallet.topUpViaReload(
          amount: amt,
          carrier: _selectedCarrier,
          mobileNumber: _reloadMobileCtrl.text.trim(),
        );
      } else if (_selectedMethod == 'card') {
        methodLabel = 'Visa / Mastercard';
        res = await wallet.topUpViaBankCard(
          amount: amt,
          cardNumber: _cardNumberCtrl.text.trim(),
          cardHolder: _cardHolderCtrl.text.trim(),
          expiry: _cardExpiryCtrl.text.trim(),
          cvv: _cardCvvCtrl.text.trim(),
        );
      } else {
        methodLabel = _selectedBank;
        res = await wallet.topUpViaBankTransfer(
          amount: amt,
          bankName: _selectedBank,
          refNumber: _bankRefCtrl.text.trim(),
        );
      }
      topUpStatus = (res['status'] ?? 'Approved').toString();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit wallet top-up: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isProcessing = false);

    Navigator.pop(context); // Close sheet
    widget.onTopUpSuccess?.call();

    if (topUpStatus == 'Pending') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bank deposit slip of LKR ${amt.toStringAsFixed(2)} submitted to Admin for approval.',
          ),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      _showSuccessDialog(amt, methodLabel, wallet.walletBalance);
    }
  }

  void _showSuccessDialog(double amount, String method, double newBalance) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: Color(0xFFD1FAE5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF10B981),
                size: 42,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Wallet Top-Up Successful!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.darkForest,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'LKR ${amount.toStringAsFixed(2)} has been credited to your Service Provider Wallet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700, height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.lightMint.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.softSage.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Updated Wallet Balance:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.deepEvergreen),
                  ),
                  Text(
                    'LKR ${newBalance.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 6),
                Text(
                  'Method: $method',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Top-Up Provider Wallet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Current Balance: LKR ${WalletService.instance.formattedWalletBalance}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  color: Colors.grey.shade700,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 16),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Amount selector section
                  const Text(
                    'Select or Enter Top-Up Amount (LKR)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Preset chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _presets.map((preset) {
                        final isSelected =
                            _amountCtrl.text == preset.toStringAsFixed(0);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              'Rs. ${preset.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.darkForest,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primaryGreen,
                            backgroundColor: Colors.grey.shade100,
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primaryGreen
                                  : Colors.grey.shade300,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _amountCtrl.text = preset.toStringAsFixed(0);
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Amount TextField
                  TextField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                    decoration: InputDecoration(
                      prefixText: 'LKR  ',
                      prefixStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.primaryGreen,
                          width: 2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Payment Channel Selection Tabs
                  const Text(
                    'Select Deposit Channel',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: _buildMethodTab(
                          id: 'ezCash',
                          title: 'eZ Cash',
                          icon: Icons.flash_on_rounded,
                          accentColor: const Color(0xFFF59E0B),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMethodTab(
                          id: 'reload',
                          title: 'Reload',
                          icon: Icons.phone_android_rounded,
                          accentColor: const Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMethodTab(
                          id: 'card',
                          title: 'Bank Card',
                          icon: Icons.credit_card_rounded,
                          accentColor: const Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMethodTab(
                          id: 'bank',
                          title: 'Bank Slip',
                          icon: Icons.account_balance_rounded,
                          accentColor: const Color(0xFF6366F1),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Dynamic Form based on selected method
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _buildMethodDetailsForm(),
                  ),

                  const SizedBox(height: 24),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _handleTopUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isProcessing
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Processing Deposit...',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              'Deposit LKR ${_amountCtrl.text.isEmpty ? "0" : _amountCtrl.text} to Wallet',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_rounded, size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          '256-Bit Encrypted & Central Bank of Sri Lanka Compliant',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodTab({
    required String id,
    required String title,
    required IconData icon,
    required Color accentColor,
  }) {
    final isSelected = _selectedMethod == id;
    return InkWell(
      onTap: () => setState(() => _selectedMethod = id),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.12)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? accentColor : Colors.grey.shade300,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? accentColor : Colors.grey.shade600,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? AppColors.darkForest : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodDetailsForm() {
    switch (_selectedMethod) {
      case 'ezCash':
        return _buildEzCashForm();
      case 'reload':
        return _buildReloadForm();
      case 'card':
        return _buildCardForm();
      case 'bank':
      default:
        return _buildBankSlipForm();
    }
  }

  // 1. Dialog eZ Cash Form
  Widget _buildEzCashForm() {
    return Container(
      key: const ValueKey('ezCashForm'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Dialog eZ Cash Top-Up',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF92400E),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Instant Credit',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Dialog / eZ Cash Mobile Number',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _ezCashMobileCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: '077 •••••••',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: const Icon(Icons.phone_iphone_rounded, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'eZ Cash Wallet 4-Digit PIN',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _ezCashPinCtrl,
            obscureText: true,
            maxLength: 4,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: '••••',
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 2. Mobile Carrier Reload Form
  Widget _buildReloadForm() {
    return Container(
      key: const ValueKey('reloadForm'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFF0284C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_android_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Mobile Carrier Direct Reload',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0369A1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Select Network Operator',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _carriers.map((carrier) {
              final isSelected = _selectedCarrier == carrier;
              return ChoiceChip(
                label: Text(
                  carrier,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : AppColors.darkForest,
                  ),
                ),
                selected: isSelected,
                selectedColor: const Color(0xFF0284C7),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: isSelected ? const Color(0xFF0284C7) : Colors.grey.shade300,
                ),
                onSelected: (_) => setState(() => _selectedCarrier = carrier),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Text(
            'Mobile Phone Number for Reload Top-Up',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _reloadMobileCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: 'e.g. 071 884 1029',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: const Icon(Icons.sim_card_outlined, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. Bank Card (Visa / Mastercard) Form
  Widget _buildCardForm() {
    return Container(
      key: const ValueKey('cardForm'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.credit_card_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Visa & Mastercard Debit / Credit',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF166534),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Text(
                  'VISA / MC',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '16-Digit Card Number',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _cardNumberCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: '4532 •••• •••• 7890',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: const Icon(Icons.payment_rounded, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Cardholder Name',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _cardHolderCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'NAME ON CARD',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Expiry (MM/YY)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _cardExpiryCtrl,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        hintText: 'MM/YY',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CVV',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _cardCvvCtrl,
                      obscureText: true,
                      maxLength: 3,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: '•••',
                        counterText: '',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 4. Bank Transfer / Deposit Slip Form
  Widget _buildBankSlipForm() {
    return Container(
      key: const ValueKey('bankForm'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDDD6FE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFF6366F1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Bank Transfer / Counter Deposit',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4338CA),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Deposited Bank Account',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _selectedBank,
            items: _banks
                .map((b) => DropdownMenuItem(
                      value: b,
                      child: Text(b, style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedBank = val);
            },
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Transfer / Slip Reference Number',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _bankRefCtrl,
            decoration: InputDecoration(
              hintText: 'e.g. TXN-COMB-991204',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: const Icon(Icons.receipt_long_rounded, size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
