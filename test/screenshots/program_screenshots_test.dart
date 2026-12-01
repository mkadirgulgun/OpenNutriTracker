// Renders the Program tab with real fonts into PNGs for visual review.
// Run with: flutter test --update-goldens test/screenshots
// (Not part of the regular test run: goldens are regenerated each time.)
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_gender_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_pal_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/program/presentation/program_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _User extends Fake implements GetUserUsecase {
  @override
  Future<UserEntity> getUserData() async => UserEntity(
        birthday: DateTime(1992, 3, 10),
        heightCM: 178,
        weightKG: 91.2,
        gender: UserGenderEntity.male,
        goal: UserWeightGoalEntity.loseWeight,
        pal: UserPALEntity.lowActive,
      );
}

class _Config extends Fake implements GetConfigUsecase {
  @override
  Future<ConfigEntity> getConfig() async =>
      const ConfigEntity(true, true, false, AppThemeEntity.system);
}

class _Macros extends Fake implements GetMacroGoalUsecase {
  @override
  Future<double> getCarbsGoal(double kcal) async => kcal * 0.45 / 4;
  @override
  Future<double> getFatsGoal(double kcal) async => kcal * 0.3 / 9;
  @override
  Future<double> getProteinsGoal(double kcal) async => kcal * 0.25 / 4;
}

class _Weights extends Fake implements GetWeightLogUsecase {
  @override
  Future<List<WeightLogEntity>> getAllEntries() async {
    final now = DateTime.now();
    return [
      for (final (d, kg) in [(21, 93.4), (14, 92.6), (7, 92.1), (2, 91.5)])
        WeightLogEntity(
            date: now.subtract(Duration(days: d)), weightKg: kg),
    ];
  }
}

/// The app theme uses Nunito (bundled in fonts/); load it so screenshots
/// show real text instead of the test font's boxes.
Future<void> _loadFonts() async {
  final nunito = FontLoader('Nunito')
    ..addFont(Future.value(
        ByteData.sublistView(File('fonts/Nunito.ttf').readAsBytesSync())));
  await nunito.load();
  final root = Platform.environment['FLUTTER_ROOT'];
  final dir = root == null
      ? null
      : Directory('$root/bin/cache/artifacts/material_fonts');
  if (dir != null && dir.existsSync()) {
    final roboto = FontLoader('Roboto');
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name.startsWith('Roboto-') && name.endsWith('.ttf')) {
        roboto.addFont(
            Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
    }
    await roboto.load();
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  setUp(() async {
    await locator.reset();
    locator.registerSingleton<GetUserUsecase>(_User());
    locator.registerSingleton<GetConfigUsecase>(_Config());
    locator.registerSingleton<GetMacroGoalUsecase>(_Macros());
    locator.registerSingleton<GetWeightLogUsecase>(_Weights());
    final start = DateTime.now().subtract(const Duration(days: 28));
    SharedPreferences.setMockInitialValues({
      'program_configured': true,
      'program_tools': ['stove', 'oven', 'airfryer'],
      'program_vegetarian': false,
      'program_place': 'homeNoEquipment',
      'program_level': 'beginner',
      'program_days': 3,
      'program_seed': 0,
      'program_targetKg': 82.0,
      'program_startKg': 94.0,
      'program_startDate': start.millisecondsSinceEpoch,
    });
  });

  for (final dark in [false, true]) {
    testWidgets('program tab screenshots (${dark ? 'dark' : 'light'})',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(dark ? AppPalette.dark : AppPalette.light),
        home: Scaffold(
          appBar: AppBar(title: const Text('Programım')),
          body: const ProgramPage(),
        ),
      ));
      await tester.pumpAndSettle();
      final suffix = dark ? '_dark' : '';
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('out/1_menu$suffix.png'));

      await tester.tap(find.text('Antrenman'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('out/2_workout$suffix.png'));

      await tester.tap(find.text('İlerleme'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('out/3_progress$suffix.png'));

      await tester.tap(find.text('Ayarla'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('out/5_setup$suffix.png'));
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).last, const Offset(0, -700));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('out/4_progress_scrolled$suffix.png'));
    });
  }
}
