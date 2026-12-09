import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../models/order.dart';
import '../utils/constants.dart';
import '../widgets/stock_row.dart';
import 'ticket_screen.dart';

class TradeScreen extends StatefulWidget {
  const TradeScreen({super.key});

  @override
  State<TradeScreen> createState() => _TradeScreenState();
}

class _TradeScreenState extends State<TradeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _query = '';
  bool _searchOpen = false;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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
                  cursorColor: const Color(0xFF10B981),
                  decoration: const InputDecoration(
                    hintText: 'Search symbol...',
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toUpperCase()),
                )
              : const Text(
                  'Buy / Sell',
                  key: ValueKey('title'),
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
                ),
        ),
        actions: [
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white10, width: 0.5),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFF10B981),
              indicatorWeight: 2,
              indicatorSize: TabBarIndicatorSize.label,
              labelColor: const Color(0xFF10B981),
              unselectedLabelColor: Colors.grey,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              tabs: const [
                Tab(text: 'Buy'),
                Tab(text: 'Sell'),
              ],
            ),
          ),
        ),
      ),
      body: Builder(
        builder: (context) {
          final symbols =
              kSymbols
                  .where((s) => _query.isEmpty || s.contains(_query))
                  .toList()
                ..sort();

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
                    'No results for "$_query"',
                    style: const TextStyle(color: Colors.white38, fontSize: 14),
                  ),
                ],
              ),
            );
          }

          Widget listFor(OrderSide side) => ListView.separated(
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
                    builder: (_) =>
                        TicketScreen(symbol: symbol, initialSide: side),
                  ),
                ),
              );
            },
          );

          return TabBarView(
            controller: _tabController,
            children: [
              // ── Buy tab ───────────────────────────────────────────────
              Column(
                children: [
                  const _HintBanner(
                    icon: Icons.trending_up_rounded,
                    color: Color(0xFF10B981),
                    text: 'Tap any stock to place a Buy order',
                  ),
                  Expanded(child: listFor(OrderSide.buy)),
                ],
              ),

              // ── Sell tab ──────────────────────────────────────────────
              Column(
                children: [
                  const _HintBanner(
                    icon: Icons.trending_down_rounded,
                    color: Color(0xFFEF4444),
                    text: 'Tap any stock to place a Sell order',
                  ),
                  Expanded(child: listFor(OrderSide.sell)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Hint banner ────────────────────────────────────────────────────────────
class _HintBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _HintBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        border: Border(
          bottom: BorderSide(color: color.withValues(alpha: 0.2), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: color.withValues(alpha: 0.85),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
