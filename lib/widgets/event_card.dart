import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_theme.dart';
import '../theme/category_style.dart';
import '../utils/date_format.dart';

/// Event card shown in the feed: a gradient box in the category's colours
/// with the category tag, title, time | place, joined / capacity and a
/// FULL badge. Same look wherever it appears.
class EventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;

  const EventCard({super.key, required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = event.category.styleFor(context);
    final text = Theme.of(context).textTheme;

    return EventGradientBox(
      category: event.category,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              CategoryTag(category: event.category, onGradient: true),
              if (event.isFull) const FullBadge(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            event.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleLarge?.copyWith(height: 1.15),
          ),
          const SizedBox(height: 6),
          Text(
            '${DateFormatter.card(event.dateTime)}  ·  ${event.location}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(
              color: style.onGradientSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            event.capacityLabel,
            style: text.bodyMedium?.copyWith(
              color: style.onGradientSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded box filled with the category's gradient. Used by the feed card,
/// the My Events cards and the top of Event Detail.
class EventGradientBox extends StatelessWidget {
  final EventCategory category;
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsetsGeometry padding;

  const EventGradientBox({
    super.key,
    required this.category,
    required this.child,
    this.onTap,
    this.radius = 24,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final style = category.styleFor(context);
    return Material(
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(gradient: style.linearGradient),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Category pill in the category's colour. On a gradient it gets a light,
/// see-through background so it stands out from the colours behind it.
class CategoryTag extends StatelessWidget {
  final EventCategory category;
  final bool onGradient;

  const CategoryTag({
    super.key,
    required this.category,
    this.onGradient = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = category.styleFor(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = onGradient
        ? (dark
              ? Colors.black.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.8))
        : style.gradient.first.withValues(alpha: dark ? 0.35 : 0.25);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        category.label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: style.accent, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// "FULL" pill in light red.
class FullBadge extends StatelessWidget {
  const FullBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD6D3),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'FULL',
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: AppColors.error, fontWeight: FontWeight.w700),
      ),
    );
  }
}
