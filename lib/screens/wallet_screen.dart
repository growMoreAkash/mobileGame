import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/wallet_service.dart';

class WalletScreen extends StatefulWidget {
  final bool openAddMoney;
  const WalletScreen({super.key, this.openAddMoney = false});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with SingleTickerProviderStateMixin {
  WalletData? _walletData;
  List<WalletTransaction> _transactions = [];
  bool _loadingWallet = true;
  bool _loadingTxs    = true;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadWallet();
    _loadTransactions();

    // Auto-open add money dialog if coming from home
    if (widget.openAddMoney) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAddMoneyDialog();
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    final result = await WalletService.getBalance();
    if (mounted) {
      setState(() {
        _walletData    = result.data;
        _loadingWallet = false;
      });
    }
  }

  Future<void> _loadTransactions() async {
    final result = await WalletService.getTransactions(limit: 50);
    if (mounted) {
      setState(() {
        _transactions = result.data ?? [];
        _loadingTxs   = false;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() { _loadingWallet = true; _loadingTxs = true; });
    await Future.wait([_loadWallet(), _loadTransactions()]);
  }

  // ── Add Money Dialog ─────────────────────────────────────────
  void _showAddMoneyDialog() {
    final amountCtrl = TextEditingController();
    bool isLoading = false;

    final List<int> quickAmounts = [100, 200, 500, 1000, 2000, 5000];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text('Add Money to Wallet',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 4),
              const Text('Min ₹10 • Max ₹1,00,000',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),

              const SizedBox(height: 20),

              // Amount input
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w400,
                      color: AppTheme.textSecondary),
                  hintText: '0.00',
                  hintStyle: const TextStyle(
                      fontSize: 28, color: AppTheme.textHint),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppTheme.neonPurple, width: 2),
                  ),
                  fillColor: AppTheme.surfaceLight,
                  filled: true,
                ),
              ),

              const SizedBox(height: 16),

              // Quick amounts
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: quickAmounts.map((amt) {
                  return GestureDetector(
                    onTap: () => amountCtrl.text = amt.toString(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.divider),
                      ),
                      child: Text('₹$amt',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary)),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),

              // Proceed button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final amt = double.tryParse(amountCtrl.text);
                          if (amt == null || amt < 10) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Minimum amount is ₹10'),
                                backgroundColor: AppTheme.error,
                              ),
                            );
                            return;
                          }

                          setModalState(() => isLoading = true);

                          // Create Razorpay order
                          final orderResult =
                              await WalletService.createOrder(amt);

                          if (!mounted) return;

                          if (!orderResult.success) {
                            setModalState(() => isLoading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(orderResult.message),
                                backgroundColor: AppTheme.error,
                              ),
                            );
                            return;
                          }

                          setModalState(() => isLoading = false);
                          Navigator.pop(context); // Close bottom sheet

                          // ── For Mobile: Use razorpay_flutter SDK ──────
                          // Add `razorpay_flutter: ^1.3.7` to pubspec.yaml
                          // and call Razorpay().open(options) here.
                          // ── For Web/Dev Testing: Use simulated payment ─
                          _showRazorpaySimulator(orderResult.data!);
                        },
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Container(
                      alignment: Alignment.center,
                      child: isLoading
                          ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white))
                          : const Text('Proceed to Pay',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, size: 12, color: AppTheme.textHint),
                    SizedBox(width: 4),
                    Text('Secured by Razorpay',
                        style: TextStyle(fontSize: 11, color: AppTheme.textHint)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Razorpay Simulator (for dev/web testing) ─────────────────
  // On real mobile build, replace with razorpay_flutter SDK
  void _showRazorpaySimulator(RazorpayOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Complete Payment',
            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.neonPurple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(Icons.payment_rounded,
                      size: 40, color: AppTheme.neonPurple),
                  const SizedBox(height: 8),
                  Text('₹${(order.amount / 100).toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary)),
                  const SizedBox(height: 4),
                  Text('Order: ${order.orderId}',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '⚠️ Test Mode - On mobile, Razorpay payment screen will appear here.',
              style: TextStyle(fontSize: 11, color: AppTheme.textHint),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // Simulate payment verification with test data
              final result = await WalletService.verifyPayment(
                razorpayOrderId:   order.orderId,
                razorpayPaymentId: 'pay_test_${DateTime.now().millisecondsSinceEpoch}',
                razorpaySignature: 'test_signature_placeholder',
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(result.success
                      ? result.message
                      : result.message),
                  backgroundColor:
                      result.success ? AppTheme.success : AppTheme.error,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  margin: const EdgeInsets.all(16),
                ));
                if (result.success) _refresh();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.neonPurple,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Simulate Payment ✓',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Withdraw Dialog ──────────────────────────────────────────
  void _showWithdrawDialog() {
    final amountCtrl = TextEditingController();
    final upiCtrl    = TextEditingController();
    final formKey    = GlobalKey<FormState>();
    bool isLoading   = false;
    final minAmt     = _walletData?.minWithdrawal ?? 100;
    final balance    = _walletData?.balance ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                const Text('Withdraw Funds',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary)),
                const SizedBox(height: 4),
                Text('Min ₹$minAmt • Balance: ₹$balance',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),

                const SizedBox(height: 20),

                // Amount
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))
                  ],
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Amount (₹)',
                    labelStyle: const TextStyle(color: AppTheme.textSecondary),
                    prefixIcon: const Icon(Icons.currency_rupee,
                        color: AppTheme.neonCyan, size: 20),
                    fillColor: AppTheme.surfaceLight,
                    filled: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.divider)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppTheme.neonCyan, width: 2)),
                  ),
                  validator: (val) {
                    final amt = double.tryParse(val ?? '');
                    if (amt == null || amt <= 0) return 'Enter a valid amount';
                    if (amt < minAmt) return 'Minimum withdrawal is ₹$minAmt';
                    if (amt > balance) return 'Insufficient wallet balance';
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // UPI ID
                TextFormField(
                  controller: upiCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'UPI ID (e.g. name@upi)',
                    labelStyle: const TextStyle(color: AppTheme.textSecondary),
                    prefixIcon: const Icon(Icons.account_balance_rounded,
                        color: AppTheme.neonCyan, size: 20),
                    fillColor: AppTheme.surfaceLight,
                    filled: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.divider)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppTheme.neonCyan, width: 2)),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 5) {
                      return 'Enter a valid UPI ID';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: Colors.orange, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Withdrawals are processed within 24 hours',
                          style: TextStyle(
                              fontSize: 12, color: Colors.orange),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isLoading
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setModalState(() => isLoading = true);

                            final result = await WalletService.withdraw(
                              amount: double.parse(amountCtrl.text),
                              upiId:  upiCtrl.text.trim(),
                            );

                            if (!mounted) return;
                            setModalState(() => isLoading = false);
                            Navigator.pop(context);

                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(result.message),
                              backgroundColor: result.success
                                  ? AppTheme.success
                                  : AppTheme.error,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              margin: const EdgeInsets.all(16),
                              duration: const Duration(seconds: 4),
                            ));

                            if (result.success) _refresh();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonCyan,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : const Text('Submit Withdrawal',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient)),
          CustomPaint(painter: _GridPainter(), size: MediaQuery.of(context).size),

          SafeArea(
            child: Column(
              children: [
                // ── App Bar ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.divider),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18, color: AppTheme.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text('My Wallet',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary)),
                    ],
                  ),
                ),

                // ── Balance Card ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A0F3C), Color(0xFF0F1A3C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: AppTheme.neonPurple.withOpacity(0.3),
                          width: 1.5),
                    ),
                    child: Column(
                      children: [
                        const Text('Available Balance',
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.textSecondary)),
                        const SizedBox(height: 8),
                        _loadingWallet
                            ? const CircularProgressIndicator(
                                color: AppTheme.neonPurple)
                            : Text(
                                '₹ ${(_walletData?.balance ?? 0).toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary)),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: _showAddMoneyDialog,
                                child: Container(
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_rounded,
                                          size: 20, color: Colors.white),
                                      SizedBox(width: 6),
                                      Text('Add Money',
                                          style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GestureDetector(
                                onTap: _showWithdrawDialog,
                                child: Container(
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceLight,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: AppTheme.neonCyan.withOpacity(0.5),
                                        width: 1.5),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.arrow_upward_rounded,
                                          size: 18, color: AppTheme.neonCyan),
                                      SizedBox(width: 6),
                                      Text('Withdraw',
                                          style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.neonCyan)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Tabs ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TabBar(
                    controller: _tabController,
                    indicator: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppTheme.textSecondary,
                    labelStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                    tabs: const [Tab(text: 'All'), Tab(text: 'Withdrawals')],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Transaction List ──────────────────────────────
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTxList(_transactions),
                      _buildTxList(_transactions
                          .where((t) => t.category == 'withdrawal')
                          .toList()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTxList(List<WalletTransaction> txs) {
    if (_loadingTxs) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.neonPurple));
    }
    if (txs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_rounded, size: 48, color: AppTheme.textHint),
            SizedBox(height: 12),
            Text('No transactions yet',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      color: AppTheme.neonPurple,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: txs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _TxTile(tx: txs[i]),
      ),
    );
  }
}

// ── Transaction Tile ───────────────────────────────────────────────
class _TxTile extends StatelessWidget {
  final WalletTransaction tx;
  const _TxTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isCredit = tx.type == 'credit';
    final color = isCredit ? AppTheme.success : AppTheme.neonPink;

    final icons = {
      'deposit':    Icons.arrow_downward_rounded,
      'withdrawal': Icons.arrow_upward_rounded,
      'game_entry': Icons.sports_esports_rounded,
      'game_win':   Icons.emoji_events_rounded,
      'refund':     Icons.refresh_rounded,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icons[tx.category] ?? Icons.swap_horiz_rounded,
                color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description.isNotEmpty ? tx.description : tx.category,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                if (tx.upiId.isNotEmpty)
                  Text('UPI: ${tx.upiId}',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                Text(_formatDate(tx.createdAt),
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textHint)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${isCredit ? '+' : '-'}₹${tx.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: color)),
              const SizedBox(height: 4),
              _Badge(tx.status),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const m = ['Jan','Feb','Mar','Apr','May','Jun',
                'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${dt.day} ${m[dt.month-1]} • ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }
}

class _Badge extends StatelessWidget {
  final String status;
  const _Badge(this.status);

  @override
  Widget build(BuildContext context) {
    Color c;
    switch (status) {
      case 'completed': c = AppTheme.success; break;
      case 'pending':   c = Colors.orange;   break;
      default:          c = AppTheme.error;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(fontSize: 10, color: c, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF7C3AED).withOpacity(0.035)
      ..strokeWidth = 1.0;
    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }
  @override bool shouldRepaint(_) => false;
}
