import 'package:mangayomi_core/utils/app_version.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'get_package_info.g.dart';

@riverpod
Future<String> getPackageInfo(Ref ref) async {
  return appVersion;
}
