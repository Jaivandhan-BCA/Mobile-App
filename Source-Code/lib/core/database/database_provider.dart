import 'package:caresync/core/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the singleton [AppDatabase] instance and disposes it when the
/// enclosing [ProviderContainer] is destroyed.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
