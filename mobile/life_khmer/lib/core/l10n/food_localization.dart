import 'package:flutter/widgets.dart';

class _KnownFood {
  const _KnownFood({
    required this.aliases,
    required this.khmerName,
    required this.assetPath,
  });

  final List<String> aliases;
  final String khmerName;
  final String assetPath;
}

const _assetRoot = 'assets/images/foods';

const _knownFoods = <_KnownFood>[
  _KnownFood(
    aliases: [
      'bai sach chrouk',
      'bay sach chrouk',
      'pork with broken rice',
      'បាយសាច់ជ្រូក',
    ],
    khmerName: 'បាយសាច់ជ្រូក',
    assetPath: '$_assetRoot/bai_sach_chrouk.jpg',
  ),
  _KnownFood(
    aliases: ['fish amok', 'amok trey', 'amok trei', 'អាម៉ុកត្រី'],
    khmerName: 'អាម៉ុកត្រី',
    assetPath: '$_assetRoot/fish_amok.jpg',
  ),
  _KnownFood(
    aliases: ['kuy teav', 'kuy teav phnom penh', 'គុយទាវ'],
    khmerName: 'គុយទាវភ្នំពេញ',
    assetPath: '$_assetRoot/kuy_teav.jpg',
  ),
  _KnownFood(
    aliases: ['somlor korko', 'samlor korko', 'សម្លកកូរ'],
    khmerName: 'សម្លកកូរ',
    assetPath: '$_assetRoot/somlor_korko.jpg',
  ),
  _KnownFood(
    aliases: ['beef lok lak', 'lok lak', 'ឡុកឡាក់សាច់គោ', 'ឡុកឡាក់'],
    khmerName: 'ឡុកឡាក់សាច់គោ',
    assetPath: '$_assetRoot/beef_lok_lak.jpg',
  ),
  _KnownFood(
    aliases: ['num banh chok', 'nom banh chok', 'នំបញ្ចុក'],
    khmerName: 'នំបញ្ចុក',
    assetPath: '$_assetRoot/num_banh_chok.jpg',
  ),
  _KnownFood(
    aliases: ['khmer mango', 'fresh khmer mango', 'mango', 'ស្វាយ'],
    khmerName: 'ផ្លែស្វាយខ្មែរ',
    assetPath: '$_assetRoot/khmer_mango.jpg',
  ),
  _KnownFood(
    aliases: [
      'banana flower salad',
      'banana blossom salad',
      'gnoam chrouk',
      'trayong chek',
      'ត្រយូងចេក',
    ],
    khmerName: 'ញាំត្រយូងចេក',
    assetPath: '$_assetRoot/banana_flower_salad.jpg',
  ),
  _KnownFood(
    aliases: [
      'cha kroeung',
      'lemongrass beef stir-fry',
      'lemongrass stir-fry',
      'ឆាគ្រឿងសាច់គោ',
      'ឆាគ្រឿង',
    ],
    khmerName: 'ឆាគ្រឿងសាច់គោ',
    assetPath: '$_assetRoot/cha_kroeung.jpg',
  ),
  _KnownFood(
    aliases: [
      'cha traop dot',
      'cha traop',
      'stir-fried eggplant',
      'stir fried eggplant',
      'ឆាត្រប់សាច់ជ្រូក',
      'ឆាត្រប់',
    ],
    khmerName: 'ឆាត្រប់សាច់ជ្រូក',
    assetPath: '$_assetRoot/cha_traop_dot.jpg',
  ),
  _KnownFood(
    aliases: [
      'mee cha',
      'fried yellow noodles',
      'stir-fried yellow noodles',
      'មីឆា',
    ],
    khmerName: 'មីឆា',
    assetPath: '$_assetRoot/mee_cha.jpg',
  ),
  _KnownFood(
    aliases: [
      'samlor machu kroeung',
      'samlor machu',
      'sour lemongrass soup',
      'សម្លម្ជូរគ្រឿង',
    ],
    khmerName: 'សម្លម្ជូរគ្រឿង',
    assetPath: '$_assetRoot/samlor_machu_kroeung.jpg',
  ),
  _KnownFood(
    aliases: ['prahok ang', 'grilled prahok', 'fried prahok', 'ប្រហុកអាំង'],
    khmerName: 'ប្រហុកអាំង',
    assetPath: '$_assetRoot/prahok_ang.jpg',
  ),
  _KnownFood(
    aliases: [
      'banh chiao',
      'banh chao',
      'khmer savory crepe',
      'khmer crepe',
      'បាញ់ឆែវ',
    ],
    khmerName: 'បាញ់ឆែវ',
    assetPath: '$_assetRoot/banh_chiao.jpg',
  ),
  _KnownFood(
    aliases: ['green mango salad', 'green mango', 'niam svaay', 'ញាំស្វាយ'],
    khmerName: 'ញាំស្វាយ',
    assetPath: '$_assetRoot/green_mango_salad.jpg',
  ),
  _KnownFood(
    aliases: [
      'khmer chicken salad',
      'niam sach moan',
      'chicken salad',
      'ញាំសាច់មាន់',
    ],
    khmerName: 'ញាំសាច់មាន់',
    assetPath: '$_assetRoot/khmer_chicken_salad.jpg',
  ),
  _KnownFood(
    aliases: [
      'cha houy teuk',
      'cha huoy teuk',
      'grass jelly dessert',
      'grass jelly',
      'ឆាហយទឹក',
    ],
    khmerName: 'ឆាហយទឹក',
    assetPath: '$_assetRoot/cha_houy_teuk.jpg',
  ),
  _KnownFood(
    aliases: ['num plae ai', 'num ple ai', 'sticky rice balls', 'នំផ្លែអាយ'],
    khmerName: 'នំផ្លែអាយ',
    assetPath: '$_assetRoot/num_plae_ai.jpg',
  ),
  _KnownFood(
    aliases: [
      'chek ktis',
      'banana in coconut milk',
      'banana dessert',
      'ចេកខ្ទិះ',
    ],
    khmerName: 'ចេកខ្ទិះ',
    assetPath: '$_assetRoot/chek_ktis.jpg',
  ),
  _KnownFood(
    aliases: [
      'num chek chien',
      'noum chek chien',
      'banana fritters',
      'banana fritter',
      'នំចេកចៀន',
    ],
    khmerName: 'នំចេកចៀន',
    assetPath: '$_assetRoot/num_chek_chien.jpg',
  ),
  _KnownFood(
    aliases: ['ak ambok', 'ambok', 'pounded rice', 'អកអំបុក'],
    khmerName: 'អកអំបុក',
    assetPath: '$_assetRoot/ak_ambok.jpg',
  ),
  _KnownFood(
    aliases: ['pineapple salad', 'niam mnoas', 'ញាំម្នាស់'],
    khmerName: 'ញាំម្នាស់',
    assetPath: '$_assetRoot/pineapple_salad.jpg',
  ),
  _KnownFood(
    aliases: [
      'num ansom chek',
      'num ansom',
      'banana sticky rice cake',
      'នំអន្សមចេក',
    ],
    khmerName: 'នំអន្សមចេក',
    assetPath: '$_assetRoot/num_ansom_chek.jpg',
  ),
  _KnownFood(
    aliases: [
      'kuy teav kho',
      'dried phnom penh noodles',
      'dry phnom penh noodles',
      'គុយទាវខ',
    ],
    khmerName: 'គុយទាវខ',
    assetPath: '$_assetRoot/kuy_teav_kho.jpg',
  ),
];

_KnownFood? _knownFoodFor(String name) {
  final normalized = name.trim().toLowerCase();
  if (normalized.isEmpty) return null;
  _KnownFood? bestMatch;
  var bestLength = 0;
  for (final food in _knownFoods) {
    for (final alias in food.aliases) {
      if (normalized.contains(alias) && alias.length > bestLength) {
        bestMatch = food;
        bestLength = alias.length;
      }
    }
  }
  return bestMatch;
}

String? knownFoodKhmerName(String name) => _knownFoodFor(name)?.khmerName;

String? knownFoodAssetPath(String name) => _knownFoodFor(name)?.assetPath;

String localizedFoodName(
  BuildContext context, {
  required String name,
  String? nameKm,
}) {
  if (Localizations.localeOf(context).languageCode != 'km') return name;
  final khmer = nameKm?.trim();
  if (khmer != null && khmer.isNotEmpty) return khmer;
  return knownFoodKhmerName(name) ?? name;
}
