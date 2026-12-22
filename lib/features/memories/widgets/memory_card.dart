import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/services/memory_category_service.dart';
import '../../../data/services/memory_media_service.dart';
import '../models/memory_item.dart';

/// Photo-centric memory card: cover image with a dark scrim, title and date
/// at the bottom, a favorite heart and a category chip. Falls back to a
/// category-tinted panel when the memory has no photo.
class MemoryCard extends StatelessWidget {
  const MemoryCard({
    super.key,
    required this.item,
    required this.onTap,
    this.height = 184,
  });

  final MemoryItem item;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cover = item.media.firstOrNull;
    final showPhoto =
        cover != null && !cover.isVideo && !kIsWeb;
    final tint = MemoryCategoryService.color(item.category);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (showPhoto)
                Image.file(
                  File(MemoryMediaService.pathOf(cover)),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallback(tint),
                )
              else
                _fallback(tint),
              // Scrim for text legibility.
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.05),
                      Colors.black.withValues(alpha: 0.62),
                    ],
                    stops: const [0.35, 0.6, 1],
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: _chip(context),
              ),
              if (item.favorite)
                const Positioned(
                  top: 12,
                  right: 12,
                  child: Icon(Icons.favorite_rounded,
                      color: Colors.white, size: 22),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          DateFormat('d MMM yyyy').format(item.moment),
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5),
                        ),
                        if (item.place.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.place_rounded,
                              color: Colors.white70, size: 13),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              item.place,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12.5),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallback(Color tint) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint.withValues(alpha: 0.85), tint.withValues(alpha: 0.55)],
        ),
      ),
      child: Center(
        child: Icon(MemoryCategoryService.icon(item.category),
            size: 54, color: Colors.white.withValues(alpha: 0.5)),
      ),
    );
  }

  Widget _chip(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(MemoryCategoryService.icon(item.category),
              color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(MemoryCategoryService.label(item.category),
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}
