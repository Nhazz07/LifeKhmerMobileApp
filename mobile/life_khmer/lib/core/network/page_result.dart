class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.hasNext,
  });

  factory PageResult.fromJson(
    dynamic value,
    T Function(Map<String, dynamic> json) mapper,
  ) {
    final map = value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
    final rawContent = map['content'];
    final items = <T>[];
    if (rawContent is List) {
      for (final entry in rawContent) {
        if (entry is Map) {
          items.add(mapper(Map<String, dynamic>.from(entry)));
        }
      }
    }
    final page = _toInt(map['number'] ?? map['page']);
    final size = _toInt(map['size']);
    final totalPages = _toInt(map['totalPages']);
    final hasNext = map['last'] is bool
        ? !(map['last'] as bool)
        : page + 1 < totalPages;
    return PageResult(
      items: items,
      page: page,
      size: size,
      totalElements: _toInt(map['totalElements']),
      totalPages: totalPages,
      hasNext: hasNext,
    );
  }

  final List<T> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool hasNext;

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
