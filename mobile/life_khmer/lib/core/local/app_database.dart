import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class CachedFoods extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class CachedDashboards extends Table {
  TextColumn get userId => text()();
  TextColumn get payload => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId};
}

@DriftDatabase(tables: [CachedFoods, CachedDashboards])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  Future<void> replaceCachedFoods(
    List<({String id, String payload})> entries,
  ) async {
    await transaction(() async {
      await delete(cachedFoods).go();
      await batch((batch) {
        for (final entry in entries) {
          batch.insert(
            cachedFoods,
            CachedFoodsCompanion.insert(
              id: entry.id,
              payload: entry.payload,
              updatedAt: DateTime.now(),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      });
    });
  }

  Future<List<CachedFood>> getCachedFoods() =>
      (select(cachedFoods)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Future<void> putCachedDashboard(String userId, String payload) {
    return into(cachedDashboards).insertOnConflictUpdate(
      CachedDashboardsCompanion.insert(
        userId: userId,
        payload: payload,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<CachedDashboard?> getCachedDashboard(String userId) {
    return (select(
      cachedDashboards,
    )..where((t) => t.userId.equals(userId))).getSingleOrNull();
  }

  Future<void> clearPrivateCaches() => delete(cachedDashboards).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'life_khmer.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
