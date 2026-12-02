import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../services/market_feed.dart';
import '../../widgets/trade_widgets.dart';
import '../market/market_view.dart' show openTicket;

/// Multiple persisted watchlists: create / rename / delete lists, add stocks
/// from a picker, drag to reorder, swipe to remove.
class WatchlistsView extends StatelessWidget {
  const WatchlistsView({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final requested = app.selectedWatchlist.value; // subscribes Obx
      return ListenableBuilder(
        listenable: app.store,
        builder: (context, _) {
          final lists = app.store.watchlists;
          final index = requested >= lists.length ? 0 : requested;
          final selected = lists[index];

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _ListChips(app: app, lists: lists, selectedIndex: index),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${selected.symbols.length} of ${MarketFeed.symbols.length} stocks',
                          style: AppStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Watchlist options',
                    onPressed: () => _showMenu(context, selected),
                    icon: const Icon(Icons.more_horiz_rounded),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onPressed: () => _showPicker(context, selected),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (selected.symbols.isEmpty)
                AppCard(
                  child: EmptyState(
                    icon: Icons.bookmark_add_outlined,
                    title: 'This list is empty',
                    message: 'Add stocks to track their live prices here.',
                    action: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(160, 46),
                      ),
                      onPressed: () => _showPicker(context, selected),
                      child: const Text('Add stocks'),
                    ),
                  ),
                )
              else
                _rows(context, selected),
            ],
          );
        },
      );
    });
  }

  Widget _rows(BuildContext context, Watchlist watchlist) {
    final messenger = ScaffoldMessenger.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: watchlist.symbols.length,
        proxyDecorator: (child, index, animation) => Material(
          color: AppColors.surfaceHigh,
          elevation: 8,
          shadowColor: AppColors.indigo.withValues(alpha: .25),
          borderRadius: BorderRadius.circular(14),
          child: child,
        ),
        onReorder: (oldIndex, newIndex) =>
            app.reorder(watchlist, oldIndex, newIndex),
        itemBuilder: (context, index) {
          final symbol = watchlist.symbols[index];
          final isLast = index == watchlist.symbols.length - 1;
          return Dismissible(
            // Key includes the list id so rows never share state across lists.
            key: ValueKey('${watchlist.id}-$symbol'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 22),
              color: AppColors.loss.withValues(alpha: .85),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.white,
              ),
            ),
            onDismissed: (_) {
              app.removeSymbol(watchlist, symbol);
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text('$symbol removed'),
                    action: SnackBarAction(
                      label: 'UNDO',
                      textColor: AppColors.gold,
                      onPressed: () =>
                          app.insertSymbol(watchlist, index, symbol),
                    ),
                  ),
                );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QuoteTile(
                  symbol: symbol,
                  quote: app.market.quotes[symbol]!,
                  history: app.market.history[symbol]!,
                  onTap: () => openTicket(context, app, symbol),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: AppColors.textMuted,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                if (!isLast) const Divider(),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- dialogs

  Future<void> _showMenu(BuildContext context, Watchlist watchlist) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => _WatchlistActionsSheet(
        name: watchlist.name,
        onRename: () => Navigator.pop(sheet, 'rename'),
        onDelete: () => Navigator.pop(sheet, 'delete'),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'rename') {
      await showDialog<void>(
        context: context,
        builder: (_) => _NameDialog(
          title: 'Rename watchlist',
          action: 'Save',
          initial: watchlist.name,
          onSubmit: (name) => app.renameWatchlist(watchlist, name),
        ),
      );
    } else if (choice == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Delete watchlist?'),
          content: Text(
            '"${watchlist.name}" and its stock list will be removed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text('Delete', style: TextStyle(color: AppColors.loss)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      final error = await app.deleteWatchlist(watchlist);
      if (error != null && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  Future<void> _showPicker(BuildContext context, Watchlist watchlist) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => ListenableBuilder(
        // Rebuilds on every toggle, so the checkmarks always match the list.
        listenable: app.store,
        builder: (_, __) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheet).height * .8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          Icons.bookmark_add_rounded,
                          color: AppColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add to ${watchlist.name}',
                              style: Theme.of(sheet).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${watchlist.symbols.length} selected',
                              style: AppStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                        ),
                        onPressed: () => Navigator.pop(sheet),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final symbol in MarketFeed.symbols)
                        _PickerRow(
                          symbol: symbol,
                          quote: app.market.quotes[symbol]!,
                          selected: watchlist.symbols.contains(symbol),
                          onTap: () => app.toggleSymbol(watchlist, symbol),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListChips extends StatelessWidget {
  const _ListChips({
    required this.app,
    required this.lists,
    required this.selectedIndex,
  });
  final AppController app;
  final List<Watchlist> lists;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < lists.length; i++) ...[
            _chip(
              label: lists[i].name,
              count: lists[i].symbols.length,
              selected: i == selectedIndex,
              onTap: () => app.selectedWatchlist.value = i,
            ),
            const SizedBox(width: 8),
          ],
          GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _NameDialog(
                title: 'New watchlist',
                action: 'Create',
                hint: 'e.g. Long-term picks',
                onSubmit: app.createWatchlist,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: .22),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.add_rounded, size: 18, color: AppColors.gold),
                  SizedBox(width: 4),
                  Text(
                    'New',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w800,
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

  Widget _chip({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? AppColors.gold : AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: selected ? AppColors.gold : AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected
                  ? Colors.white.withValues(alpha: .72)
                  : AppColors.textMuted,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.symbol,
    required this.quote,
    required this.selected,
    required this.onTap,
  });
  final String symbol;
  final ValueListenable<Quote> quote;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.cyan.withValues(alpha: .07)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          StockBadge(symbol: symbol, size: 38),
          const SizedBox(width: 12),
          Expanded(child: Text(symbol, style: AppStyles.symbol)),
          ValueListenableBuilder<Quote>(
            valueListenable: quote,
            builder: (_, q, __) => Text(money(q.last), style: AppStyles.number),
          ),
          const SizedBox(width: 14),
          Icon(
            selected ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: selected ? AppColors.gold : AppColors.textMuted,
          ),
        ],
      ),
    ),
  );
}

class _WatchlistActionsSheet extends StatelessWidget {
  const _WatchlistActionsSheet({
    required this.name,
    required this.onRename,
    required this.onDelete,
  });
  final String name;
  final VoidCallback onRename, onDelete;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.indigo.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.bookmarks_rounded, color: AppColors.indigo),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text('Watchlist settings', style: AppStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ActionTile(
            icon: Icons.edit_rounded,
            color: AppColors.indigo,
            title: 'Rename watchlist',
            subtitle: 'Change this list’s name',
            onTap: onRename,
          ),
          const SizedBox(height: 8),
          _ActionTile(
            icon: Icons.delete_outline_rounded,
            color: AppColors.loss,
            title: 'Delete watchlist',
            subtitle: 'Remove this list permanently',
            onTap: onDelete,
          ),
        ],
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color.withValues(alpha: .08),
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppStyles.caption),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ),
      ),
    ),
  );
}

/// Name input with inline validation errors coming from the controller.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.action,
    required this.onSubmit,
    this.initial = '',
    this.hint,
  });
  final String title, action, initial;
  final String? hint;
  final Future<String?> Function(String name) onSubmit;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial,
  );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final error = await widget.onSubmit(_text.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 24),
    contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
    actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.indigo, AppColors.cyan],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.bookmark_add_rounded, color: Colors.white),
        ),
        const SizedBox(height: 16),
        Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 5),
        Text(
          'Keep your market ideas beautifully organised.',
          textAlign: TextAlign.center,
          style: AppStyles.caption,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _text,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: widget.hint ?? 'Watchlist name',
            errorText: _error,
            prefixIcon: const Icon(Icons.edit_outlined),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(104, 46),
          backgroundColor: AppColors.indigo,
          foregroundColor: Colors.white,
        ),
        onPressed: _submit,
        child: Text(widget.action),
      ),
    ],
  );
}
