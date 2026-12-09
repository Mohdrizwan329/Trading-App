import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'package:provider/provider.dart';

import '../models/holding.dart';
import '../services/market_data_service.dart';
import '../services/portfolio_service.dart';
import '../utils/decimal.dart';
import '../widgets/empty_state.dart';
import '../widgets/live_builders.dart';
import '../widgets/price_flash.dart';
import 'ticket_screen.dart';

enum _SortBy { pnl, symbol, value }

const _green = Color(0xFF10B981);
const _red = Color(0xFFEF4444);
const _amber = Color(0xFFF59E0B);

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  _SortBy _sortBy = _SortBy.pnl;

  /// Symbols in display order for the current prices and sort mode.
  List<String> _sortedSymbols(List<Holding> holdings) {
    final feed = MarketDataService.instance;
    Money ltp(Holding h) => feed.stock(h.symbol).ltp;

    final sorted = List<Holding>.of(holdings)
      ..sort((a, b) {
        final byKey = switch (_sortBy) {
          _SortBy.pnl => b.pnl(ltp(b)).compareTo(a.pnl(ltp(a))),
          _SortBy.value =>
            b.currentValue(ltp(b)).compareTo(a.currentValue(ltp(a))),
          _SortBy.symbol => 0,
        };
        // Symbol as tie-breaker keeps the order stable between ticks.
        return byKey != 0 ? byKey : a.symbol.compareTo(b.symbol);
      });
    return [for (final h in sorted) h.symbol];
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = context.watch<PortfolioService>();
    final holdings = portfolio.holdings;
    final bySymbol = {for (final h in holdings) h.symbol: h};

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'Holdings',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
      ),
      body: !portfolio.isLoaded
          ? const Center(
              child: CircularProgressIndicator(color: _amber, strokeWidth: 2),
            )
          : holdings.isEmpty
          ? const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No holdings yet',
              subtitle: 'Place a Buy order to see your portfolio here',
            )
          : Column(
              children: [
                _SummaryCard(holdings: holdings),
                _sortChips(),
                const SizedBox(height: 8),
                Expanded(
                  // Rebuilds the list only when the order changes;
                  // each row updates its own numbers on its own tick.
                  child: TickSelector<List<String>>(
                    select: () => _sortedSymbols(holdings),
                    equals: const ListEquality<String>().equals,
                    builder: (context, order) => ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: order.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: Colors.white10,
                        indent: 72,
                        endIndent: 16,
                      ),
                      itemBuilder: (context, index) => _HoldingRow(
                        key: ValueKey(order[index]),
                        holding: bySymbol[order[index]]!,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sortChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            'Sort by',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
          ),
          const SizedBox(width: 8),
          for (final s in _SortBy.values)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: GestureDetector(
                onTap: () => setState(() => _sortBy = s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _sortBy == s
                        ? _amber.withValues(alpha: 0.15)
                        : const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _sortBy == s
                          ? _amber.withValues(alpha: 0.6)
                          : Colors.white10,
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    switch (s) {
                      _SortBy.pnl => 'P&L ↓',
                      _SortBy.symbol => 'Symbol',
                      _SortBy.value => 'Value ↓',
                    },
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _sortBy == s
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _sortBy == s ? _amber : Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Summary ────────────────────────────────────────────────────────────────

/// Totals across all holdings. Recomputed once per feed tick batch from the
/// same prices the rows show, so it always equals the sum of the rows.
class _SummaryCard extends StatelessWidget {
  final List<Holding> holdings;
  const _SummaryCard({required this.holdings});

  @override
  Widget build(BuildContext context) {
    final feed = MarketDataService.instance;
    return RepaintBoundary(
      child: LiveValueBuilder<int>(
        listenable: feed.ticks,
        builder: (context, _) {
          var invested = Money.zero();
          var current = Money.zero();
          for (final h in holdings) {
            invested = invested + h.invested;
            current = current + h.currentValue(feed.stock(h.symbol).ltp);
          }
          final pnl = current - invested;
          final pnlPct = pnl.percentOf(invested);
          final isPositive = !pnl.isNegative;
          final pnlColor = isPositive ? _green : _red;

          return Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10, width: 0.5),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _summaryTile('Invested', invested.format()),
                    ),
                    Container(width: 0.5, height: 40, color: Colors.white10),
                    Expanded(
                      child: _summaryTile(
                        'Current',
                        current.format(),
                        align: CrossAxisAlignment.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: isPositive
                        ? const Color(0xFF052E1C)
                        : const Color(0xFF2D0A0A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: pnlColor.withValues(alpha: 0.35),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total P&L',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            isPositive
                                ? Icons.arrow_drop_up_rounded
                                : Icons.arrow_drop_down_rounded,
                            color: pnlColor,
                            size: 20,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${pnl.format(showPlus: true)}  '
                            '(${pnlPct >= 0 ? '+' : ''}${pnlPct.toStringAsFixed(2)}%)',
                            style: TextStyle(
                              color: pnlColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _summaryTile(
    String label,
    String value, {
    CrossAxisAlignment align = CrossAxisAlignment.start,
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

// ── Row ────────────────────────────────────────────────────────────────────

/// One holding. Rebuilds only when its own symbol ticks.
class _HoldingRow extends StatelessWidget {
  final Holding holding;
  const _HoldingRow({super.key, required this.holding});

  static const _avatarColors = [
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFF3B82F6),
    Color(0xFF06B6D4),
    Color(0xFFF59E0B),
  ];

  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final symbol = holding.symbol;
    final avatarColor =
        _avatarColors[symbol.codeUnitAt(0) % _avatarColors.length];

    return RepaintBoundary(
      child: LiveStockBuilder(
        symbol: symbol,
        builder: (context, stock) {
          final ltp = stock.ltp;
          final pnl = holding.pnl(ltp);
          final pnlPct = holding.pnlPercent(ltp);
          final rowColor = pnl.isNegative ? _red : _green;

          return InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TicketScreen(symbol: symbol)),
            ),
            splashColor: rowColor.withValues(alpha: 0.06),
            highlightColor: rowColor.withValues(alpha: 0.04),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: avatarColor.withValues(alpha: 0.15),
                    child: Text(
                      symbol[0],
                      style: TextStyle(
                        color: avatarColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Left: symbol, qty × avg, invested
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          symbol,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Qty ${holding.quantity}  ·  Avg ${holding.avgCost.format()}',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                            fontFeatures: _tabular,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'LTP ${ltp.format()}',
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: _tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Right: current value, P&L ₹ and %
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Only the value flashes on a tick, not the whole row.
                      PriceFlash(
                        tickDirection: stock.lastTickDirection,
                        tickSeq: stock.seq,
                        borderRadius: BorderRadius.circular(6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        child: Text(
                          holding.currentValue(ltp).format(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            fontFeatures: _tabular,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        pnl.format(showPlus: true),
                        style: TextStyle(
                          color: rowColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFeatures: _tabular,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: rowColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '${pnlPct >= 0 ? '+' : ''}${pnlPct.toStringAsFixed(2)}%',
                          style: TextStyle(
                            color: rowColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: _tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
