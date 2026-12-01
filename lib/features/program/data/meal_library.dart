import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/program/data/kitchen_tool.dart';

/// A built-in recipe with approximate nutrition for ONE serving.
///
/// Values are estimates from standard food composition tables for the
/// listed amounts; they are meant for planning, not clinical precision.
class BuiltInMeal {
  final String id;
  final String name;
  final Set<IntakeTypeEntity> slots;

  /// Alternative ways to cook it. The meal is available when the user owns
  /// every tool of at least one set. An empty set means no cooking needed.
  final List<Set<KitchenTool>> methods;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final bool vegetarian;
  final int minutes;
  final List<String> ingredients;
  final List<String> steps;

  const BuiltInMeal({
    required this.id,
    required this.name,
    required this.slots,
    required this.methods,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.vegetarian,
    required this.minutes,
    required this.ingredients,
    required this.steps,
  });

  bool canCookWith(Set<KitchenTool> owned) =>
      methods.any((m) => owned.containsAll(m));

  /// The first cooking method the user can use (for display).
  Set<KitchenTool>? methodFor(Set<KitchenTool> owned) {
    for (final m in methods) {
      if (owned.containsAll(m)) return m;
    }
    return null;
  }
}

const _b = {IntakeTypeEntity.breakfast};
const _main = {IntakeTypeEntity.lunch, IntakeTypeEntity.dinner};
const _s = {IntakeTypeEntity.snack};
const Set<KitchenTool> _noCook = {};

const List<BuiltInMeal> mealLibrary = [
  // ---------------------------------------------------------------- Kahvaltı
  BuiltInMeal(
    id: 'menemen',
    name: 'Menemen ve tam buğday ekmeği',
    slots: _b,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 380,
    proteinG: 19,
    carbsG: 30,
    fatG: 20,
    vegetarian: true,
    minutes: 15,
    ingredients: [
      '2 yumurta',
      '2 domates',
      '2 sivri biber',
      '1 tatlı kaşığı zeytinyağı',
      '1 dilim tam buğday ekmeği',
    ],
    steps: [
      'Biberleri doğrayıp zeytinyağında 2-3 dakika kavur.',
      'Rendelenmiş domatesi ekle, suyunu çekene kadar pişir.',
      'Yumurtaları kır, hafifçe karıştırarak pişir. Tuz ve pul biberle tatlandır.',
    ],
  ),
  BuiltInMeal(
    id: 'kahvalti_tabagi',
    name: 'Haşlanmış yumurtalı kahvaltı tabağı',
    slots: _b,
    methods: [
      {KitchenTool.stove},
      {KitchenTool.kettle},
    ],
    kcal: 420,
    proteinG: 25,
    carbsG: 25,
    fatG: 24,
    vegetarian: true,
    minutes: 12,
    ingredients: [
      '2 yumurta',
      '30 g beyaz peynir',
      '5 zeytin',
      '1 domates, yarım salatalık, maydanoz',
      '1 dilim tam buğday ekmeği',
    ],
    steps: [
      'Yumurtaları kaynar suda 8-9 dakika haşla (kettle varsa suyu kettle ile kaynatıp bir kapta 10-12 dakika bekletebilirsin).',
      'Peynir, zeytin ve sebzelerle tabağa yerleştir.',
    ],
  ),
  BuiltInMeal(
    id: 'yulaf_lapasi',
    name: 'Muzlu tarçınlı yulaf lapası',
    slots: _b,
    methods: [
      {KitchenTool.stove},
      {KitchenTool.microwave},
    ],
    kcal: 370,
    proteinG: 15,
    carbsG: 58,
    fatG: 9,
    vegetarian: true,
    minutes: 8,
    ingredients: [
      '50 g yulaf ezmesi',
      '200 ml süt',
      'Yarım muz',
      'Tarçın',
    ],
    steps: [
      'Yulafı sütle birlikte ocakta kısık ateşte 4-5 dakika karıştırarak pişir (mikrodalgada 2-3 dakika, arada karıştır).',
      'Dilimlenmiş muz ve tarçın ekle.',
    ],
  ),
  BuiltInMeal(
    id: 'gece_yulafi',
    name: 'Gece yulafı (pişirmeden)',
    slots: _b,
    methods: [_noCook],
    kcal: 400,
    proteinG: 20,
    carbsG: 55,
    fatG: 11,
    vegetarian: true,
    minutes: 5,
    ingredients: [
      '50 g yulaf ezmesi',
      '150 g yoğurt',
      '100 ml süt',
      '1 yemek kaşığı chia tohumu (yoksa atlayabilirsin)',
      '1 avuç meyve',
    ],
    steps: [
      'Tüm malzemeleri bir kavanozda karıştır.',
      'Buzdolabında bir gece beklet, sabah meyveyle ye.',
    ],
  ),
  BuiltInMeal(
    id: 'lor_tost',
    name: 'Lor peynirli domatesli tost',
    slots: _b,
    methods: [
      {KitchenTool.toaster},
      {KitchenTool.stove},
      {KitchenTool.airfryer},
    ],
    kcal: 300,
    proteinG: 20,
    carbsG: 34,
    fatG: 8,
    vegetarian: true,
    minutes: 8,
    ingredients: [
      '2 dilim tam buğday ekmeği',
      '60 g lor peyniri',
      '1 domates, kekik',
    ],
    steps: [
      'Ekmeklerin arasına lor, domates ve kekik koy.',
      'Tost makinesinde, tavada ya da airfryerda 180°C\'de 5 dakika kızart.',
    ],
  ),
  BuiltInMeal(
    id: 'peynirli_omlet',
    name: 'Maydanozlu peynirli omlet',
    slots: _b,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 400,
    proteinG: 24,
    carbsG: 24,
    fatG: 23,
    vegetarian: true,
    minutes: 10,
    ingredients: [
      '2 yumurta',
      '30 g beyaz peynir',
      'Maydanoz',
      '1 tatlı kaşığı zeytinyağı',
      '1 dilim tam buğday ekmeği',
    ],
    steps: [
      'Yumurtaları çırp, ufalanmış peynir ve maydanozu ekle.',
      'Yağlanmış tavada iki yüzünü pişir. Ekmekle servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'yumurta_muffin',
    name: 'Fırında sebzeli yumurta muffin (3 adet)',
    slots: _b,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 330,
    proteinG: 22,
    carbsG: 20,
    fatG: 18,
    vegetarian: true,
    minutes: 25,
    ingredients: [
      '3 yumurta (3 muffinlik)',
      'Biber, ıspanak, domates',
      '20 g beyaz peynir',
      '1 dilim tam buğday ekmeği (yanına)',
    ],
    steps: [
      'Yumurtaları çırp, doğranmış sebze ve peyniri ekle.',
      'Muffin kalıplarına paylaştır.',
      'Fırında 180°C\'de 18-20 dakika ya da airfryerda 160°C\'de 12-14 dakika pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'yogurt_kasesi',
    name: 'Cevizli meyveli yoğurt kasesi',
    slots: _b,
    methods: [_noCook],
    kcal: 350,
    proteinG: 14,
    carbsG: 35,
    fatG: 17,
    vegetarian: true,
    minutes: 3,
    ingredients: [
      '200 g yoğurt',
      '1 meyve (elma, muz ya da mevsim meyvesi)',
      '20 g ceviz',
      '1 tatlı kaşığı bal',
    ],
    steps: ['Yoğurdu kaseye al, doğranmış meyve, ceviz ve balı ekle.'],
  ),
  BuiltInMeal(
    id: 'muzlu_smoothie',
    name: 'Fıstık ezmeli muzlu smoothie',
    slots: _b,
    methods: [
      {KitchenTool.blender}
    ],
    kcal: 420,
    proteinG: 17,
    carbsG: 60,
    fatG: 13,
    vegetarian: true,
    minutes: 5,
    ingredients: [
      '1 muz',
      '250 ml süt',
      '30 g yulaf ezmesi',
      '1 tatlı kaşığı fıstık ezmesi',
    ],
    steps: ['Tüm malzemeleri blenderdan pürüzsüz olana kadar geçir.'],
  ),
  BuiltInMeal(
    id: 'peynirli_sandvic',
    name: 'Peynirli domatesli sandviç',
    slots: _b,
    methods: [_noCook],
    kcal: 320,
    proteinG: 15,
    carbsG: 36,
    fatG: 12,
    vegetarian: true,
    minutes: 5,
    ingredients: [
      '2 dilim tam buğday ekmeği',
      '40 g beyaz peynir',
      'Domates, salatalık, yeşillik',
    ],
    steps: ['Malzemeleri ekmeğin arasına yerleştir.'],
  ),
  BuiltInMeal(
    id: 'kupa_omlet',
    name: 'Mikrodalgada kupa omlet',
    slots: _b,
    methods: [
      {KitchenTool.microwave}
    ],
    kcal: 300,
    proteinG: 20,
    carbsG: 19,
    fatG: 16,
    vegetarian: true,
    minutes: 5,
    ingredients: [
      '2 yumurta',
      '20 g beyaz peynir',
      'Doğranmış biber ve domates',
      '1 dilim tam buğday ekmeği',
    ],
    steps: [
      'Yumurtaları büyük bir kupada çırp, peynir ve sebzeyi ekle.',
      'Mikrodalgada 60 saniye pişir, karıştır, 30-45 saniye daha pişir.',
    ],
  ),

  // ------------------------------------------------------- Öğle / Akşam
  BuiltInMeal(
    id: 'mercimek_corbasi',
    name: 'Mercimek çorbası (2 kase) ve ekmek',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 420,
    proteinG: 20,
    carbsG: 64,
    fatG: 9,
    vegetarian: true,
    minutes: 35,
    ingredients: [
      '70 g kırmızı mercimek',
      'Yarım soğan, yarım havuç, yarım patates',
      '1 tatlı kaşığı zeytinyağı',
      '1 dilim tam buğday ekmeği, limon',
    ],
    steps: [
      'Soğanı zeytinyağında kavur, doğranmış havuç ve patatesi ekle.',
      'Yıkanmış mercimek ve 4 su bardağı sıcak su ekleyip 25 dakika pişir.',
      'Blenderdan geçir ya da çırpma teliyle ez. Limonla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'tavuk_bulgur',
    name: 'Izgara tavuk göğsü, bulgur pilavı ve salata',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 550,
    proteinG: 45,
    carbsG: 55,
    fatG: 15,
    vegetarian: false,
    minutes: 30,
    ingredients: [
      '150 g tavuk göğsü',
      '60 g bulgur (pişmemiş)',
      'Mevsim salatası',
      '2 tatlı kaşığı zeytinyağı (toplam)',
    ],
    steps: [
      'Bulguru 1,5 katı suyla kısık ateşte 15 dakika pişir, demlendir.',
      'Tavuğu baharatlayıp ızgara tavada iki yüzünü 6-7 dakika pişir.',
      'Salatayla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'firinda_tavuk_sebze',
    name: 'Fırında sebzeli tavuk baget',
    slots: _main,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 520,
    proteinG: 38,
    carbsG: 35,
    fatG: 24,
    vegetarian: false,
    minutes: 45,
    ingredients: [
      '2 tavuk baget (derisiz, ~200 g)',
      '1 orta patates, 1 havuç, 1 kabak',
      '1 tatlı kaşığı zeytinyağı, baharatlar',
    ],
    steps: [
      'Sebzeleri iri doğra, tavuk ve baharatlarla karıştır.',
      'Fırında 200°C\'de 40 dakika ya da airfryerda 190°C\'de 25 dakika pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'etli_kuru_fasulye',
    name: 'Etli kuru fasulye ve az pilav',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 560,
    proteinG: 28,
    carbsG: 70,
    fatG: 17,
    vegetarian: false,
    minutes: 60,
    ingredients: [
      '1 kase kuru fasulye (bir gece ıslatılmış ya da konserve)',
      '40 g kuşbaşı et',
      'Soğan, salça',
      '3 yemek kaşığı pirinç pilavı',
    ],
    steps: [
      'Eti ve soğanı kavur, salçayı ekle.',
      'Fasulyeyi ve sıcak suyu ekleyip yumuşayana kadar pişir (konservede 20 dakika yeterli).',
      'Az pilavla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'nohut_bulgur',
    name: 'Nohut yemeği, bulgur ve yoğurt',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 520,
    proteinG: 22,
    carbsG: 78,
    fatG: 13,
    vegetarian: true,
    minutes: 40,
    ingredients: [
      '1 kase haşlanmış nohut',
      'Soğan, domates salçası',
      '40 g bulgur (pişmemiş)',
      '100 g yoğurt',
    ],
    steps: [
      'Soğanı kavur, salça ve nohutu ekle, biraz su koyup 20 dakika pişir.',
      'Bulguru ayrı pişir. Yoğurtla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'taze_fasulye',
    name: 'Zeytinyağlı taze fasulye, yoğurt ve ekmek',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 380,
    proteinG: 13,
    carbsG: 42,
    fatG: 18,
    vegetarian: true,
    minutes: 45,
    ingredients: [
      '250 g taze fasulye',
      '1 soğan, 1 domates',
      '1 yemek kaşığı zeytinyağı',
      '100 g yoğurt, 1 dilim ekmek',
    ],
    steps: [
      'Soğanı zeytinyağında kavur, fasulye ve domatesi ekle.',
      'Az su ile kısık ateşte 35 dakika pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'izgara_kofte',
    name: 'Izgara köfte, közlenmiş sebze ve patates',
    slots: _main,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
      {KitchenTool.stove},
    ],
    kcal: 580,
    proteinG: 35,
    carbsG: 38,
    fatG: 30,
    vegetarian: false,
    minutes: 35,
    ingredients: [
      '130 g yağsız kıyma (köfte harcı: soğan, maydanoz, kimyon)',
      '1 orta patates',
      'Biber ve domates',
    ],
    steps: [
      'Köfte harcını yoğur, şekil ver.',
      'Patatesi dilimle; köfte ve sebzelerle fırında 200°C\'de 25 dakika, airfryerda 190°C\'de 15 dakika ya da ızgara tavada pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'firinda_somon',
    name: 'Fırında somon ve sebze',
    slots: _main,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 520,
    proteinG: 36,
    carbsG: 18,
    fatG: 32,
    vegetarian: false,
    minutes: 25,
    ingredients: [
      '150 g somon fileto',
      'Brokoli, kabak, havuç',
      'Limon, dereotu',
    ],
    steps: [
      'Somonu ve sebzeleri tepsiye diz, limon ve baharat ekle.',
      'Fırında 200°C\'de 18 dakika ya da airfryerda 180°C\'de 12 dakika pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'ton_salata',
    name: 'Ton balıklı nohutlu salata',
    slots: _main,
    methods: [_noCook],
    kcal: 450,
    proteinG: 35,
    carbsG: 30,
    fatG: 20,
    vegetarian: false,
    minutes: 10,
    ingredients: [
      '1 kutu ton balığı (süzülmüş, ~120 g)',
      '4 yemek kaşığı konserve nohut',
      '3 yemek kaşığı mısır',
      'Yeşillik, domates, salatalık',
      '1 tatlı kaşığı zeytinyağı, limon',
    ],
    steps: ['Tüm malzemeleri karıştır, zeytinyağı ve limonla tatlandır.'],
  ),
  BuiltInMeal(
    id: 'tavuk_wrap',
    name: 'Yoğurt soslu tavuk dürüm',
    slots: _main,
    methods: [
      {KitchenTool.stove},
      {KitchenTool.airfryer},
    ],
    kcal: 480,
    proteinG: 40,
    carbsG: 45,
    fatG: 14,
    vegetarian: false,
    minutes: 20,
    ingredients: [
      '1 tam buğday lavaş',
      '120 g tavuk göğsü',
      '3 yemek kaşığı yoğurt, sarımsak',
      'Marul, domates, soğan',
    ],
    steps: [
      'Tavuğu şerit doğrayıp tavada ya da airfryerda pişir.',
      'Lavaşa yoğurt sosu sür, tavuk ve sebzeleri koyup sar.',
    ],
  ),
  BuiltInMeal(
    id: 'kiymali_ispanak',
    name: 'Kıymalı ıspanak, yoğurt ve ekmek',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 450,
    proteinG: 30,
    carbsG: 29,
    fatG: 25,
    vegetarian: false,
    minutes: 30,
    ingredients: [
      '400 g ıspanak',
      '70 g yağsız kıyma',
      '1 soğan',
      '100 g yoğurt, 1 dilim ekmek',
    ],
    steps: [
      'Kıyma ve soğanı kavur.',
      'Doğranmış ıspanağı ekleyip 10 dakika pişir. Yoğurtla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'tavuk_sote',
    name: 'Sebzeli tavuk sote ve bulgur',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 520,
    proteinG: 40,
    carbsG: 50,
    fatG: 16,
    vegetarian: false,
    minutes: 30,
    ingredients: [
      '140 g tavuk göğsü',
      'Biber, mantar, soğan, domates',
      '50 g bulgur (pişmemiş)',
      '1 tatlı kaşığı zeytinyağı',
    ],
    steps: [
      'Tavuğu kuşbaşı doğrayıp yüksek ateşte sotele.',
      'Sebzeleri ekleyip 10 dakika daha pişir. Bulgurla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'firinda_karniyarik',
    name: 'Fırında hafif karnıyarık',
    slots: _main,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 450,
    proteinG: 24,
    carbsG: 30,
    fatG: 26,
    vegetarian: false,
    minutes: 50,
    ingredients: [
      '2 orta patlıcan',
      '80 g yağsız kıyma, soğan, biber, domates',
      '100 g yoğurt (yanına)',
    ],
    steps: [
      'Patlıcanları alacalı soyup fırında/airfryerda 15 dakika yumuşat (kızartmadan).',
      'Kıymayı sebzelerle kavur, patlıcanları yarıp içini doldur.',
      'Üzerine domates koyup 200°C\'de 20 dakika pişir. Yoğurtla ye.',
    ],
  ),
  BuiltInMeal(
    id: 'tavuklu_makarna',
    name: 'Yoğurtlu tavuklu tam buğday makarna',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 560,
    proteinG: 38,
    carbsG: 70,
    fatG: 14,
    vegetarian: false,
    minutes: 25,
    ingredients: [
      '75 g tam buğday makarna (pişmemiş)',
      '100 g tavuk göğsü',
      '100 g yoğurt, sarımsak, pul biber',
    ],
    steps: [
      'Makarnayı haşla. Tavuğu küçük doğrayıp tavada pişir.',
      'Makarna ve tavuğu karıştır, sarımsaklı yoğurt ve pul biberle servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'airfryer_tavuk_but',
    name: 'Airfryer tavuk but ve cacık',
    slots: _main,
    methods: [
      {KitchenTool.airfryer},
      {KitchenTool.oven},
    ],
    kcal: 480,
    proteinG: 42,
    carbsG: 12,
    fatG: 28,
    vegetarian: false,
    minutes: 30,
    ingredients: [
      '2 kemiksiz tavuk but (~200 g)',
      'Baharat: pul biber, kekik, sarımsak',
      'Cacık: 150 g yoğurt, salatalık, nane',
    ],
    steps: [
      'Tavuğu baharatlarla marine et.',
      'Airfryerda 190°C\'de 18-20 dakika (fırında 200°C\'de 30 dakika) pişir. Cacıkla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'ton_patates',
    name: 'Mikrodalgada ton balıklı dolma patates',
    slots: _main,
    methods: [
      {KitchenTool.microwave},
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 450,
    proteinG: 32,
    carbsG: 55,
    fatG: 10,
    vegetarian: false,
    minutes: 15,
    ingredients: [
      '1 büyük patates (~250 g)',
      '1 kutu ton balığı (süzülmüş)',
      '2 yemek kaşığı yoğurt, mısır, maydanoz',
    ],
    steps: [
      'Patatesi çatalla del, mikrodalgada 7-9 dakika pişir (fırında 200°C\'de 45 dk).',
      'Ortadan yarıp ton, yoğurt ve mısırla doldur.',
    ],
  ),
  BuiltInMeal(
    id: 'kisir_yumurta',
    name: 'Kısır ve 2 haşlanmış yumurta',
    slots: _main,
    methods: [
      {KitchenTool.stove},
      {KitchenTool.kettle},
    ],
    kcal: 430,
    proteinG: 18,
    carbsG: 55,
    fatG: 16,
    vegetarian: true,
    minutes: 25,
    ingredients: [
      '60 g ince bulgur',
      'Salça, maydanoz, taze soğan, nane, limon',
      '1 tatlı kaşığı zeytinyağı',
      '2 yumurta',
    ],
    steps: [
      'Bulguru sıcak suyla ıslatıp 15 dakika demlendir.',
      'Salça ve yeşilliklerle yoğur, zeytinyağı ve limonla tatlandır.',
      'Yumurtaları haşla (kettle ile kaynattığın suda 12 dakika bekletebilirsin).',
    ],
  ),
  BuiltInMeal(
    id: 'mercimek_koftesi',
    name: 'Mercimek köftesi, yeşillik ve ayran',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 450,
    proteinG: 18,
    carbsG: 70,
    fatG: 11,
    vegetarian: true,
    minutes: 40,
    ingredients: [
      '50 g kırmızı mercimek, 40 g ince bulgur',
      'Soğan, salça, maydanoz, taze soğan',
      '1 tatlı kaşığı zeytinyağı',
      'Marul, limon, 1 bardak ayran',
    ],
    steps: [
      'Mercimeği haşla, sıcakken bulguru ekleyip demlendir.',
      'Kavrulmuş soğan, salça ve yeşilliklerle yoğurup şekil ver.',
      'Marul yaprağına sararak ye.',
    ],
  ),
  BuiltInMeal(
    id: 'lor_salata',
    name: 'Cevizli lor peynirli salata ve ekmek',
    slots: _main,
    methods: [_noCook],
    kcal: 420,
    proteinG: 26,
    carbsG: 30,
    fatG: 21,
    vegetarian: true,
    minutes: 10,
    ingredients: [
      '120 g lor peyniri',
      '15 g ceviz',
      'Roka, domates, salatalık',
      '1 tatlı kaşığı zeytinyağı, nar ekşisi',
      '1 dilim tam buğday ekmeği',
    ],
    steps: ['Sebzeleri doğra, lor ve cevizi ekle, sosla karıştır.'],
  ),
  BuiltInMeal(
    id: 'firinda_levrek',
    name: 'Fırında sebzeli levrek',
    slots: _main,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 450,
    proteinG: 40,
    carbsG: 15,
    fatG: 25,
    vegetarian: false,
    minutes: 30,
    ingredients: [
      '1 levrek ya da çipura (~200 g et)',
      'Soğan, domates, biber, limon',
      '1 tatlı kaşığı zeytinyağı',
    ],
    steps: [
      'Balığı sebzelerin üzerine yerleştir, limon ve zeytinyağı gezdir.',
      'Fırında 200°C\'de 25 dakika ya da airfryerda 180°C\'de 15 dakika pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'tavuk_corbasi',
    name: 'Tavuk suyu çorba ve ekmek',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 380,
    proteinG: 28,
    carbsG: 40,
    fatG: 11,
    vegetarian: false,
    minutes: 45,
    ingredients: [
      '100 g tavuk göğsü',
      '2 yemek kaşığı şehriye ya da pirinç',
      'Havuç, limon',
      '1 dilim tam buğday ekmeği',
    ],
    steps: [
      'Tavuğu haşla, didikle.',
      'Suyuna havuç ve şehriyeyi ekleyip 10 dakika pişir, tavuğu geri koy. Limonla servis et.',
    ],
  ),
  BuiltInMeal(
    id: 'nohut_salatasi',
    name: 'Yoğurtlu nohut salatası',
    slots: _main,
    methods: [_noCook],
    kcal: 400,
    proteinG: 22,
    carbsG: 48,
    fatG: 13,
    vegetarian: true,
    minutes: 8,
    ingredients: [
      '1 kase konserve nohut (süzülmüş)',
      '150 g yoğurt',
      'Salatalık, dereotu, sarımsak',
      '1 tatlı kaşığı zeytinyağı',
    ],
    steps: ['Nohutu yıkayıp süz, diğer malzemelerle karıştır.'],
  ),
  BuiltInMeal(
    id: 'firinda_patates_yumurta',
    name: 'Fırında patates ve yumurta',
    slots: _main,
    methods: [
      {KitchenTool.oven},
      {KitchenTool.airfryer},
    ],
    kcal: 420,
    proteinG: 18,
    carbsG: 45,
    fatG: 19,
    vegetarian: true,
    minutes: 35,
    ingredients: [
      '1 büyük patates',
      '2 yumurta',
      '1 tatlı kaşığı zeytinyağı, baharat',
      'Yeşil salata',
    ],
    steps: [
      'Patatesi küp doğrayıp baharatla karıştır, 200°C\'de 20 dakika pişir (airfryerda 15 dk).',
      'Ortasına yumurtaları kırıp 6-8 dakika daha pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'etli_bezelye',
    name: 'Etli bezelye ve yoğurt',
    slots: _main,
    methods: [
      {KitchenTool.stove}
    ],
    kcal: 420,
    proteinG: 26,
    carbsG: 35,
    fatG: 19,
    vegetarian: false,
    minutes: 40,
    ingredients: [
      '200 g bezelye (dondurulmuş olabilir)',
      '60 g kuşbaşı et',
      'Soğan, havuç, salça',
      '100 g yoğurt',
    ],
    steps: [
      'Eti soğanla kavur, salça ve havucu ekle.',
      'Bezelye ve sıcak su ekleyip 25 dakika pişir.',
    ],
  ),

  // ------------------------------------------------------------- Ara öğün
  BuiltInMeal(
    id: 'yogurt_badem',
    name: 'Ballı yoğurt ve 10 badem',
    slots: _s,
    methods: [_noCook],
    kcal: 230,
    proteinG: 12,
    carbsG: 20,
    fatG: 11,
    vegetarian: true,
    minutes: 2,
    ingredients: ['150 g yoğurt', '1 tatlı kaşığı bal', '10 badem'],
    steps: ['Yoğurda bal ekle, bademle ye.'],
  ),
  BuiltInMeal(
    id: 'elma_fistik',
    name: 'Elma ve fıstık ezmesi',
    slots: _s,
    methods: [_noCook],
    kcal: 190,
    proteinG: 4,
    carbsG: 27,
    fatG: 8,
    vegetarian: true,
    minutes: 2,
    ingredients: ['1 orta elma', '1 tatlı kaşığı fıstık ezmesi (15 g)'],
    steps: ['Elmayı dilimleyip fıstık ezmesiyle ye.'],
  ),
  BuiltInMeal(
    id: 'haslanmis_yumurta',
    name: '2 haşlanmış yumurta',
    slots: _s,
    methods: [
      {KitchenTool.stove},
      {KitchenTool.kettle},
    ],
    kcal: 155,
    proteinG: 13,
    carbsG: 1,
    fatG: 11,
    vegetarian: true,
    minutes: 10,
    ingredients: ['2 yumurta'],
    steps: ['Kaynar suda 8-9 dakika haşla.'],
  ),
  BuiltInMeal(
    id: 'ayran_kuruyemis',
    name: 'Ayran ve bir avuç çiğ kuruyemiş',
    slots: _s,
    methods: [_noCook],
    kcal: 250,
    proteinG: 9,
    carbsG: 10,
    fatG: 19,
    vegetarian: true,
    minutes: 1,
    ingredients: ['1 bardak ayran', '25 g çiğ fındık/badem/ceviz karışık'],
    steps: ['Hazır!'],
  ),
  BuiltInMeal(
    id: 'lor_sebze',
    name: 'Lor peyniri, domates ve salatalık',
    slots: _s,
    methods: [_noCook],
    kcal: 150,
    proteinG: 15,
    carbsG: 8,
    fatG: 6,
    vegetarian: true,
    minutes: 3,
    ingredients: ['100 g lor peyniri', '1 domates, 1 salatalık', 'Kekik'],
    steps: ['Sebzeleri doğra, lorla ye.'],
  ),
  BuiltInMeal(
    id: 'muz_sut',
    name: 'Muz ve bir bardak süt',
    slots: _s,
    methods: [_noCook],
    kcal: 210,
    proteinG: 8,
    carbsG: 38,
    fatG: 4,
    vegetarian: true,
    minutes: 1,
    ingredients: ['1 muz', '200 ml yarım yağlı süt'],
    steps: ['Hazır!'],
  ),
  BuiltInMeal(
    id: 'cilekli_smoothie',
    name: 'Çilekli yoğurt smoothie',
    slots: _s,
    methods: [
      {KitchenTool.blender}
    ],
    kcal: 250,
    proteinG: 15,
    carbsG: 35,
    fatG: 5,
    vegetarian: true,
    minutes: 4,
    ingredients: ['150 g yoğurt', '1 avuç çilek', '20 g yulaf', '100 ml süt'],
    steps: ['Blenderdan geçir.'],
  ),
  BuiltInMeal(
    id: 'nohut_cipsi',
    name: 'Baharatlı çıtır nohut',
    slots: _s,
    methods: [
      {KitchenTool.airfryer},
      {KitchenTool.oven},
    ],
    kcal: 180,
    proteinG: 9,
    carbsG: 25,
    fatG: 5,
    vegetarian: true,
    minutes: 20,
    ingredients: [
      '100 g haşlanmış/konserve nohut (süzülmüş, kurulanmış)',
      '1 çay kaşığı zeytinyağı, kimyon, pul biber',
    ],
    steps: [
      'Nohutu yağ ve baharatla karıştır.',
      'Airfryerda 190°C\'de 15 dakika (fırında 200°C\'de 25 dakika) çıtır olana kadar pişir.',
    ],
  ),
  BuiltInMeal(
    id: 'kayisi_findik',
    name: 'Kuru kayısı ve fındık',
    slots: _s,
    methods: [_noCook],
    kcal: 160,
    proteinG: 3,
    carbsG: 18,
    fatG: 9,
    vegetarian: true,
    minutes: 1,
    ingredients: ['4 kuru kayısı', '10 fındık'],
    steps: ['Hazır!'],
  ),
];
