import 'package:flutter/material.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';
import 'package:opennutritracker/features/program/domain/meal_plan_generator.dart';
import 'package:opennutritracker/features/program/presentation/program_style.dart';

void showMealSheet(
    BuildContext context, PlannedBuiltInMeal m, Set<KitchenTool> tools) {
  final meal = m.meal;
  final method = meal.methodFor(tools);
  final color = ProgramStyle.slotColor(m.slot);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Row(
              children: [
                IconBadge(
                    icon: ProgramStyle.slotIcon(m.slot), color: color, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ProgramStyle.slotLabel(m.slot).toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1)),
                      Text(meal.name,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                InfoPill(
                    icon: Icons.restaurant_rounded,
                    text: ProgramStyle.servings(m.servings),
                    color: color),
                InfoPill(
                    icon: Icons.timer_outlined,
                    text: '${meal.minutes} dk',
                    color: theme.colorScheme.onSurfaceVariant),
                InfoPill(
                    icon: method == null || method.isEmpty
                        ? Icons.no_food_outlined
                        : method.first.icon,
                    text: method == null || method.isEmpty
                        ? 'Pişirmesiz'
                        : method.map((t) => t.label).join(' + '),
                    color: const Color(0xFF0EA5E9)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _nutrient(context, '${m.kcal.round()}', 'kcal',
                    const Color(0xFFEF4444)),
                _nutrient(context, '${m.proteinG.round()} g', 'Protein',
                    const Color(0xFF3B82F6)),
                _nutrient(context, '${m.carbsG.round()} g', 'Karb.',
                    const Color(0xFFF59E0B)),
                _nutrient(
                    context, '${m.fatG.round()} g', 'Yağ', const Color(0xFFEC4899)),
              ],
            ),
            const SizedBox(height: 20),
            Text('Malzemeler (1 porsiyon)',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final i in meal.ingredients)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 18, color: color),
                    const SizedBox(width: 8),
                    Expanded(child: Text(i)),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text('Yapılışı',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (var i = 0; i < meal.steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle),
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(meal.steps[i])),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}

Widget _nutrient(
    BuildContext context, String value, String label, Color color) {
  final theme = Theme.of(context);
  return Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(value,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    ),
  );
}
