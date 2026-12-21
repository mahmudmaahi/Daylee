import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/security/app_lock_policy.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/currency_helper.dart';
import '../../money_management/controllers/money_controller.dart';
import '../controllers/wishlist_controller.dart';
import '../models/wish_item.dart';
import 'wish_editor.dart';
import 'wish_media_widgets.dart';

Color tierColor(WishTier t) => switch (t) {
  WishTier.must => AppColors.error,
  WishTier.want => AppColors.primary,
  WishTier.dream => AppColors.info,
};

class WishDetailScreen extends StatefulWidget {
  const WishDetailScreen({super.key, required this.wishId});

  final String wishId;

  @override
  State<WishDetailScreen> createState() => _WishDetailScreenState();
}

class _WishDetailScreenState extends State<WishDetailScreen> {
  final _c = Get.find<WishlistController>();
  final _page = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _openLink(String link) async {
    var uri = Uri.tryParse(link.trim());
    if (uri == null) return;
    if (!uri.hasScheme) uri = Uri.parse('https://${link.trim()}');
    AppLockPolicy.expectExternal();
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) Get.snackbar('Link', 'Could not open that link.');
  }

  Future<void> _addSaved(WishItem w) async {
    final ctrl = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Put money aside'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Amount',
            prefixText: '${CurrencyHelper.symbol} ',
            helperText: w.total > 0
                ? 'Still needed: ${CurrencyHelper.format(w.remaining)}'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(d).pop(CurrencyHelper.parse(ctrl.text)),
            style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (amount != null && amount > 0) await _c.addSaved(w, amount);
  }

  Future<void> _buy(WishItem w) async {
    final money = Get.find<MoneyController>();
    final wallets = money.wallets;
    var walletId = wallets.isEmpty ? null : wallets.first.id;
    var record = wallets.isNotEmpty;
    final paidCtrl = TextEditingController(text: CurrencyHelper.input(w.total));

    final go = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Got it!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: paidCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'What you paid',
                  prefixText: '${CurrencyHelper.symbol} ',
                ),
              ),
              if (wallets.isNotEmpty) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: record,
                  onChanged: (v) => setLocal(() => record = v),
                  title: const Text('Record as an expense'),
                  subtitle: const Text('Shows up in Finance as Shopping'),
                ),
                if (record)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final wal in wallets)
                        ChoiceChip(
                          label: Text(wal.name),
                          selected: walletId == wal.id,
                          onSelected: (_) => setLocal(() => walletId = wal.id),
                        ),
                    ],
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(d).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(d).pop(true),
              style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
    final paid = CurrencyHelper.parse(paidCtrl.text);
    paidCtrl.dispose();
    if (go != true) return;
    final ok = await _c.markBought(w, paid: paid, walletId: record ? walletId : null);
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete(WishItem w) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Remove this wish?'),
        content: const Text('Its photos and videos are deleted from this phone too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(d).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await _c.delete(w.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final w = _c.byId(widget.wishId);
      if (w == null) {
        return const Scaffold(body: Center(child: Text('This wish is gone.')));
      }
      final color = tierColor(w.tier);
      final spendable = _c.spendableNow;
      final canAfford = w.total > 0 && w.remaining <= spendable;

      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: w.media.isEmpty ? 120 : 340,
              backgroundColor: theme.scaffoldBackgroundColor,
              actions: [
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => showWishEditor(context, edit: w),
                  icon: const Icon(Icons.edit_rounded),
                ),
                IconButton(
                  tooltip: 'Remove',
                  onPressed: () => _delete(w),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: w.media.isEmpty
                    ? Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              color.withValues(alpha: 0.3),
                              color.withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Icon(Icons.card_giftcard_rounded, size: 64, color: color),
                      )
                    : Stack(
                        children: [
                          PageView.builder(
                            controller: _page,
                            itemCount: w.media.length,
                            onPageChanged: (i) => setState(() => _pageIndex = i),
                            itemBuilder: (_, i) {
                              final m = w.media[i];
                              return m.isVideo
                                  ? ColoredBox(
                                      color: Colors.black,
                                      child: WishVideoPlayer(path: _c.pathOf(m)),
                                    )
                                  : GestureDetector(
                                      onTap: () => _showFull(m),
                                      child: WishThumb(
                                        path: _c.pathOf(m),
                                        media: m,
                                        size: 1000,
                                        radius: 0,
                                      ),
                                    );
                            },
                          ),
                          if (w.media.length > 1)
                            Positioned(
                              bottom: 12,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (var i = 0; i < w.media.length; i++)
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      margin: const EdgeInsets.symmetric(horizontal: 3),
                                      width: i == _pageIndex ? 18 : 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: i == _pageIndex ? 1 : 0.55,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.massive,
              ),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          w.tier.label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (w.isBought)
                        const Chip(
                          avatar: Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: AppColors.success,
                          ),
                          label: Text('Bought'),
                        )
                      else
                        Text(
                          'Wished ${w.ageDays == 0 ? 'today' : '${w.ageDays} days ago'}',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    w.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (w.total > 0) ...[
                    const SizedBox(height: 4),
                    if (w.hasParts)
                      Text(
                        'Total of ${w.childCount} part${w.childCount == 1 ? '' : 's'}${w.price > 0 ? ' + ${CurrencyHelper.formatShort(w.price)} base' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                    Text(
                      CurrencyHelper.format(
                        w.isBought ? (w.pricePaid ?? w.total) : w.total,
                      ),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  if (!w.isBought && w.total > 0) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _SavedCard(
                      wish: w,
                      canAfford: canAfford,
                      spendable: spendable,
                      onAdd: () => _addSaved(w),
                    ),
                  ],
                  if (w.targetDate != null && !w.isBought) ...[
                    const SizedBox(height: AppSpacing.md),
                    _InfoRow(
                      icon: Icons.event_rounded,
                      text:
                          'Target: ${DateFormat('d MMM yyyy').format(w.targetDate!)}${_perDay(w)}',
                    ),
                  ],
                  if (w.link.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    InkWell(
                      onTap: () => _openLink(w.link),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.link_rounded, color: theme.colorScheme.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                w.link,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(Icons.open_in_new_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (!w.isBought) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _PartsSection(wish: w),
                  ],
                  if (w.note.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(w.note, style: theme.textTheme.bodyLarge),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  if (w.isBought)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await _c.restore(w);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.undo_rounded),
                      label: const Text('Move back to wishlist'),
                    )
                  else ...[
                    FilledButton.icon(
                      onPressed: () => _buy(w),
                      icon: const Icon(Icons.shopping_bag_rounded),
                      label: const Text('I bought it'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await _c.moveToTop(w);
                        Get.snackbar('Priority', '${w.title} is now your #1 wish.');
                      },
                      icon: const Icon(Icons.vertical_align_top_rounded),
                      label: const Text('Make it my top priority'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  String _perDay(WishItem w) {
    final t = w.targetDate;
    if (t == null || w.remaining <= 0) return '';
    final days = t.difference(DateTime.now()).inDays + 1;
    if (days <= 0) return '';
    return '  •  ${CurrencyHelper.formatRounded(w.remaining / days)} a day';
  }

  void _showFull(WishMedia m) {
    showDialog<void>(
      context: context,
      builder: (d) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: WishThumb(
                  path: _c.pathOf(m),
                  media: m,
                  size: 2000,
                  radius: 0,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            SafeArea(
              child: IconButton(
                onPressed: () => Navigator.of(d).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({
    required this.wish,
    required this.canAfford,
    required this.spendable,
    required this.onAdd,
  });

  final WishItem wish;
  final bool canAfford;
  final double spendable;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${CurrencyHelper.formatShort(wish.saved)} of ${CurrencyHelper.formatShort(wish.total)} saved',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text('${(wish.progress * 100).round()}%'),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: wish.progress),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) =>
                  LinearProgressIndicator(value: v, minHeight: 10),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  canAfford
                      ? 'You can afford this right now.'
                      : 'Free money right now: ${CurrencyHelper.formatShort(spendable)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: canAfford ? AppColors.success : null,
                    fontWeight: canAfford ? FontWeight.w700 : null,
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Set aside'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


/// The parts / options inside a wish (a PC's components, a watch's straps),
/// each with its own price and a tick that decides whether it counts.
class _PartsSection extends StatelessWidget {
  const _PartsSection({required this.wish});

  final WishItem wish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = Get.find<WishlistController>();
    return Obx(() {
      final parts = c.partsOf(wish.id);
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_tree_rounded, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Parts & options',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showWishEditor(context, parentId: wish.id),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add part'),
                ),
              ],
            ),
            if (parts.isEmpty)
              Text(
                'Break a big wish into pieces, e.g. a PC into CPU, GPU and case, or a watch into straps. Untick a part to leave it out of the total.',
                style: theme.textTheme.bodySmall,
              )
            else
              for (final part in parts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Checkbox(
                    value: part.included,
                    onChanged: (v) => c.updateItem(part.copyWith(included: v ?? true)),
                  ),
                  title: Text(
                    part.title,
                    style: TextStyle(
                      decoration: part.included ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: part.hasParts ? Text('${part.childCount} sub-parts') : null,
                  trailing: Text(
                    part.total > 0 ? CurrencyHelper.formatShort(part.total) : '—',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WishDetailScreen(wishId: part.id),
                    ),
                  ),
                ),
          ],
        ),
      );
    });
  }
}
