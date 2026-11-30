import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Entry point to the diet plan from the home page, so suggestions are one
/// tap away instead of hidden behind the Recipes screen's app bar.
class DietPlanHomeCard extends StatelessWidget {
  final VoidCallback? onReturn;

  const DietPlanHomeCard({super.key, this.onReturn});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing4,
      ),
      child: Semantics(
        identifier: 'home-diet-plan-card',
        child: Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: Icon(
              Icons.restaurant_menu_rounded,
              color: theme.colorScheme.primary,
            ),
            title: Text(s.dietPlanHomeCardTitle),
            subtitle: Text(s.dietPlanHomeCardSubtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              await Navigator.of(
                context,
              ).pushNamed(NavigationOptions.dietPlanRoute);
              onReturn?.call();
            },
          ),
        ),
      ),
    );
  }
}
