import 'package:mangayomi_core/eval/lib.dart';
import 'package:mangayomi_core/models/source.dart';

List<dynamic> getFilterList({required Source source}) {
  return getCachedExtensionService(source, "").getFilterList().filters;
}
