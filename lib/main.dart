import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'utils/app_colors.dart';
import 'package:trading_app/screens/splash_screen.dart';
import 'services/market_data_service.dart';
import 'services/portfolio_service.dart';
import 'services/watchlist_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  MarketDataService.instance.start();
  runApp(const TradingApp());
}

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => WatchlistService()..load()),
        ChangeNotifierProvider(create: (_) => PortfolioService()..load()),
      ],
      child: MaterialApp(
        title: 'TradePro',
        debugShowCheckedModeBanner: false,
        theme: _theme(),
        themeMode: ThemeMode.dark,
        home: const SplashScreen(),
      ),
    );
  }

  ThemeData _theme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF7C3AED), // Purple
        secondary: Color(0xFF3B82F6), // Blue
        tertiary: Color(0xFF10B981), // Green
        error: Color(0xFFEF4444),
        surface: AppColors.surface,
        onSurface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: Colors.transparent,
        height: 70,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? null : Colors.grey.shade500,
          );
        }),
      ),
      dividerColor: Colors.white10,
    );
  }
}
