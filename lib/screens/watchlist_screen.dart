import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'package:provider/provider.dart';
import '../models/watchlist.dart';
import '../services/watchlist_service.dart';
import '../utils/constants.dart';
import '../widgets/empty_state.dart';
import '../widgets/stock_row.dart';
import 'ticket_screen.dart';

const _purple = Color(0xFF7C3AED);
const _blue = Color(0xFF3B82F6);
const _red = Color(0xFFEF4444);

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;

  /// Id of a list just created, so its tab can be selected.
  String? _focusId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lists = context.watch<WatchlistService>().lists;
    final focusIndex = _focusId == null
        ? -1
        : lists.indexWhere((w) => w.id == _focusId);

    if (_tabController == null || _tabController!.length != lists.length) {
      final oldIndex = _tabController?.index ?? 0;
      _tabController?.dispose();
      _tabController = null;
      if (lists.isNotEmpty) {
        _tabController = TabController(
          length: lists.length,
          vsync: this,
          initialIndex: (focusIndex >= 0 ? focusIndex : oldIndex).clamp(
            0,
            lists.length - 1,
          ),
        )..addListener(() => setState(() {}));
      }
    } else if (focusIndex >= 0) {
      _tabController!.index = focusIndex;
    }
    _focusId = null;
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Watchlist? _current(List<Watchlist> lists) {
    final c = _tabController;
    if (c == null || lists.isEmpty) return null;
    return lists[c.index.clamp(0, lists.length - 1)];
  }

  @override
  Widget build(BuildContext context) {
    final lists = context.watch<WatchlistService>().lists;
    final current = _current(lists);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'Watchlists',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        actions: [
          if (current != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Colors.white70),
              tooltip: 'Rename watchlist',
              onPressed: () => _showRenameDialog(current),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: _red),
              tooltip: 'Delete watchlist',
              onPressed: () => _confirmDelete(current),
            ),
          ],
          // New watchlist button
          GestureDetector(
            onTap: _showCreateDialog,
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _purple.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _purple.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 16, color: _purple),
                  SizedBox(width: 4),
                  Text(
                    'New',
                    style: TextStyle(
                      color: _purple,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: lists.isEmpty || _tabController == null
          ? EmptyState(
              icon: Icons.star_outline_rounded,
              title: 'No watchlists yet',
              subtitle: 'Create one to start tracking stocks',
              action: GestureDetector(
                onTap: _showCreateDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _purple.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _purple.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 18, color: _purple),
                      SizedBox(width: 6),
                      Text(
                        'Create Watchlist',
                        style: TextStyle(
                          color: _purple,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: [
                // ── Pill tabs (long-press to rename) ──────────────────
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    itemCount: lists.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => _Pill(
                      label: lists[index].name,
                      count: lists[index].symbols.length,
                      selected: _tabController!.index == index,
                      onTap: () => _tabController!.animateTo(index),
                      onLongPress: () => _showRenameDialog(lists[index]),
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      for (final wl in lists)
                        _WatchlistBody(key: ValueKey(wl.id), watchlist: wl),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _confirmDelete(Watchlist wl) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.white24, width: 1),
        ),
        title: const Text(
          'Delete watchlist?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          '"${wl.name}" and all its stocks will be removed.',
          style: const TextStyle(color: Colors.white60, fontSize: 13),
        ),
        actions: [
          _DialogButton(
            label: 'Cancel',
            color: _blue,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          _DialogButton(
            label: 'Delete',
            color: _red,
            bold: true,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<WatchlistService>().delete(wl.id);
    }
  }

  Future<void> _showCreateDialog() async {
    final service = context.read<WatchlistService>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(
        title: 'New Watchlist',
        confirmLabel: 'Create',
        validate: service.validateName,
      ),
    );
    if (name == null || !mounted) return;
    final created = await service.create(name);
    if (mounted) setState(() => _focusId = created.id);
  }

  Future<void> _showRenameDialog(Watchlist wl) async {
    final service = context.read<WatchlistService>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(
        title: 'Rename Watchlist',
        confirmLabel: 'Save',
        initialValue: wl.name,
        validate: (n) => service.validateName(n, exceptId: wl.id),
      ),
    );
    if (name == null || name == wl.name || !mounted) return;
    await service.rename(wl.id, name);
  }
}

// ── Pill tab ────────────────────────────────────────────────────────────────
class _Pill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _Pill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _purple.withValues(alpha: 0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _purple.withValues(alpha: 0.55) : Colors.white10,
            width: 0.5,
          ),
        ),
        child: Text(
          '$label · $count',
          style: TextStyle(
            color: selected ? _purple : Colors.grey.shade400,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ── Dialog pieces ───────────────────────────────────────────────────────────
class _DialogButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool bold;
  final VoidCallback? onPressed;

  const _DialogButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600),
      ),
    );
  }
}

/// Text-input dialog for creating or renaming a watchlist.
/// Shows validation errors inline and returns the trimmed name.
class _NameDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final String initialValue;
  final String? Function(String) validate;

  const _NameDialog({
    required this.title,
    required this.confirmLabel,
    required this.validate,
    this.initialValue = '',
  });

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initialValue)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialValue.length,
    );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    final error = widget.validate(name);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white24, width: 1),
      ),
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: WatchlistService.maxNameLength,
        cursorColor: _purple,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'e.g. Tech Stocks',
          hintStyle: const TextStyle(color: Colors.white30),
          errorText: _error,
          counterStyle: const TextStyle(color: Colors.white30),
          filled: true,
          fillColor: const Color(0xFF252525),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.white12, width: 0.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _purple, width: 1),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _red, width: 1),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _red, width: 1),
          ),
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        _DialogButton(
          label: 'Cancel',
          color: _blue,
          onPressed: () => Navigator.pop(context),
        ),
        _DialogButton(
          label: widget.confirmLabel,
          color: _purple,
          bold: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

// ── Watchlist body ──────────────────────────────────────────────────────────
class _WatchlistBody extends StatelessWidget {
  final Watchlist watchlist;
  const _WatchlistBody({super.key, required this.watchlist});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Add stocks button ───────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: InkWell(
            onTap: () => _showAddPicker(context),
            borderRadius: BorderRadius.circular(10),
            splashColor: _purple.withValues(alpha: 0.1),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10, width: 0.5),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 18, color: _purple),
                  SizedBox(width: 6),
                  Text(
                    'Add Stocks',
                    style: TextStyle(
                      color: _purple,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Stock list ──────────────────────────────────────────────
        // Each row listens to its own symbol, keyed by symbol, so a reorder
        // moves the row together with its price subscription.
        Expanded(
          child: watchlist.symbols.isEmpty
              ? const EmptyState(
                  icon: Icons.inbox_rounded,
                  title: 'Empty watchlist',
                  subtitle: 'Tap Add Stocks to include stocks',
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: watchlist.symbols.length,
                  onReorder: (oldIndex, newIndex) => context
                      .read<WatchlistService>()
                      .reorder(watchlist.id, oldIndex, newIndex),
                  proxyDecorator: (child, index, animation) => Material(
                    color: Colors.transparent,
                    child: ScaleTransition(
                      scale: animation.drive(
                        Tween(
                          begin: 1.0,
                          end: 1.03,
                        ).chain(CurveTween(curve: Curves.easeOut)),
                      ),
                      child: child,
                    ),
                  ),
                  itemBuilder: (context, index) {
                    final symbol = watchlist.symbols[index];
                    return Dismissible(
                      key: ValueKey(symbol),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: _red.withValues(alpha: 0.15),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: _red,
                        ),
                      ),
                      onDismissed: (_) => _remove(context, symbol),
                      child: StockRow(
                        symbol: symbol,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TicketScreen(symbol: symbol),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _remove(BuildContext context, String symbol) {
    final service = context.read<WatchlistService>();
    final index = watchlist.symbols.indexOf(symbol);
    service.removeSymbol(watchlist.id, symbol);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '$symbol removed from ${watchlist.name}',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF2B2B2B),
          duration: const Duration(seconds: 3),
          // Snackbars with an action persist by default; let this one time out.
          persist: false,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'UNDO',
            textColor: _purple,
            onPressed: () async {
              await service.addSymbol(watchlist.id, symbol);
              final updated = service.getById(watchlist.id);
              if (updated == null) return;
              final from = updated.symbols.length - 1;
              final to = index.clamp(0, from);
              if (from != to) await service.reorder(watchlist.id, from, to);
            },
          ),
        ),
      );
  }

  /// Picker listing all 10 stocks. Stocks already in the list are shown
  /// with a check; tapping toggles them in or out.
  Future<void> _showAddPicker(BuildContext context) async {
    final service = context.read<WatchlistService>();
    String query = '';

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final inList = (service.getById(watchlist.id)?.symbols ?? const [])
              .toSet();
          final filtered = kSymbols
              .where((s) => s.contains(query.toUpperCase()))
              .toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            maxChildSize: 0.9,
            minChildSize: 0.35,
            builder: (_, scrollController) => Column(
              children: [
                // Handle
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(
                    children: [
                      const Text(
                        'Add Stock',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${inList.length}/${kSymbols.length} added',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Search field
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    cursorColor: _purple,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search symbol...',
                      hintStyle: const TextStyle(color: Colors.white30),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Colors.white38,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF1E1E1E),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Colors.white12,
                          width: 0.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _purple, width: 1),
                      ),
                    ),
                    onChanged: (v) => setModalState(() => query = v.trim()),
                  ),
                ),
                const Divider(height: 1, color: Colors.white10),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No stocks found',
                            style: TextStyle(color: Colors.white38),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            color: Colors.white10,
                            indent: 16,
                          ),
                          itemBuilder: (_, i) {
                            final symbol = filtered[i];
                            final added = inList.contains(symbol);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 4,
                              ),
                              title: Text(
                                symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                kCompanyNames[symbol] ?? '',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              trailing: Icon(
                                added
                                    ? Icons.check_circle_rounded
                                    : Icons.add_circle_outline_rounded,
                                color: _purple,
                                size: 22,
                              ),
                              onTap: () async {
                                if (added) {
                                  await service.removeSymbol(
                                    watchlist.id,
                                    symbol,
                                  );
                                } else {
                                  await service.addSymbol(watchlist.id, symbol);
                                }
                                setModalState(() {});
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
