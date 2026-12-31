import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Core local SQLite database powered by Drift.
///
/// No feature tables are registered yet; feature modules will register their
/// tables here as they are implemented.
@DriftDatabase()
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'caresync_db',
      native: const DriftNativeOptions(shareAcrossIsolates: true),
    );
  }
}
