import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'package:collection/collection.dart';
import '../services/market_data_service.dart';
import '../utils/constants.dart';
import '../widgets/live_builders.dart';
import '../widgets/stock_row.dart';
import 'ticket_screen.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  String _query = '';
  String _filter = 'All';
  bool _searchOpen = false;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  final List<String> _filters = ['All', 'Gainers', 'Losers'];

  /// Symbols to show for the current search and filter, alphabetically.
  List<String> _visibleSymbols() {
    final feed = MarketDataService.instance;
    return kSymbols.where((s) {
      if (_query.isNotEmpty && !s.contains(_query)) return false;
      final change = feed.stock(s).change;
      return switch (_filter) {
        'Gainers' => !change.isNegative,
        'Losers' => change.isNegative,
        _ => true,
      };
    }).toList()..sort();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _searchOpen
              ? TextField(
                  key: const ValueKey('search'),
                  controller: _searchController,
                  focusNode: _searchFocus,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  cursorColor: const Color(0xFF3B82F6),
                  decoration: const InputDecoration(
                    hintText: 'Search symbol...',
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toUpperCase()),
                )
              : const Text(
                  'Live Market',
                  key: ValueKey('title'),
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
                ),
        ),
        actions: [
          const _TickRateMenu(),
          IconButton(
            icon: Icon(
              _searchOpen ? Icons.close_rounded : Icons.search_rounded,
              color: Colors.white70,
            ),
            onPressed: () {
              setState(() {
                _searchOpen = !_searchOpen;
                if (!_searchOpen) {
                  _query = '';
                  _searchController.clear();
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Live indicator ─────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                bottom: BorderSide(color: Colors.white10, width: 0.5),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _PulsingDot(),
                const SizedBox(width: 6),
                const Text(
                  'Live · Market is Open',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // ── Filter chips ───────────────────────────────────────────────
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: _filters.map((f) {
                final isActive = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _filter = f),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? const Color(0xFF3B82F6).withValues(alpha: 0.15)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isActive
                              ? const Color(0xFF3B82F6).withValues(alpha: 0.6)
                              : Colors.white10,
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isActive
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isActive
                              ? const Color(0xFF3B82F6)
                              : Colors.grey.shade400,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // ── Stock list ─────────────────────────────────────────────────
          Expanded(
            child: TickSelector<List<String>>(
              select: _visibleSymbols,
              equals: const ListEquality<String>().equals,
              builder: (context, symbols) {
                if (symbols.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          color: Colors.white24,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _query.isNotEmpty
                              ? 'No results for "$_query"'
                              : 'No $_filter stocks right now',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  physics: const BouncingScrollPhysics(),
                  itemCount: symbols.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    color: Colors.white10,
                    indent: 72,
                    endIndent: 16,
                  ),
                  itemBuilder: (context, index) {
                    final symbol = symbols[index];
                    return StockRow(
                      key: ValueKey(symbol),
                      symbol: symbol,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TicketScreen(symbol: symbol),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Tick-rate debug setting ────────────────────────────────────────────────
class _TickRateMenu extends StatelessWidget {
  const _TickRateMenu();

  @override
  Widget build(BuildContext context) {
    final feed = MarketDataService.instance;
    return ValueListenableBuilder<int>(
      valueListenable: feed.tickIntervalMs,
      builder: (context, interval, _) => PopupMenuButton<int>(
        tooltip: 'Tick rate (debug)',
        icon: const Icon(Icons.speed_rounded, color: Colors.white70),
        color: AppColors.surface,
        initialValue: interval,
        onSelected: feed.setTickInterval,
        itemBuilder: (_) => [
          const PopupMenuItem<int>(
            enabled: false,
            child: Text(
              'Tick rate (per stock)',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ),
          for (final ms in kTickIntervalPresetsMs)
            PopupMenuItem<int>(
              value: ms,
              child: Text(
                '${(1000 / ms).toStringAsFixed(ms > 1000 ? 1 : 0)}/sec'
                '  ·  ${10 * 1000 ~/ ms}/sec overall'
                '${ms == kTickIntervalMs ? '  (default)' : ''}'
                '${ms <= 200 ? '  · stress' : ''}',
                style: TextStyle(
                  color: ms == interval
                      ? const Color(0xFF3B82F6)
                      : Colors.white,
                  fontSize: 13,
                  fontWeight: ms == interval
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Pulsing dot ────────────────────────────────────────────────────────────
class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _scale = Tween(
      begin: 0.8,
      end: 1.3,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _opacity = Tween(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Transform.scale(
        scale: _scale.value,
        child: Opacity(
          opacity: _opacity.value,
          child: const Icon(Icons.circle, size: 7, color: Color(0xFF10B981)),
        ),
      ),
    );
  }
}
