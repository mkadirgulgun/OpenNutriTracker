import 'package:flutter/material.dart';
import 'package:opennutritracker/features/program/domain/workout_plan_generator.dart';
import 'package:opennutritracker/features/program/presentation/program_style.dart';
import 'package:url_launcher/url_launcher.dart';

void showExerciseSheet(BuildContext context, PlannedExercise e) {
  final color = ProgramStyle.groupColor(e.exercise.group);
  final youtubeTr = Uri.https('www.youtube.com', '/results', {
    'search_query': '${e.name} nasıl yapılır',
  });
  final youtubeEn = Uri.https('www.youtube.com', '/results', {
    'search_query': '${e.exercise.englishName} proper form',
  });
  final pictures = Uri.https('www.google.com', '/search', {
    'tbm': 'isch',
    'q': '${e.exercise.englishName} exercise form',
  });
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(
                      icon: ProgramStyle.groupIcon(e.exercise.group),
                      color: color,
                      size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(e.name,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _box(context, '${e.sets}', 'set', color),
                  _box(context, e.dose.replaceAll(' tekrar', ''),
                      e.exercise.timed ? 'süre' : 'tekrar', color),
                  _box(context, '${e.restSeconds} sn', 'mola', color),
                ],
              ),
              const SizedBox(height: 16),
              Text('Nasıl yapılır?',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(e.exercise.howTo, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 20),
              Semantics(
                identifier: 'exercise-youtube-tr',
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text("YouTube'da izle (Türkçe)"),
                  onPressed: () => _open(context, youtubeTr),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.smart_display_outlined),
                      label: const Text('İngilizce video'),
                      onPressed: () => _open(context, youtubeEn),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('Resimli'),
                      onPressed: () => _open(context, pictures),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _box(BuildContext context, String value, String label, Color color) {
  final theme = Theme.of(context);
  return Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800, color: color)),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    ),
  );
}

Future<void> _open(BuildContext context, Uri uri) async {
  bool ok;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bağlantı açılamadı.')),
    );
  }
}
