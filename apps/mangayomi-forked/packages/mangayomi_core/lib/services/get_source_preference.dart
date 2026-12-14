import 'package:mangayomi_core/eval/lib.dart';
import 'package:mangayomi_core/eval/model/source_preference.dart';
import 'package:mangayomi_core/models/source.dart';

List<SourcePreference> getSourcePreference({required Source source}) {
  return getCachedExtensionService(source, "").getSourcePreferences();
}
