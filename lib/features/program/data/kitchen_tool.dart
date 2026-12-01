import 'package:flutter/material.dart';

/// Kitchen equipment the user can say they have. Built-in meals declare the
/// tool combinations they can be cooked with; only meals whose combination
/// the user owns are offered.
enum KitchenTool {
  stove('Ocak', Icons.local_fire_department_outlined),
  oven('Fırın', Icons.kitchen_outlined),
  airfryer('Airfryer', Icons.air),
  microwave('Mikrodalga', Icons.microwave_outlined),
  kettle('Su ısıtıcı / kettle', Icons.coffee_maker_outlined),
  toaster('Tost makinesi', Icons.breakfast_dining_outlined),
  blender('Blender', Icons.blender_outlined);

  final String label;
  final IconData icon;
  const KitchenTool(this.label, this.icon);
}
