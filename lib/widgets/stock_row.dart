import 'package:flutter/material.dart';
import '../models/stock.dart';
import '../utils/constants.dart';
import 'live_builders.dart';
import 'price_flash.dart';

/// One live row: symbol, company, LTP, change and change %.
/// Rebuilds only when its own symbol ticks.
class StockRow extends StatelessWidget {
  final String symbol;
  final VoidCallback? onTap;
  final bool showCompanyName;

  const StockRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.showCompanyName = true,
  });

  // Consistent colors for each stock
  static const Map<String, Color> iconColors = {
    'RELIANCE': Color(0xFF6366F1),
    'TCS': Color(0xFF3B82F6),
    'INFY': Color(0xFF06B6D4),
    'HDFCBANK': Color(0xFFEC4899),
    'ICICIBANK': Color(0xFFF43F5E),
    'SBIN': Color(0xFF8B5CF6),
    'ITC': Color(0xFF14B8A6),
    'LT': Color(0xFFF59E0B),
    'BHARTIARTL': Color(0xFFEF4444),
    'AXISBANK': Color(0xFFA855F7),
  };

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LiveStockBuilder(
        symbol: symbol,
        builder: (context, stock) => _buildRow(stock),
      ),
    );
  }

  Widget _buildRow(Stock stock) {
    final isUp = stock.isUp;
    final isDown = stock.isDown;
    final changeColor = isUp
        ? const Color(0xFF10B981)
        : isDown
        ? const Color(0xFFEF4444)
        : Colors.grey;

    final iconColor = iconColors[stock.symbol] ?? const Color(0xFF6B7280);
    final companyName = kCompanyNames[stock.symbol] ?? stock.symbol;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Colored circle with letter
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  stock.symbol[0],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Symbol + company name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stock.symbol,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  if (showCompanyName) ...[
                    const SizedBox(height: 2),
                    Text(
                      companyName,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Price + change
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Only the price flashes on a tick, not the whole row.
                PriceFlash(
                  tickDirection: stock.lastTickDirection,
                  tickSeq: stock.seq,
                  borderRadius: BorderRadius.circular(6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  child: Text(
                    stock.ltp.format(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: Colors.white,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${stock.change.format(showPlus: true)} (${stock.changePercent >= 0 ? '+' : ''}${stock.changePercent.toStringAsFixed(2)}%)',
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
      ),
    );
  }
}
