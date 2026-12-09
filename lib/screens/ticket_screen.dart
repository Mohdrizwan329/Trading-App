import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/order.dart';
import '../models/stock.dart';
import '../services/market_data_service.dart';
import '../services/portfolio_service.dart';
import '../utils/decimal.dart';
import '../widgets/live_builders.dart';
import 'order_confirmation_screen.dart';

class TicketScreen extends StatefulWidget {
  final String symbol;
  final OrderSide? initialSide;

  const TicketScreen({super.key, required this.symbol, this.initialSide});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen>
    with SingleTickerProviderStateMixin {
  late OrderSide _side;
  final _qtyController = TextEditingController(text: '1');
  final _qtyFocus = FocusNode();
  String? _error;
  bool _submitting = false;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  // UX: Track if user has interacted (avoid showing errors on fresh load)
  bool _hasInteracted = false;

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide ?? OrderSide.buy;

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _qtyFocus.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  /// Largest quantity accepted, keeps order value well inside int range.
  static const _maxQtyDigits = 7;

  int get _qty => int.tryParse(_qtyController.text.trim()) ?? 0;

  /// Inline validation message for the current input at [ltp], or null.
  /// Hidden until the user has touched the form.
  String? _inlineError(PortfolioService portfolio, Money ltp) {
    if (!_hasInteracted) return null;
    if (_qty <= 0) return 'Enter a whole number of shares (1 or more)';
    return portfolio.validate(
      symbol: widget.symbol,
      side: _side,
      quantity: _qty,
      ltp: ltp,
    );
  }

  void _triggerShake() {
    _shakeController.forward(from: 0);
    HapticFeedback.mediumImpact();
  }

  void _setSide(OrderSide side) {
    if (_side == side) return;
    HapticFeedback.selectionClick();
    setState(() {
      _side = side;
      _error = null;
    });
  }

  void _setQty(int qty) {
    HapticFeedback.lightImpact();
    _qtyController.text = qty.toString();
    // Move cursor to end
    _qtyController.selection = TextSelection.fromPosition(
      TextPosition(offset: _qtyController.text.length),
    );
    setState(() {
      _hasInteracted = true;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = context.watch<PortfolioService>();

    return Scaffold(
      // UX: Dismiss keyboard when tapping outside
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: LiveStockBuilder(
          symbol: widget.symbol,
          builder: (context, stock) {
            final ltp = stock.ltp;
            final orderValue = ltp * _qty;
            final held = portfolio.quantityHeld(widget.symbol);
            final isBuy = _side == OrderSide.buy;
            final changeColor = stock.isUp
                ? const Color(0xFF10B981)
                : stock.isDown
                ? const Color(0xFFEF4444)
                : Colors.grey;

            final inlineError = _inlineError(portfolio, ltp);

            return Scaffold(
              appBar: AppBar(
                title: Text(
                  widget.symbol,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                centerTitle: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () {
                    if (Navigator.canPop(context)) Navigator.of(context).pop();
                  },
                ),
                // UX: Show live price in AppBar subtitle for context while scrolling
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: const Color(0xFF2A2A2A)),
                ),
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  // ── Stock header ──────────────────────────────────
                  _StockHeader(
                    symbol: widget.symbol,
                    ltp: ltp,
                    stock: stock,
                    changeColor: changeColor,
                  ),
                  const SizedBox(height: 20),

                  // ── Buy / Sell toggle ─────────────────────────────
                  _SideToggle(
                    isBuy: isBuy,
                    onBuy: () => _setSide(OrderSide.buy),
                    onSell: () => _setSide(OrderSide.sell),
                  ),
                  const SizedBox(height: 24),

                  // ── Quantity input ────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Quantity',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      // UX: Show max sellable inline
                      if (!isBuy && held > 0)
                        GestureDetector(
                          onTap: () => _setQty(held),
                          child: Text(
                            'MAX: $held',
                            style: const TextStyle(
                              color: Color(0xFF3B82F6),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // UX: Shake animation on invalid submit
                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) {
                      final offset = _shakeController.isAnimating
                          ? 8 *
                                (0.5 - (_shakeAnimation.value - 0.5).abs()) *
                                (_shakeAnimation.value > 0.5 ? 1 : -1)
                          : 0.0;
                      return Transform.translate(
                        offset: Offset(offset, 0),
                        child: child,
                      );
                    },
                    child: TextField(
                      controller: _qtyController,
                      focusNode: _qtyFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(_maxQtyDigits),
                      ],
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isBuy
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                            width: 1.5,
                          ),
                        ),
                        // UX: Contextual hint text
                        hintText: '0',
                        hintStyle: TextStyle(color: Colors.grey.shade700),
                        // UX: Show error state with border
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFEF4444),
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                      onChanged: (_) => setState(() {
                        _hasInteracted = true;
                        _error = null;
                      }),
                    ),
                  ),

                  // UX: Inline quantity validation
                  if (inlineError != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        inlineError,
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  // ── Quick qty chips ───────────────────────────────
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [10, 25, 50, 100, 500].map((q) {
                        final isSelected = _qty == q;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            child: ActionChip(
                              label: Text(
                                '+$q',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade300,
                                  fontSize: 13,
                                ),
                              ),
                              backgroundColor: isSelected
                                  ? (isBuy
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444))
                                  : AppColors.surface,
                              side: BorderSide.none,
                              onPressed: () => _setQty(q),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Order summary card ────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(label: 'Price (live)', value: ltp.format()),
                        const _Divider(),
                        _InfoRow(
                          label: 'Order value',
                          value: orderValue.format(),
                          highlight: true,
                        ),
                        const _Divider(),
                        _InfoRow(
                          label: 'Available balance',
                          value: portfolio.balance.format(),
                          // UX: Warn when balance is tight
                          valueColor: isBuy && orderValue > portfolio.balance
                              ? const Color(0xFFEF4444)
                              : null,
                        ),
                        if (!isBuy) ...[
                          const _Divider(),
                          _InfoRow(label: 'Shares held', value: '$held shares'),
                        ],
                      ],
                    ),
                  ),

                  // ── Error banner ──────────────────────────────────
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    _ErrorBanner(message: _error!),
                  ],

                  const SizedBox(height: 28),

                  // ── CTA button ────────────────────────────────────
                  _SubmitButton(
                    isBuy: isBuy,
                    submitting: _submitting,
                    qty: _qty,
                    symbol: widget.symbol,
                    onPressed: _submit,
                  ),

                  const SizedBox(height: 10),
                  const Center(
                    child: Text(
                      'Executed at current market price',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;
    setState(() => _hasInteracted = true);

    final portfolio = context.read<PortfolioService>();
    // Market order: executes at the LTP at this exact moment, not at the
    // price that was on screen during the last frame.
    final ltp = MarketDataService.instance.stock(widget.symbol).ltp;

    final error = _qty <= 0
        ? 'Enter a whole number of shares (1 or more)'
        : portfolio.validate(
            symbol: widget.symbol,
            side: _side,
            quantity: _qty,
            ltp: ltp,
          );
    if (error != null) {
      _triggerShake();
      setState(() => _error = error);
      return;
    }

    setState(() {
      _error = null;
      _submitting = true;
    });
    HapticFeedback.mediumImpact();

    try {
      final order = await portfolio.placeOrder(
        symbol: widget.symbol,
        side: _side,
        quantity: _qty,
        ltp: ltp,
      );
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(order: order),
        ),
      );
    } on OrderRejected catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
      _triggerShake();
    } catch (e) {
      // Saving to disk failed; the order itself was applied in memory.
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Order placed, but saving failed: $e';
      });
    }
  }
}

class _StockHeader extends StatelessWidget {
  final String symbol;
  final Money ltp;
  final Stock stock;
  final Color changeColor;

  const _StockHeader({
    required this.symbol,
    required this.ltp,
    required this.stock,
    required this.changeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: Color(0xFF3B82F6),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                symbol[0],
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  symbol,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                // UX: "Live" badge for clarity
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      'Live price',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                ltp.format(),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                '${stock.changePercent >= 0 ? '+' : ''}${stock.changePercent.toStringAsFixed(2)}%  ${stock.change.format()}',
                style: TextStyle(
                  color: changeColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SideToggle extends StatelessWidget {
  final bool isBuy;
  final VoidCallback onBuy;
  final VoidCallback onSell;

  const _SideToggle({
    required this.isBuy,
    required this.onBuy,
    required this.onSell,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SideBtn(
              label: 'Buy',
              selected: isBuy,
              color: const Color(0xFF10B981),
              onTap: onBuy,
            ),
          ),
          Expanded(
            child: _SideBtn(
              label: 'Sell',
              selected: !isBuy,
              color: const Color(0xFFEF4444),
              onTap: onSell,
            ),
          ),
        ],
      ),
    );
  }
}

class _SideBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _SideBtn({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : color,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final bool isBuy;
  final bool submitting;
  final int qty;
  final String symbol;
  final VoidCallback onPressed;

  const _SubmitButton({
    required this.isBuy,
    required this.submitting,
    required this.qty,
    required this.symbol,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: isBuy
              ? const Color(0xFF10B981)
              : const Color(0xFFEF4444),
          disabledBackgroundColor:
              (isBuy ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                  .withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: submitting ? null : onPressed,
        child: submitting
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isBuy
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isBuy ? 'Place Buy Order' : 'Place Sell Order',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: highlight ? 14 : 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              fontSize: highlight ? 15 : 14,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: const Color(0xFF2A2A2A));
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFEF4444).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFEF4444),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
