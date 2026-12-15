import 'package:flutter/material.dart';

import '../models/event.dart';

/// Colours for each event category: a bold three-colour gradient for cards
/// and headers, and an accent colour for tags, chips and text on top.
/// Light and dark mode each get their own version.
class CategoryStyle {
  final List<Color> gradient;

  /// Text and outline colour that reads well on [gradient] and on the page.
  final Color accent;

  /// Text colour for the date / place line on the gradient.
  final Color onGradientSecondary;

  const CategoryStyle({
    required this.gradient,
    required this.accent,
    required this.onGradientSecondary,
  });

  LinearGradient get linearGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradient,
  );

  static CategoryStyle of(EventCategory category, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (category) {
      // orange -> light red -> light pink
      case EventCategory.sports:
        return dark
            ? const CategoryStyle(
                gradient: [
                  Color(0xFF8A3A12),
                  Color(0xFF8C2E3A),
                  Color(0xFF6E2A48),
                ],
                accent: Color(0xFFFFB287),
                onGradientSecondary: Color(0xFFFFD9C4),
              )
            : const CategoryStyle(
                gradient: [
                  Color(0xFFFF9A4D),
                  Color(0xFFFF6F6F),
                  Color(0xFFFFA8C2),
                ],
                accent: Color(0xFFB2430F),
                onGradientSecondary: Color(0xFF5E2410),
              );
      // blue -> lilac -> light pink
      case EventCategory.study:
        return dark
            ? const CategoryStyle(
                gradient: [
                  Color(0xFF1F4E8C),
                  Color(0xFF4B3A8C),
                  Color(0xFF6E2A5C),
                ],
                accent: Color(0xFF9CC4F5),
                onGradientSecondary: Color(0xFFD6E4FA),
              )
            : const CategoryStyle(
                gradient: [
                  Color(0xFF5B9BF0),
                  Color(0xFFA48BF0),
                  Color(0xFFFFA8C2),
                ],
                accent: Color(0xFF1E5AA8),
                onGradientSecondary: Color(0xFF1F3060),
              );
      // yellow -> orange -> light red
      case EventCategory.social:
        return dark
            ? const CategoryStyle(
                gradient: [
                  Color(0xFF8A6A0E),
                  Color(0xFF8E4A14),
                  Color(0xFF8C2E2E),
                ],
                accent: Color(0xFFFFD866),
                onGradientSecondary: Color(0xFFFFE9B0),
              )
            : const CategoryStyle(
                gradient: [
                  Color(0xFFFFD43B),
                  Color(0xFFFFA24D),
                  Color(0xFFFF7A6E),
                ],
                accent: Color(0xFF8A5A00),
                onGradientSecondary: Color(0xFF5C3A00),
              );
      // green -> mint -> light blue
      case EventCategory.other:
        return dark
            ? const CategoryStyle(
                gradient: [
                  Color(0xFF2E6B2A),
                  Color(0xFF1F6B57),
                  Color(0xFF24527E),
                ],
                accent: Color(0xFFA8E08F),
                onGradientSecondary: Color(0xFFD5F0C8),
              )
            : const CategoryStyle(
                gradient: [
                  Color(0xFF8BD46A),
                  Color(0xFF5CCFA3),
                  Color(0xFF8EC3FF),
                ],
                accent: Color(0xFF2F6B1F),
                onGradientSecondary: Color(0xFF1E4A2A),
              );
    }
  }
}

extension EventCategoryStyle on EventCategory {
  CategoryStyle styleFor(BuildContext context) =>
      CategoryStyle.of(this, Theme.of(context).brightness);
}
