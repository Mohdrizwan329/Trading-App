import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'watchlist_screen.dart';
import 'market_screen.dart';
import 'trade_screen.dart';
import 'holdings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final _screens = const [
    WatchlistScreen(),
    MarketScreen(),
    TradeScreen(),
    HoldingsScreen(),
  ];

  final List<IconData> _selectedIcons = const [
    Icons.star_rounded,
    Icons.show_chart_rounded,
    Icons.swap_horiz_rounded,
    Icons.account_balance_wallet_rounded,
  ];

  final List<IconData> _unselectedIcons = const [
    Icons.star_outline_rounded,
    Icons.show_chart_rounded,
    Icons.swap_horiz_rounded,
    Icons.account_balance_wallet_outlined,
  ];

  final List<String> _labels = const [
    'Watchlist',
    'Market',
    'Buy/Sell',
    'Holdings',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: Colors.white10, width: 0.5)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: List.generate(_labels.length, (i) => _navItem(i)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index) {
    final isSelected = _index == index;
    // Icon and label: white when selected, one grey for every unselected tab.
    final itemColor = isSelected ? Colors.white : const Color(0xFF555555);

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = index),
        borderRadius: BorderRadius.circular(14),
        splashColor: Colors.white.withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.04),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.navSelected
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? _selectedIcons[index] : _unselectedIcons[index],
                color: itemColor,
                size: 22,
              ),
              const SizedBox(height: 3),
              Text(
                _labels[index],
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: itemColor,
                  letterSpacing: 0.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
