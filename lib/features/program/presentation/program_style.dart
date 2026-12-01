import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/program/data/exercise_library.dart';

/// Colours, small widgets and Turkish formatting shared by the Program
/// screens.
class ProgramStyle {
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF059669), Color(0xFF0EA5E9)],
  );

  static Color slotColor(IntakeTypeEntity t) => switch (t) {
        IntakeTypeEntity.breakfast => const Color(0xFFF59E0B),
        IntakeTypeEntity.lunch => const Color(0xFF10B981),
        IntakeTypeEntity.dinner => const Color(0xFF6366F1),
        IntakeTypeEntity.snack => const Color(0xFFEC4899),
      };

  static IconData slotIcon(IntakeTypeEntity t) => switch (t) {
        IntakeTypeEntity.breakfast => Icons.free_breakfast_rounded,
        IntakeTypeEntity.lunch => Icons.lunch_dining_rounded,
        IntakeTypeEntity.dinner => Icons.dinner_dining_rounded,
        IntakeTypeEntity.snack => Icons.cookie_rounded,
      };

  static String slotLabel(IntakeTypeEntity t) => switch (t) {
        IntakeTypeEntity.breakfast => 'Kahvaltı',
        IntakeTypeEntity.lunch => 'Öğle',
        IntakeTypeEntity.dinner => 'Akşam',
        IntakeTypeEntity.snack => 'Ara öğün',
      };

  static Color groupColor(MuscleGroup g) => switch (g) {
        MuscleGroup.legs => const Color(0xFFF97316),
        MuscleGroup.push => const Color(0xFF3B82F6),
        MuscleGroup.pull => const Color(0xFF14B8A6),
        MuscleGroup.core => const Color(0xFF8B5CF6),
        MuscleGroup.cardio => const Color(0xFFEF4444),
      };

  static IconData groupIcon(MuscleGroup g) => switch (g) {
        MuscleGroup.legs => Icons.directions_walk_rounded,
        MuscleGroup.push => Icons.fitness_center_rounded,
        MuscleGroup.pull => Icons.rowing_rounded,
        MuscleGroup.core => Icons.self_improvement_rounded,
        MuscleGroup.cardio => Icons.favorite_rounded,
      };

  static const dayShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const dayLong = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  static const months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static String date(DateTime d) => '${d.day} ${months[d.month - 1]} ${d.year}';
  static String shortDate(DateTime d) =>
      '${d.day} ${months[d.month - 1].substring(0, 3)}';
  static String kg(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  static String kcal(double v) {
    final n = v.round().toString();
    return n.length > 3
        ? '${n.substring(0, n.length - 3)}.${n.substring(n.length - 3)}'
        : n;
  }

  static String servings(double s) {
    if (s == 1) return '1 porsiyon';
    var t = s.toStringAsFixed(2);
    t = t.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    return '${t.replaceAll('.', ',')} porsiyon';
  }
}

/// Small rounded label with an optional icon.
class InfoPill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color color;

  const InfoPill({super.key, this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

/// Coloured round icon badge.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

/// Rounded surface card used across the Program screens.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? accent;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: accent == null
              ? null
              : BoxDecoration(
                  border: Border(left: BorderSide(color: accent!, width: 5)),
                ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
