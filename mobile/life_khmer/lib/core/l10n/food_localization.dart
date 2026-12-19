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
];

_KnownFood? _knownFoodFor(String name) {
  final normalized = name.trim().toLowerCase();
  if (normalized.isEmpty) return null;
  for (final food in _knownFoods) {
    for (final alias in food.aliases) {
      if (normalized.contains(alias)) return food;
    }
  }
  return null;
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
