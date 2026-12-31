import 'package:caresync/bootstrap.dart';
import 'package:caresync/core/config/app_flavor.dart';

/// Default entrypoint delegating to the flavor defined by `APP_ENV` (or `dev`
/// when omitted). Prefer `lib/main_dev.dart`, `lib/main_staging.dart`, or
/// `lib/main_prod.dart` when running explicitly.
Future<void> main() {
  const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  return bootstrap(flavor: AppFlavor.fromString(rawEnv));
}
