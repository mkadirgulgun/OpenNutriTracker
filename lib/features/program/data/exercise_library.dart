/// Where the user trains. Each level includes everything below it:
/// a gym also has dumbbells, and dumbbell work can always be mixed with
/// bodyweight moves.
enum TrainingPlace {
  homeNoEquipment('Evde, ekipmansız'),
  homeDumbbells('Evde, dambıl var'),
  gym('Spor salonu');

  final String label;
  const TrainingPlace(this.label);

  bool allows(TrainingPlace required) => index >= required.index;
}

enum TrainingLevel {
  beginner('Başlangıç'),
  intermediate('Orta'),
  advanced('İleri');

  final String label;
  const TrainingLevel(this.label);
}

enum MuscleGroup { legs, push, pull, core, cardio }

class Exercise {
  final String id;
  final String name;

  /// Easier variant shown to beginners, if any.
  final String? beginnerName;
  final MuscleGroup group;
  final TrainingPlace needs;

  /// Held for time (seconds) instead of counted in reps.
  final bool timed;
  final String howTo;

  const Exercise({
    required this.id,
    required this.name,
    this.beginnerName,
    required this.group,
    required this.needs,
    this.timed = false,
    required this.howTo,
  });

  String nameFor(TrainingLevel level) =>
      level == TrainingLevel.beginner ? (beginnerName ?? name) : name;

  /// English exercise name, which finds far more demo videos and pictures.
  String get englishName => exerciseEnglishNames[id] ?? name;
}

/// English names used for video / picture searches.
const Map<String, String> exerciseEnglishNames = {
  'squat': 'bodyweight squat',
  'lunge': 'forward lunge',
  'glute_bridge': 'glute bridge',
  'wall_sit': 'wall sit',
  'split_squat': 'bulgarian split squat',
  'goblet_squat': 'dumbbell goblet squat',
  'db_rdl': 'dumbbell romanian deadlift',
  'leg_press': 'leg press machine',
  'leg_curl': 'lying leg curl machine',
  'pushup': 'push up',
  'pike_pushup': 'pike push up',
  'chair_dips': 'chair triceps dips',
  'db_floor_press': 'dumbbell floor press',
  'db_shoulder_press': 'dumbbell shoulder press',
  'lateral_raise': 'dumbbell lateral raise',
  'bench_press': 'barbell bench press',
  'triceps_pushdown': 'cable triceps pushdown',
  'table_row': 'inverted row under table',
  'superman': 'superman exercise',
  'reverse_snow_angel': 'reverse snow angel exercise',
  'db_row': 'one arm dumbbell row',
  'db_curl': 'dumbbell biceps curl',
  'lat_pulldown': 'lat pulldown',
  'seated_row': 'seated cable row',
  'plank': 'forearm plank',
  'dead_bug': 'dead bug exercise',
  'bicycle_crunch': 'bicycle crunch',
  'side_plank': 'side plank',
  'jumping_jack': 'jumping jacks',
  'mountain_climber': 'mountain climbers',
  'high_knees': 'high knees',
};

const _none = TrainingPlace.homeNoEquipment;
const _db = TrainingPlace.homeDumbbells;
const _gym = TrainingPlace.gym;

const List<Exercise> exerciseLibrary = [
  // Bacak / kalça
  Exercise(
    id: 'squat',
    name: 'Squat (çömelme)',
    beginnerName: 'Sandalyeye otur-kalk squat',
    group: MuscleGroup.legs,
    needs: _none,
    howTo:
        'Ayaklar omuz genişliğinde. Kalçanı geriye iterek dizler ayak uçları yönünde bükülsün, sırt dik. Topuklardan iterek kalk.',
  ),
  Exercise(
    id: 'lunge',
    name: 'Öne hamle (lunge)',
    beginnerName: 'Sabit hamle (destekli)',
    group: MuscleGroup.legs,
    needs: _none,
    howTo:
        'Bir adım öne at, iki diz de yaklaşık 90 derece olana kadar alçal. Öndeki topuktan iterek geri dön. Sayı her bacak için.',
  ),
  Exercise(
    id: 'glute_bridge',
    name: 'Kalça köprüsü',
    group: MuscleGroup.legs,
    needs: _none,
    howTo:
        'Sırt üstü yat, dizler bükülü. Kalçanı sıkarak yukarı kaldır, 1 saniye tut, yavaşça indir.',
  ),
  Exercise(
    id: 'wall_sit',
    name: 'Duvarda oturma',
    group: MuscleGroup.legs,
    needs: _none,
    timed: true,
    howTo:
        'Sırtını duvara yasla, dizler 90 derece olacak şekilde kayarak in ve pozisyonu koru.',
  ),
  Exercise(
    id: 'split_squat',
    name: 'Bulgar split squat',
    beginnerName: 'Basamak çıkma (sandalye)',
    group: MuscleGroup.legs,
    needs: _none,
    howTo:
        'Arka ayağını sandalyeye koy, öndeki bacakla kontrollü alçal ve kalk. Sayı her bacak için.',
  ),
  Exercise(
    id: 'goblet_squat',
    name: 'Goblet squat (dambıl)',
    group: MuscleGroup.legs,
    needs: _db,
    howTo:
        'Dambılı göğsünün önünde iki elle tut. Sırt dik, kalçanı geriye iterek çömel ve kalk.',
  ),
  Exercise(
    id: 'db_rdl',
    name: 'Dambıl Romanian deadlift',
    group: MuscleGroup.legs,
    needs: _db,
    howTo:
        'Dizler hafif bükük, sırt düz. Kalçadan menteşe yaparak dambılları bacaklarının önünden diz altına indir, kalçayı sıkarak kalk.',
  ),
  Exercise(
    id: 'leg_press',
    name: 'Leg press',
    group: MuscleGroup.legs,
    needs: _gym,
    howTo:
        'Ayaklar platformda omuz genişliğinde. Dizleri 90 dereceye kadar bük, kilitlemeden it.',
  ),
  Exercise(
    id: 'leg_curl',
    name: 'Leg curl makinesi',
    group: MuscleGroup.legs,
    needs: _gym,
    howTo: 'Arka bacak kaslarıyla pedi kalçana doğru çek, yavaşça bırak.',
  ),

  // İtiş (göğüs, omuz, arka kol)
  Exercise(
    id: 'pushup',
    name: 'Şınav',
    beginnerName: 'Dizler üstünde şınav',
    group: MuscleGroup.push,
    needs: _none,
    howTo:
        'Eller omuz genişliğinden biraz açık, vücut düz bir çizgi. Göğsün yere yaklaşana kadar in, itip kalk.',
  ),
  Exercise(
    id: 'pike_pushup',
    name: 'Pike şınav (omuz)',
    beginnerName: 'Duvara karşı şınav',
    group: MuscleGroup.push,
    needs: _none,
    howTo:
        'Kalça yukarıda, ters V pozisyonu. Başını ellerin arasına doğru indir, itip kalk.',
  ),
  Exercise(
    id: 'chair_dips',
    name: 'Sandalye dips (arka kol)',
    group: MuscleGroup.push,
    needs: _none,
    howTo:
        'Ellerin sağlam bir sandalyenin kenarında, sırtın sandalyeye yakın. Dirsekleri geriye bükerek in, itip kalk.',
  ),
  Exercise(
    id: 'db_floor_press',
    name: 'Dambıl ile yerde göğüs press',
    group: MuscleGroup.push,
    needs: _db,
    howTo:
        'Sırt üstü yat, dambılları göğüs hizasında tut. Dirsekler yere değene kadar indir, yukarı it.',
  ),
  Exercise(
    id: 'db_shoulder_press',
    name: 'Dambıl omuz press',
    group: MuscleGroup.push,
    needs: _db,
    howTo:
        'Oturarak ya da ayakta, dambılları kulak hizasından başının üstüne it, kontrollü indir.',
  ),
  Exercise(
    id: 'lateral_raise',
    name: 'Yana açış (lateral raise)',
    group: MuscleGroup.push,
    needs: _db,
    howTo:
        'Dirsekler hafif bükük, dambılları omuz hizasına kadar yana kaldır, yavaşça indir.',
  ),
  Exercise(
    id: 'bench_press',
    name: 'Bench press',
    group: MuscleGroup.push,
    needs: _gym,
    howTo:
        'Bankta yat, barı göğüs ortasına kontrollü indir ve it. Ağır kullanacaksan yanında biri olsun.',
  ),
  Exercise(
    id: 'triceps_pushdown',
    name: 'Kablo triceps pushdown',
    group: MuscleGroup.push,
    needs: _gym,
    howTo: 'Dirsekler gövdeye yapışık, halatı aşağı it, yavaşça bırak.',
  ),

  // Çekiş (sırt, ön kol)
  Exercise(
    id: 'table_row',
    name: 'Masa altı ters kürek',
    beginnerName: 'Havlu ile kapı kürek',
    group: MuscleGroup.pull,
    needs: _none,
    howTo:
        'Sağlam bir masanın altına uzan, kenarından tut ve göğsünü masaya doğru çek. (Başlangıç: kapı koluna sarılı havluyu tutup geriye yaslan ve kendini çek.)',
  ),
  Exercise(
    id: 'superman',
    name: 'Superman',
    group: MuscleGroup.pull,
    needs: _none,
    howTo:
        'Yüzüstü yat, kollar ve bacakları aynı anda hafifçe kaldır, 2 saniye tut, indir.',
  ),
  Exercise(
    id: 'reverse_snow_angel',
    name: 'Ters kar meleği',
    group: MuscleGroup.pull,
    needs: _none,
    howTo:
        'Yüzüstü, göğüs hafif kalkık. Kollarını yerden yukarıda tutarak kalçandan başının üstüne yay çizerek taşı.',
  ),
  Exercise(
    id: 'db_row',
    name: 'Tek kol dambıl row',
    group: MuscleGroup.pull,
    needs: _db,
    howTo:
        'Bir el ve diz sandalyede, sırt düz. Dambılı kalçana doğru çek, yavaşça indir. Sayı her kol için.',
  ),
  Exercise(
    id: 'db_curl',
    name: 'Dambıl biceps curl',
    group: MuscleGroup.pull,
    needs: _db,
    howTo: 'Dirsekler gövdede sabit, dambılları omuza doğru kaldır, yavaşça indir.',
  ),
  Exercise(
    id: 'lat_pulldown',
    name: 'Lat pulldown',
    group: MuscleGroup.pull,
    needs: _gym,
    howTo: 'Barı göğsünün üst kısmına çek, kürek kemiklerini sık, yavaşça bırak.',
  ),
  Exercise(
    id: 'seated_row',
    name: 'Kablo ile oturarak kürek',
    group: MuscleGroup.pull,
    needs: _gym,
    howTo: 'Sırt dik, tutacağı karnına doğru çek, omuzları geride tut.',
  ),

  // Karın / gövde
  Exercise(
    id: 'plank',
    name: 'Plank',
    beginnerName: 'Dizler üstünde plank',
    group: MuscleGroup.core,
    needs: _none,
    timed: true,
    howTo: 'Dirsekler omuz altında, vücut baştan topuğa düz. Karnını sık, nefes almaya devam et.',
  ),
  Exercise(
    id: 'dead_bug',
    name: 'Dead bug',
    group: MuscleGroup.core,
    needs: _none,
    howTo:
        'Sırt üstü, kollar yukarıda, dizler 90 derece. Belini yere bastırarak karşı kol ve bacağı uzat, geri getir, diğer taraf.',
  ),
  Exercise(
    id: 'bicycle_crunch',
    name: 'Bisiklet mekik',
    group: MuscleGroup.core,
    needs: _none,
    howTo: 'Sırt üstü, karşı dirsek ile dizi birbirine yaklaştırarak pedal çevirir gibi değiştir.',
  ),
  Exercise(
    id: 'side_plank',
    name: 'Yan plank',
    group: MuscleGroup.core,
    needs: _none,
    timed: true,
    howTo: 'Dirsek omuz altında, vücut yan ve düz. Süre her taraf için.',
  ),

  // Kardiyo
  Exercise(
    id: 'jumping_jack',
    name: 'Jumping jack',
    beginnerName: 'Adımlı jumping jack (zıplamadan)',
    group: MuscleGroup.cardio,
    needs: _none,
    timed: true,
    howTo: 'Kolları ve bacakları aynı anda açıp kapat. Başlangıçta zıplamadan yana adım at.',
  ),
  Exercise(
    id: 'mountain_climber',
    name: 'Mountain climber',
    beginnerName: 'Yavaş mountain climber',
    group: MuscleGroup.cardio,
    needs: _none,
    timed: true,
    howTo: 'Şınav pozisyonunda dizleri sırayla göğse çek.',
  ),
  Exercise(
    id: 'high_knees',
    name: 'Yerinde diz çekme',
    group: MuscleGroup.cardio,
    needs: _none,
    timed: true,
    howTo: 'Yerinde koşar gibi dizlerini kalça hizasına çek.',
  ),
];
