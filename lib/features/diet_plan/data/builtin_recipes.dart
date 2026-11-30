import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';

/// A library of everyday Turkish recipes shipped with the app, so the diet
/// planner has something to suggest from the first launch instead of
/// waiting for the user to build recipes by hand.
///
/// Every recipe is defined by its ingredients in grams; the per-100 g
/// nutrition is aggregated by the same [ComputeRecipeNutritionUseCase] the
/// recipe builder uses, so a built-in recipe saved to "My recipes" behaves
/// exactly like one the user made. Ingredient values are per 100 g of the
/// ingredient as weighed (raw unless the name says otherwise), rounded from
/// USDA FoodData Central / TürKomp averages.
///
/// Water that a grain or pulse absorbs while cooking is listed as an
/// ingredient, so the recipe's total weight is close to the cooked dish and
/// a portion weighed on the plate matches the logged grams.
class BuiltinRecipes {
  BuiltinRecipes._();

  static const String idPrefix = 'builtin-';

  static bool isBuiltin(String id) => id.startsWith(idPrefix);

  static List<RecipeEntity>? _cache;

  /// All built-in recipes, built once and cached.
  static List<RecipeEntity> all() => _cache ??= _defs.map(_build).toList();

  static RecipeEntity? byId(String id) {
    for (final r in all()) {
      if (r.id == id) return r;
    }
    return null;
  }

  static RecipeEntity _build(_RecipeDef def) {
    final created = DateTime(2026, 1, 1);
    final ingredients = [
      for (final (key, grams) in def.ingredients)
        RecipeIngredientEntity(
          snapshotMeal: _ingredientMeal(key),
          amount: grams,
          unit: 'g',
          convertedAmountG: grams,
        ),
    ];
    final nutrition = ComputeRecipeNutritionUseCase().compute(ingredients);
    final steps = [
      for (var i = 0; i < def.steps.length; i++) '${i + 1}. ${def.steps[i]}',
    ].join('\n');
    return RecipeEntity(
      id: '$idPrefix${def.id}',
      name: def.name,
      description: steps,
      ingredients: ingredients,
      totalWeightG: nutrition.totalWeightG,
      aggregatedNutrimentsPer100: nutrition.perHundredG,
      createdAt: created,
      updatedAt: created,
      servingsCount: def.servings,
      tags: def.tags,
    );
  }

  static MealEntity _ingredientMeal(String key) {
    final f = _foods[key];
    if (f == null) {
      throw ArgumentError('Unknown built-in ingredient: $key');
    }
    return MealEntity(
      code: '${idPrefix}food-$key',
      name: f.name,
      url: null,
      mealQuantity: '100',
      mealUnit: 'g',
      servingQuantity: null,
      servingUnit: 'g',
      servingSize: null,
      nutriments: MealNutrimentsEntity(
        energyKcal100: f.kcal,
        carbohydrates100: f.carbs,
        fat100: f.fat,
        proteins100: f.protein,
        sugars100: null,
        saturatedFat100: null,
        fiber100: f.fiber,
      ),
      source: MealSourceEntity.custom,
    );
  }

  /// Ingredient keys used by [_defs]; exposed for tests.
  static Iterable<String> get ingredientKeys => _foods.keys;
}

class _Food {
  final String name;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double? fiber;

  const _Food(
    this.name,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat, [
    this.fiber,
  ]);
}

class _RecipeDef {
  final String id;
  final String name;
  final int servings;
  final List<String> tags;
  final List<(String, double)> ingredients;
  final List<String> steps;

  const _RecipeDef({
    required this.id,
    required this.name,
    required this.servings,
    required this.tags,
    required this.ingredients,
    required this.steps,
  });
}

// Per 100 g: kcal, protein g, carbs g, fat g, fiber g.
const Map<String, _Food> _foods = {
  'yumurta': _Food('Yumurta', 143, 12.6, 0.7, 9.5, 0),
  'domates': _Food('Domates', 18, 0.9, 3.9, 0.2, 1.2),
  'sivri_biber': _Food('Sivri biber', 20, 0.9, 4.6, 0.2, 1.7),
  'kapya_biber': _Food('Kapya biber', 31, 1.0, 6.0, 0.3, 2.1),
  'sogan': _Food('Kuru soğan', 40, 1.1, 9.3, 0.1, 1.7),
  'sarimsak': _Food('Sarımsak', 149, 6.4, 33.0, 0.5, 2.1),
  'zeytinyagi': _Food('Zeytinyağı', 884, 0, 0, 100, 0),
  'tereyagi': _Food('Tereyağı', 717, 0.9, 0.1, 81, 0),
  'beyaz_peynir': _Food('Beyaz peynir', 260, 15, 3, 21, 0),
  'lor': _Food('Lor peyniri', 98, 11, 3.4, 4.3, 0),
  'kasar': _Food('Kaşar peyniri', 350, 25, 1.5, 27, 0),
  'yulaf': _Food('Yulaf ezmesi', 379, 13.2, 67.7, 6.5, 10),
  'sut': _Food('Süt (yarım yağlı)', 50, 3.4, 4.8, 2.0, 0),
  'yogurt': _Food('Yoğurt', 61, 3.5, 4.7, 3.3, 0),
  'suzme_yogurt': _Food('Süzme yoğurt (az yağlı)', 73, 10, 3.9, 1.9, 0),
  'kefir': _Food('Kefir', 55, 3.3, 4.7, 2.5, 0),
  'muz': _Food('Muz', 89, 1.1, 22.8, 0.3, 2.6),
  'elma': _Food('Elma', 52, 0.3, 13.8, 0.2, 2.4),
  'cilek': _Food('Çilek', 32, 0.7, 7.7, 0.3, 2.0),
  'portakal': _Food('Portakal', 47, 0.9, 11.8, 0.1, 2.4),
  'kuru_kayisi': _Food('Kuru kayısı', 241, 3.4, 62.6, 0.5, 7.3),
  'hurma': _Food('Hurma', 282, 2.5, 75, 0.4, 8),
  'bal': _Food('Bal', 304, 0.3, 82.4, 0, 0.2),
  'ceviz': _Food('Ceviz içi', 654, 15.2, 13.7, 65.2, 6.7),
  'badem': _Food('Badem', 579, 21.2, 21.6, 49.9, 12.5),
  'leblebi': _Food('Leblebi', 370, 21, 58, 6, 15),
  'fistik_ezmesi': _Food('Fıstık ezmesi', 588, 25, 20, 50, 6),
  'tahin': _Food('Tahin', 595, 17, 21, 54, 9.3),
  'tam_bugday_ekmek': _Food('Tam buğday ekmeği', 247, 13, 41, 3.4, 7),
  'zeytin': _Food('Siyah zeytin', 150, 1, 4, 15, 3),
  'salatalik': _Food('Salatalık', 15, 0.7, 3.6, 0.1, 0.5),
  'marul': _Food('Marul', 15, 1.4, 2.9, 0.2, 1.3),
  'maydanoz': _Food('Maydanoz', 36, 3, 6.3, 0.8, 3.3),
  'limon_suyu': _Food('Limon suyu', 22, 0.4, 6.9, 0.2, 0.3),
  'avokado': _Food('Avokado', 160, 2, 8.5, 14.7, 6.7),
  'kirmizi_mercimek': _Food('Kırmızı mercimek (kuru)', 358, 24, 63, 2.2, 10.8),
  'yesil_mercimek': _Food('Yeşil mercimek (kuru)', 352, 24.6, 63.4, 1.1, 10.7),
  'nohut_haslanmis': _Food('Nohut (haşlanmış)', 164, 8.9, 27.4, 2.6, 7.6),
  'fasulye_haslanmis': _Food(
    'Kuru fasulye (haşlanmış)',
    139,
    9.7,
    25.1,
    0.4,
    6.3,
  ),
  'bulgur': _Food('Bulgur (kuru)', 342, 12.3, 75.9, 1.3, 12.5),
  'pirinc': _Food('Pirinç (kuru)', 360, 6.6, 79, 0.6, 1.4),
  'kinoa': _Food('Kinoa (kuru)', 368, 14.1, 64.2, 6.1, 7),
  'tam_bugday_makarna': _Food(
    'Tam buğday makarna (kuru)',
    350,
    13.5,
    72,
    2.5,
    9,
  ),
  'un': _Food('Un', 364, 10.3, 76.3, 1, 2.7),
  'havuc': _Food('Havuç', 41, 0.9, 9.6, 0.2, 2.8),
  'patates': _Food('Patates', 77, 2, 17.5, 0.1, 2.2),
  'ispanak': _Food('Ispanak', 23, 2.9, 3.6, 0.4, 2.2),
  'kabak': _Food('Kabak', 17, 1.2, 3.1, 0.3, 1),
  'patlican': _Food('Patlıcan', 25, 1, 5.9, 0.2, 3),
  'taze_fasulye': _Food('Taze fasulye', 31, 1.8, 7, 0.2, 2.7),
  'brokoli': _Food('Brokoli', 34, 2.8, 6.6, 0.4, 2.6),
  'pirasa': _Food('Pırasa', 61, 1.5, 14, 0.3, 1.8),
  'bezelye': _Food('Bezelye', 77, 5.2, 13.6, 0.4, 4.5),
  'mantar': _Food('Mantar', 22, 3.1, 3.3, 0.3, 1),
  'domates_salcasi': _Food('Domates salçası', 82, 4.3, 18.9, 0.5, 4.1),
  'tavuk_gogsu': _Food('Tavuk göğsü (çiğ)', 120, 22.5, 0, 2.6, 0),
  'tavuk_but': _Food('Tavuk but, derisiz (çiğ)', 119, 19.6, 0, 3.9, 0),
  'kiyma': _Food('Dana kıyma, az yağlı (çiğ)', 176, 20, 0, 10, 0),
  'kusbasi': _Food('Dana kuşbaşı (çiğ)', 150, 21, 0, 7, 0),
  'somon': _Food('Somon (çiğ)', 208, 20, 0, 13, 0),
  'levrek': _Food('Levrek (çiğ)', 97, 18.4, 0, 2, 0),
  'ton_baligi': _Food('Ton balığı (suda, süzülmüş)', 116, 25.5, 0, 0.8, 0),
  'su': _Food('Su', 0, 0, 0, 0, 0),
};

const List<_RecipeDef> _defs = [
  // ---------------------------------------------------------- Kahvaltı
  _RecipeDef(
    id: 'menemen',
    name: 'Menemen',
    servings: 2,
    tags: ['Kahvaltı'],
    ingredients: [
      ('yumurta', 200),
      ('domates', 300),
      ('sivri_biber', 100),
      ('sogan', 50),
      ('zeytinyagi', 15),
    ],
    steps: [
      'Soğanı ve biberleri doğrayıp zeytinyağında 4-5 dakika kavur.',
      'Kabuğunu soyup doğradığın domatesleri ekle, suyunu çekene kadar pişir.',
      'Yumurtaları kır, hafifçe karıştırarak kıvam alana kadar pişir.',
      'Tuz ve pul biberle servis et.',
    ],
  ),
  _RecipeDef(
    id: 'serpme-kahvalti-tabagi',
    name: 'Haşlanmış yumurtalı kahvaltı tabağı',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [
      ('yumurta', 100),
      ('beyaz_peynir', 30),
      ('domates', 100),
      ('salatalik', 100),
      ('zeytin', 20),
      ('tam_bugday_ekmek', 50),
    ],
    steps: [
      'Yumurtaları kaynar suda 8-9 dakika haşla, soğuk suya al ve soy.',
      'Domates ve salatalığı dilimle.',
      'Peynir, zeytin ve ekmekle birlikte tabağa diz.',
    ],
  ),
  _RecipeDef(
    id: 'muzlu-yulaf-lapasi',
    name: 'Muzlu cevizli yulaf lapası',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [('yulaf', 50), ('sut', 200), ('muz', 100), ('ceviz', 10)],
    steps: [
      'Yulafı sütle küçük bir tencereye al, kısık ateşte 4-5 dakika karıştırarak pişir.',
      'Muzun yarısını ezip lapaya karıştır.',
      'Kalan muzu dilimleyip üzerine koy, ceviz ve tarçın serp.',
    ],
  ),
  _RecipeDef(
    id: 'ispanakli-omlet',
    name: 'Ispanaklı peynirli omlet',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [
      ('yumurta', 150),
      ('ispanak', 100),
      ('beyaz_peynir', 20),
      ('zeytinyagi', 5),
    ],
    steps: [
      'Ispanağı yıkayıp doğra, tavada zeytinyağıyla 2 dakika söndür.',
      'Yumurtaları çırpıp ufaladığın peyniri ekle.',
      'Ispanağın üzerine dök, kapağı kapalı kısık ateşte pişir.',
    ],
  ),
  _RecipeDef(
    id: 'lorlu-omlet',
    name: 'Lorlu maydanozlu omlet',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [
      ('yumurta', 100),
      ('lor', 60),
      ('maydanoz', 10),
      ('domates', 80),
      ('tereyagi', 5),
    ],
    steps: [
      'Yumurtaları çırp, lor ve kıyılmış maydanozu ekle.',
      'Tereyağını tavada erit, karışımı dök ve iki tarafını pişir.',
      'Dilimlenmiş domatesle servis et.',
    ],
  ),
  _RecipeDef(
    id: 'cilbir',
    name: 'Çılbır',
    servings: 2,
    tags: ['Kahvaltı'],
    ingredients: [
      ('yumurta', 200),
      ('yogurt', 200),
      ('sarimsak', 5),
      ('tereyagi', 15),
    ],
    steps: [
      'Yoğurdu ezilmiş sarımsakla çırpıp tabaklara yay.',
      'Kaynayan sirkeli suda yumurtaları 3 dakika poşe et.',
      'Yumurtaları yoğurdun üzerine al.',
      'Tereyağını pul biberle kızdırıp üzerine gezdir.',
    ],
  ),
  _RecipeDef(
    id: 'yogurtlu-meyve-kasesi',
    name: 'Süzme yoğurtlu çilekli yulaf kasesi',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [
      ('suzme_yogurt', 200),
      ('cilek', 100),
      ('yulaf', 30),
      ('bal', 10),
      ('badem', 10),
    ],
    steps: [
      'Süzme yoğurdu kaseye al.',
      'Doğranmış çilek, yulaf ve kıyılmış bademi üzerine ekle.',
      'Balı gezdirip servis et.',
    ],
  ),
  _RecipeDef(
    id: 'kasarli-tost',
    name: 'Kaşarlı domatesli tam buğday tost',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [('tam_bugday_ekmek', 70), ('kasar', 30), ('domates', 50)],
    steps: [
      'İki dilim ekmeğin arasına kaşar ve domates dilimlerini koy.',
      'Tost makinesinde ya da tavada kızarana kadar pişir.',
    ],
  ),
  _RecipeDef(
    id: 'avokadolu-yumurtali-tost',
    name: 'Avokadolu yumurtalı tost',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [
      ('tam_bugday_ekmek', 60),
      ('avokado', 60),
      ('yumurta', 50),
      ('domates', 50),
    ],
    steps: [
      'Ekmeği kızart.',
      'Avokadoyu limon ve tuzla ezip ekmeğe sür.',
      'Üzerine domates dilimleri ve haşlanmış ya da poşe yumurta koy.',
    ],
  ),
  _RecipeDef(
    id: 'fistik-ezmeli-muzlu-ekmek',
    name: 'Fıstık ezmeli muzlu ekmek',
    servings: 1,
    tags: ['Kahvaltı'],
    ingredients: [
      ('tam_bugday_ekmek', 60),
      ('fistik_ezmesi', 20),
      ('muz', 100),
    ],
    steps: [
      'Ekmeği kızartıp fıstık ezmesini sür.',
      'Muzu dilimleyip üzerine diz, tarçın serp.',
    ],
  ),

  // ------------------------------------------------------------ Çorba
  _RecipeDef(
    id: 'mercimek-corbasi',
    name: 'Mercimek çorbası',
    servings: 4,
    tags: ['Çorba'],
    ingredients: [
      ('kirmizi_mercimek', 200),
      ('sogan', 100),
      ('havuc', 100),
      ('patates', 100),
      ('zeytinyagi', 20),
      ('su', 1200),
    ],
    steps: [
      'Soğanı zeytinyağında kavur, doğranmış havuç ve patatesi ekle.',
      'Yıkanmış mercimeği ve suyu ilave et, 25-30 dakika pişir.',
      'Blenderdan geçir, tuz, karabiber ve kimyonla tatlandır.',
      'Limonla servis et.',
    ],
  ),
  _RecipeDef(
    id: 'ezogelin-corbasi',
    name: 'Ezogelin çorbası',
    servings: 4,
    tags: ['Çorba'],
    ingredients: [
      ('kirmizi_mercimek', 150),
      ('bulgur', 40),
      ('pirinc', 20),
      ('sogan', 80),
      ('domates_salcasi', 20),
      ('tereyagi', 15),
      ('su', 1200),
    ],
    steps: [
      'Soğanı tereyağında kavur, salçayı ekleyip 1 dakika çevir.',
      'Mercimek, bulgur, pirinç ve suyu ekle.',
      '35-40 dakika ara ara karıştırarak pişir.',
      'Nane ve pul biberle servis et.',
    ],
  ),
  _RecipeDef(
    id: 'yayla-corbasi',
    name: 'Yayla çorbası',
    servings: 4,
    tags: ['Çorba'],
    ingredients: [
      ('yogurt', 400),
      ('pirinc', 60),
      ('yumurta', 50),
      ('un', 15),
      ('tereyagi', 15),
      ('su', 1000),
    ],
    steps: [
      'Pirinci suda 15 dakika haşla.',
      'Yoğurt, yumurta ve unu çırp; sıcak sudan azar azar ekleyerek ılıt.',
      'Karışımı tencereye dök, sürekli karıştırarak kaynat.',
      'Tereyağında naneyi kızdırıp üzerine gezdir.',
    ],
  ),
  _RecipeDef(
    id: 'tavuk-corbasi',
    name: 'Terbiyeli tavuk çorbası',
    servings: 4,
    tags: ['Çorba'],
    ingredients: [
      ('tavuk_gogsu', 300),
      ('havuc', 100),
      ('pirinc', 50),
      ('yumurta', 50),
      ('un', 10),
      ('limon_suyu', 20),
      ('su', 1300),
    ],
    steps: [
      'Tavuğu suda 25 dakika haşla, çıkarıp didikle.',
      'Suya rendelenmiş havuç ve pirinci ekle, 15 dakika pişir.',
      'Yumurta, un ve limonu çırpıp sıcak suyla ılıt, çorbaya ekle.',
      'Tavukları geri ekle, bir taşım kaynat.',
    ],
  ),

  // ------------------------------------------------------- Ana yemek
  _RecipeDef(
    id: 'tavuk-sote',
    name: 'Tavuk sote',
    servings: 3,
    tags: ['Ana yemek'],
    ingredients: [
      ('tavuk_gogsu', 500),
      ('kapya_biber', 150),
      ('sivri_biber', 100),
      ('domates', 200),
      ('sogan', 100),
      ('mantar', 150),
      ('zeytinyagi', 20),
    ],
    steps: [
      'Tavuğu kuşbaşı doğra, yüksek ateşte zeytinyağında suyunu salıp çekene kadar sotele.',
      'Soğan, biber ve mantarı ekleyip 5 dakika çevir.',
      'Domatesi ekle, kapağı kapalı 10 dakika pişir.',
      'Tuz, karabiber ve kekikle servis et.',
    ],
  ),
  _RecipeDef(
    id: 'firin-tavuk-but',
    name: 'Fırında sebzeli tavuk but',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('tavuk_but', 600),
      ('patates', 400),
      ('havuc', 200),
      ('sogan', 100),
      ('zeytinyagi', 25),
    ],
    steps: [
      'Tavukları zeytinyağı, sarımsak, kırmızı biber ve kekikle marine et.',
      'Patates, havuç ve soğanı iri doğrayıp tepsiye yay.',
      'Tavukları üzerine diz, 200°C fırında 45 dakika pişir.',
    ],
  ),
  _RecipeDef(
    id: 'izgara-kofte',
    name: 'Izgara köfte',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('kiyma', 500),
      ('sogan', 80),
      ('tam_bugday_ekmek', 40),
      ('yumurta', 50),
      ('maydanoz', 15),
    ],
    steps: [
      'Soğanı rendele, suyunu sık. Ekmeği ıslatıp sık.',
      'Kıymaya soğan, ekmek, yumurta, maydanoz, tuz, kimyon ve karabiberi ekleyip yoğur.',
      'Buzdolabında 30 dakika dinlendir, şekil ver.',
      'Izgarada ya da yağsız tavada iki tarafını 4-5 dakika pişir.',
    ],
  ),
  _RecipeDef(
    id: 'firin-musakka',
    name: 'Fırında patlıcan musakka',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('patlican', 600),
      ('kiyma', 300),
      ('sogan', 100),
      ('domates', 300),
      ('sivri_biber', 80),
      ('domates_salcasi', 15),
      ('zeytinyagi', 20),
    ],
    steps: [
      'Patlıcanları dilimle, az yağ sürüp fırında 20 dakika közle.',
      'Kıymayı soğanla kavur, biber, salça ve domatesi ekleyip 10 dakika pişir.',
      'Tepsiye patlıcan ve kıymalı harcı kat kat diz.',
      'Yarım su bardağı su ekleyip 180°C fırında 25 dakika pişir.',
    ],
  ),
  _RecipeDef(
    id: 'kuru-fasulye',
    name: 'Zeytinyağlı kuru fasulye',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('fasulye_haslanmis', 600),
      ('sogan', 100),
      ('domates', 150),
      ('domates_salcasi', 30),
      ('zeytinyagi', 20),
      ('su', 400),
    ],
    steps: [
      'Soğanı zeytinyağında kavur, salçayı ve rendelenmiş domatesi ekle.',
      'Haşlanmış fasulyeyi ve sıcak suyu ilave et.',
      'Kısık ateşte 25-30 dakika pişir.',
    ],
  ),
  _RecipeDef(
    id: 'nohut-yemegi',
    name: 'Nohut yemeği',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('nohut_haslanmis', 600),
      ('sogan', 100),
      ('domates', 100),
      ('domates_salcasi', 30),
      ('zeytinyagi', 20),
      ('su', 400),
    ],
    steps: [
      'Soğanı zeytinyağında kavur, salça ve domatesi ekle.',
      'Haşlanmış nohut ve sıcak suyu ilave et.',
      'Kısık ateşte 25 dakika pişir; yoğurtla servis edebilirsin.',
    ],
  ),
  _RecipeDef(
    id: 'tas-kebabi',
    name: 'Sebzeli tas kebabı',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('kusbasi', 500),
      ('sogan', 150),
      ('domates', 300),
      ('patates', 300),
      ('havuc', 150),
      ('domates_salcasi', 20),
      ('tereyagi', 15),
      ('su', 300),
    ],
    steps: [
      'Eti tereyağında suyunu çekene kadar kavur, soğanı ekle.',
      'Salça ve domatesi ilave edip sıcak suyla eti 40 dakika pişir.',
      'Doğranmış patates ve havucu ekle, 20 dakika daha pişir.',
    ],
  ),
  _RecipeDef(
    id: 'etli-bezelye',
    name: 'Etli bezelye',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('kusbasi', 300),
      ('bezelye', 500),
      ('havuc', 150),
      ('patates', 200),
      ('sogan', 100),
      ('domates_salcasi', 20),
      ('zeytinyagi', 15),
      ('su', 300),
    ],
    steps: [
      'Eti zeytinyağında kavur, soğanı ve salçayı ekle.',
      'Sıcak su ekleyip eti 30 dakika pişir.',
      'Bezelye, havuç ve patatesi ilave edip 20 dakika daha pişir.',
    ],
  ),
  _RecipeDef(
    id: 'tavuklu-makarna',
    name: 'Tavuklu brokolili tam buğday makarna',
    servings: 3,
    tags: ['Ana yemek'],
    ingredients: [
      ('tam_bugday_makarna', 200),
      ('su', 260),
      ('tavuk_gogsu', 300),
      ('brokoli', 200),
      ('mantar', 150),
      ('sarimsak', 10),
      ('zeytinyagi', 20),
    ],
    steps: [
      'Makarnayı tuzlu suda haşla; brokoliyi son 3 dakikada ekle, süz.',
      'Tavuğu şerit doğrayıp zeytinyağında sotele.',
      'Mantar ve sarımsağı ekleyip 4 dakika çevir.',
      'Makarna ve brokoliyle karıştır, karabiberle servis et.',
    ],
  ),
  _RecipeDef(
    id: 'firin-somon',
    name: 'Fırında somon ve brokoli',
    servings: 2,
    tags: ['Ana yemek'],
    ingredients: [
      ('somon', 300),
      ('brokoli', 300),
      ('limon_suyu', 20),
      ('zeytinyagi', 10),
    ],
    steps: [
      'Somonu limon, zeytinyağı, tuz ve dereotuyla marine et.',
      'Brokoli çiçekleriyle tepsiye diz.',
      '200°C fırında 15-18 dakika pişir.',
    ],
  ),
  _RecipeDef(
    id: 'izgara-levrek',
    name: 'Izgara levrek ve mevsim salata',
    servings: 2,
    tags: ['Ana yemek'],
    ingredients: [
      ('levrek', 400),
      ('marul', 150),
      ('domates', 150),
      ('salatalik', 150),
      ('zeytinyagi', 15),
      ('limon_suyu', 20),
    ],
    steps: [
      'Levreği temizle, tuz ve az zeytinyağı sürüp ızgarada her yüzünü 6-7 dakika pişir.',
      'Marul, domates ve salatalığı doğra.',
      'Kalan zeytinyağı ve limonla salatayı sos, balıkla servis et.',
    ],
  ),
  _RecipeDef(
    id: 'kabak-mucver',
    name: 'Fırında kabak mücver',
    servings: 3,
    tags: ['Ana yemek'],
    ingredients: [
      ('kabak', 600),
      ('yumurta', 100),
      ('un', 60),
      ('beyaz_peynir', 80),
      ('sogan', 50),
      ('maydanoz', 20),
      ('zeytinyagi', 15),
    ],
    steps: [
      'Kabakları rendele, tuzlayıp 10 dakika beklet ve suyunu iyice sık.',
      'Yumurta, un, peynir, soğan ve maydanozla karıştır.',
      'Yağlanmış kalıba dök ya da kaşıkla tepsiye bırak.',
      '190°C fırında 30-35 dakika kızarana kadar pişir.',
    ],
  ),
  _RecipeDef(
    id: 'tavuk-sis',
    name: 'Yoğurtlu tavuk şiş ve bulgur',
    servings: 3,
    tags: ['Ana yemek'],
    ingredients: [
      ('tavuk_gogsu', 450),
      ('yogurt', 100),
      ('kapya_biber', 150),
      ('sogan', 80),
      ('bulgur', 120),
      ('su', 240),
      ('zeytinyagi', 15),
    ],
    steps: [
      'Tavuğu kuşbaşı doğrayıp yoğurt, zeytinyağı, salça ve baharatla 1 saat marine et.',
      'Biber ve soğanla şişlere diz, ızgarada ya da fırında 15 dakika pişir.',
      'Bulguru suyla demleyip yanında servis et.',
    ],
  ),

  // -------------------------------------------------- Zeytinyağlı / sebze
  _RecipeDef(
    id: 'taze-fasulye',
    name: 'Zeytinyağlı taze fasulye',
    servings: 4,
    tags: ['Sebze yemeği'],
    ingredients: [
      ('taze_fasulye', 600),
      ('domates', 300),
      ('sogan', 120),
      ('zeytinyagi', 40),
      ('su', 150),
    ],
    steps: [
      'Fasulyeleri ayıklayıp doğra.',
      'Soğanı zeytinyağında öldür, fasulyeleri ve domatesi ekle.',
      'Az su ve bir tutam şekerle kısık ateşte 40 dakika pişir.',
      'Soğuk servis et.',
    ],
  ),
  _RecipeDef(
    id: 'yogurtlu-ispanak',
    name: 'Pirinçli ıspanak ve yoğurt',
    servings: 3,
    tags: ['Sebze yemeği'],
    ingredients: [
      ('ispanak', 600),
      ('sogan', 100),
      ('pirinc', 40),
      ('domates_salcasi', 10),
      ('zeytinyagi', 25),
      ('yogurt', 300),
    ],
    steps: [
      'Soğanı zeytinyağında kavur, salçayı ekle.',
      'Doğranmış ıspanağı ve yıkanmış pirinci ilave et.',
      'Yarım su bardağı suyla 20 dakika pişir.',
      'Yoğurtla servis et.',
    ],
  ),
  _RecipeDef(
    id: 'zeytinyagli-pirasa',
    name: 'Zeytinyağlı pırasa',
    servings: 4,
    tags: ['Sebze yemeği'],
    ingredients: [
      ('pirasa', 700),
      ('havuc', 150),
      ('pirinc', 40),
      ('zeytinyagi', 35),
      ('limon_suyu', 20),
      ('su', 200),
    ],
    steps: [
      'Pırasaları halka, havucu yarım ay doğra.',
      'Zeytinyağında 5 dakika çevir, pirinci ve suyu ekle.',
      'Kısık ateşte 30 dakika pişir, limonla servis et.',
    ],
  ),
  _RecipeDef(
    id: 'mercimek-koftesi',
    name: 'Mercimek köftesi',
    servings: 6,
    tags: ['Ana yemek'],
    ingredients: [
      ('kirmizi_mercimek', 200),
      ('su', 500),
      ('bulgur', 150),
      ('sogan', 150),
      ('domates_salcasi', 30),
      ('zeytinyagi', 30),
      ('maydanoz', 40),
      ('marul', 100),
    ],
    steps: [
      'Mercimeği suyla suyunu çekene kadar haşla, ocaktan al ve bulguru ekleyip 20 dakika demlendir.',
      'Soğanı zeytinyağında kavur, salçayı ekle.',
      'Hepsini karıştırıp kimyon, pul biber ve maydanozla yoğur.',
      'Şekil verip marul yapraklarıyla servis et.',
    ],
  ),
  _RecipeDef(
    id: 'bulgur-pilavi',
    name: 'Domatesli bulgur pilavı',
    servings: 4,
    tags: ['Ana yemek'],
    ingredients: [
      ('bulgur', 250),
      ('sogan', 60),
      ('domates', 150),
      ('sivri_biber', 60),
      ('domates_salcasi', 15),
      ('tereyagi', 15),
      ('zeytinyagi', 10),
      ('su', 500),
    ],
    steps: [
      'Soğan ve biberi yağda kavur, salça ve domatesi ekle.',
      'Bulguru ilave edip 1-2 dakika çevir.',
      'Sıcak suyu ekle, suyunu çekene kadar kısık ateşte pişir, 10 dakika demlendir.',
    ],
  ),

  // ----------------------------------------------------------- Salata
  _RecipeDef(
    id: 'ton-balikli-salata',
    name: 'Ton balıklı nohutlu salata',
    servings: 2,
    tags: ['Salata'],
    ingredients: [
      ('ton_baligi', 160),
      ('nohut_haslanmis', 150),
      ('marul', 150),
      ('domates', 150),
      ('salatalik', 150),
      ('sogan', 30),
      ('zeytinyagi', 15),
      ('limon_suyu', 20),
    ],
    steps: [
      'Marul, domates, salatalık ve soğanı doğra.',
      'Süzülmüş ton balığı ve nohutu ekle.',
      'Zeytinyağı, limon ve tuzla sosla.',
    ],
  ),
  _RecipeDef(
    id: 'kisir',
    name: 'Kısır',
    servings: 4,
    tags: ['Salata'],
    ingredients: [
      ('bulgur', 200),
      ('su', 250),
      ('domates', 200),
      ('salatalik', 150),
      ('maydanoz', 50),
      ('sogan', 40),
      ('domates_salcasi', 30),
      ('zeytinyagi', 30),
      ('limon_suyu', 40),
    ],
    steps: [
      'İnce bulguru kaynar suyla ıslatıp 20 dakika kapağı kapalı beklet.',
      'Salça, zeytinyağı ve limonla yoğur.',
      'İnce doğranmış domates, salatalık, soğan ve maydanozu ekle.',
      'Marul yaprağıyla servis et.',
    ],
  ),
  _RecipeDef(
    id: 'yesil-mercimek-salatasi',
    name: 'Yeşil mercimek salatası',
    servings: 4,
    tags: ['Salata'],
    ingredients: [
      ('yesil_mercimek', 200),
      ('su', 400),
      ('domates', 150),
      ('salatalik', 150),
      ('sogan', 60),
      ('maydanoz', 40),
      ('zeytinyagi', 25),
      ('limon_suyu', 30),
    ],
    steps: [
      'Mercimeği diri kalacak şekilde 20-25 dakika haşla, süz ve soğut.',
      'Doğranmış sebzelerle karıştır.',
      'Zeytinyağı, limon, tuz ve sumakla sosla.',
    ],
  ),
  _RecipeDef(
    id: 'kinoa-salatasi',
    name: 'Nohutlu kinoa salatası',
    servings: 3,
    tags: ['Salata'],
    ingredients: [
      ('kinoa', 150),
      ('su', 250),
      ('nohut_haslanmis', 150),
      ('domates', 150),
      ('salatalik', 150),
      ('kapya_biber', 100),
      ('maydanoz', 40),
      ('zeytinyagi', 20),
      ('limon_suyu', 30),
    ],
    steps: [
      'Kinoayı yıkayıp suyla 15 dakika haşla, soğut.',
      'Nohut ve doğranmış sebzeleri ekle.',
      'Zeytinyağı ve limonla sosla.',
    ],
  ),

  // --------------------------------------------------------- Ara öğün
  _RecipeDef(
    id: 'elma-badem',
    name: 'Elma ve badem',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('elma', 150), ('badem', 20)],
    steps: ['Elmayı dilimle, bademle birlikte ye.'],
  ),
  _RecipeDef(
    id: 'cevizli-yogurt',
    name: 'Ballı cevizli yoğurt',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('yogurt', 150), ('ceviz', 15), ('bal', 10)],
    steps: ['Yoğurdun üzerine kırılmış ceviz ve bal ekle.'],
  ),
  _RecipeDef(
    id: 'muzlu-kefir',
    name: 'Muzlu yulaflı kefir smoothie',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('kefir', 250), ('muz', 100), ('yulaf', 15)],
    steps: ['Tüm malzemeleri blenderda pürüzsüz olana kadar çek.'],
  ),
  _RecipeDef(
    id: 'leblebi-kayisi',
    name: 'Leblebi ve kuru kayısı',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('leblebi', 30), ('kuru_kayisi', 30)],
    steps: ['Bir avuç leblebiyi kuru kayısıyla birlikte ye.'],
  ),
  _RecipeDef(
    id: 'yumurta-salatalik',
    name: 'Haşlanmış yumurta ve salatalık',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('yumurta', 100), ('salatalik', 150)],
    steps: [
      'Yumurtaları 9 dakika haşla.',
      'Dilimlenmiş salatalıkla, tuz ve kekik serperek ye.',
    ],
  ),
  _RecipeDef(
    id: 'cevizli-hurma',
    name: 'Cevizli hurma',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('hurma', 40), ('ceviz', 15)],
    steps: ['Hurmaların çekirdeğini çıkarıp içine ceviz koy.'],
  ),
  _RecipeDef(
    id: 'lorlu-salatalik',
    name: 'Lorlu domates salatalık tabağı',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [
      ('lor', 100),
      ('salatalik', 100),
      ('domates', 100),
      ('zeytinyagi', 5),
    ],
    steps: [
      'Domates ve salatalığı doğra.',
      'Loru üzerine ufala, zeytinyağı ve kekik gezdir.',
    ],
  ),
  _RecipeDef(
    id: 'portakal-badem',
    name: 'Portakal ve badem',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('portakal', 200), ('badem', 15)],
    steps: ['Portakalı soy, bademle birlikte ye.'],
  ),
  _RecipeDef(
    id: 'tahinli-elma',
    name: 'Tahinli elma dilimleri',
    servings: 1,
    tags: ['Ara öğün'],
    ingredients: [('elma', 150), ('tahin', 15)],
    steps: [
      'Elmayı dilimleyip tahine banarak ye; üzerine tarçın serpebilirsin.',
    ],
  ),
];
