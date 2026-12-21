import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../common/widgets/app_global_header.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/currency_helper.dart';
import '../controllers/wishlist_controller.dart';
import '../models/wish_item.dart';
import 'wish_detail_screen.dart';
import 'wish_editor.dart';
import 'wish_media_widgets.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<WishlistController>()
        ? Get.find<WishlistController>()
        : Get.put(WishlistController());
    return Scaffold(
      appBar: const AppGlobalHeader(title: 'Wishlist'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showWishEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Wish'),
      ),
      body: Obx(() {
        final list = c.visible;
        final canReorder = !c.showBought.value && c.query.value.trim().isEmpty;
        final header = _Header(controller: c);
        final bottom = MediaQuery.of(context).padding.bottom + 90;

        if (list.isEmpty) {
          return ListView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, bottom),
            children: [
              header,
              const SizedBox(height: 32),
              _Empty(bought: c.showBought.value, searching: c.query.value.isNotEmpty),
            ],
          );
        }

        if (!canReorder) {
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(20, 4, 20, bottom),
            itemCount: list.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => i == 0
                ? header
                : _WishCard(wish: list[i - 1], rank: null, controller: c),
          );
        }

        return ReorderableListView.builder(
          padding: EdgeInsets.fromLTRB(20, 4, 20, bottom),
          header: Padding(padding: const EdgeInsets.only(bottom: 4), child: header),
          buildDefaultDragHandles: false,
          itemCount: list.length,
          onReorderStart: (_) => HapticFeedback.mediumImpact(),
          onReorder: c.reorder,
          proxyDecorator: (child, index, animation) => AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final t = Curves.easeOut.transform(animation.value);
              return Transform.scale(
                scale: 1 + 0.03 * t,
                child: Material(
                  color: Colors.transparent,
                  elevation: 12 * t,
                  shadowColor: Colors.black38,
                  borderRadius: BorderRadius.circular(26),
                  child: child,
                ),
              );
            },
          ),
          itemBuilder: (context, i) => Padding(
            key: ValueKey(list[i].id),
            padding: const EdgeInsets.only(bottom: 12),
            child: _WishCard(wish: list[i], rank: i + 1, controller: c, index: i),
          ),
        );
      }),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final WishlistController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = controller;
    final active = c.active;
    final affordable = c.affordableNow;
    final overall = c.totalWanted <= 0 ? 0.0 : (c.totalSaved / c.totalWanted).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF059669), Color(0xFF22C57E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF059669).withValues(alpha: 0.3),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${active.length} ${active.length == 1 ? 'wish' : 'wishes'} waiting',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                CurrencyHelper.formatShort(c.totalWanted),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: overall),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${CurrencyHelper.formatShort(c.totalSaved)} set aside  •  ${CurrencyHelper.formatShort(c.totalRemaining)} to go',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        if (affordable.isNotEmpty && !c.showBought.value) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.celebration_rounded, color: AppColors.success),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    affordable.length == 1
                        ? 'You could buy "${affordable.first.title}" with the money you have free now.'
                        : 'You could buy ${affordable.length} of your top wishes with the money you have free now.',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(value: false, label: Text('Wishes'), icon: Icon(Icons.favorite_rounded)),
                  ButtonSegment(
                    value: true,
                    label: Text('Bought (${c.bought.length})'),
                    icon: const Icon(Icons.check_circle_rounded),
                  ),
                ],
                selected: {c.showBought.value},
                onSelectionChanged: (s) => c.showBought.value = s.first,
              ),
            ),
          ],
        ),
        if (c.items.length > 4) ...[
          const SizedBox(height: 10),
          TextField(
            onChanged: (v) => c.query.value = v,
            decoration: const InputDecoration(
              hintText: 'Search wishes',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ],
        if (!c.showBought.value && active.length > 1 && c.query.value.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10, left: 4),
            child: Row(
              children: [
                Icon(Icons.drag_indicator_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Hold and drag to change priority. #1 is what you want most.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _WishCard extends StatelessWidget {
  const _WishCard({
    required this.wish,
    required this.rank,
    required this.controller,
    this.index,
  });

  final WishItem wish;
  final int? rank;
  final WishlistController controller;
  final int? index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tierColor(wish.tier);
    final firstMedia = wish.media.isEmpty ? null : wish.media.first;
    final top = rank == 1;

    return Material(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(26),
      elevation: top ? 4 : 1,
      shadowColor: color.withValues(alpha: 0.25),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => WishDetailScreen(wishId: wish.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  WishThumb(
                    path: firstMedia == null ? '' : controller.pathOf(firstMedia),
                    media: firstMedia,
                    size: 76,
                  ),
                  if (rank != null)
                    Positioned(
                      left: -6,
                      top: -6,
                      child: Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: top ? const Color(0xFFFFB020) : theme.colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.cardTheme.color ?? Colors.white, width: 2),
                        ),
                        child: Text(
                          '$rank',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (wish.media.length > 1)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '+${wish.media.length - 1}',
                          style: const TextStyle(color: Colors.white, fontSize: 10),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wish.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (wish.total > 0)
                          Text(
                            CurrencyHelper.formatShort(wish.isBought ? (wish.pricePaid ?? wish.total) : wish.total),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        if (wish.total > 0) const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            wish.tier.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (wish.hasParts) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.account_tree_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
                          Text(' ${wish.childCount}', style: theme.textTheme.labelSmall),
                        ],
                        if (wish.link.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.link_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
                        ],
                      ],
                    ),
                    if (!wish.isBought && wish.total > 0) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(value: wish.progress, minHeight: 6),
                      ),
                    ],
                  ],
                ),
              ),
              if (index != null)
                ReorderableDragStartListener(
                  index: index!,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.bought, required this.searching});

  final bool bought;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(
          bought ? Icons.shopping_bag_outlined : Icons.auto_awesome_rounded,
          size: 64,
          color: theme.colorScheme.primary.withValues(alpha: 0.6),
        ),
        const SizedBox(height: 12),
        Text(
          searching
              ? 'No wish matches that.'
              : (bought ? 'Nothing bought yet' : 'What are you wishing for?'),
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          searching
              ? 'Try another word.'
              : (bought
                    ? 'Wishes you mark as bought are kept here.'
                    : 'Add a photo, a video or a product link, then drag wishes to rank them. Set money aside until you can afford them.'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
