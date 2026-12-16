import 'package:d4rt/d4rt.dart';
import 'package:mangayomi_core/eval/dart/bridge/document.dart';
import 'package:mangayomi_core/eval/dart/bridge/element.dart';
import 'package:mangayomi_core/eval/dart/bridge/filter.dart';
import 'package:mangayomi_core/eval/dart/bridge/http.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_chapter.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_manga.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_pages.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_provider.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_source.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_status.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_track.dart';
import 'package:mangayomi_core/eval/dart/bridge/m_video.dart';
import 'package:mangayomi_core/eval/dart/bridge/source_preference.dart';
import 'package:mangayomi_core/eval/model/m_source.dart';

class RegistrerBridge {
  static void registerBridge(D4rt interpreter, {MSource? source}) {
    MDocumentBridge().registerBridgedClasses(interpreter);
    MElementBridge().registerBridgedClasses(interpreter);
    FilterBridge().registerBridgedClasses(interpreter);
    HttpBridge(source: source).registerBridgedClasses(interpreter);
    MMangaBridge().registerBridgedClasses(interpreter);
    MChapterBridge().registerBridgedClasses(interpreter);
    MPagesBridge().registerBridgedClasses(interpreter);
    MProviderBridged().registerBridgedClasses(interpreter);
    MSourceBridge().registerBridgedClasses(interpreter);
    MStatusBridge().registerBridgedEnum(interpreter);
    MTrackBridge().registerBridgedClasses(interpreter);
    MVideoBridge().registerBridgedClasses(interpreter);
    SourcePreferenceBridge().registerBridgedClasses(interpreter);
  }
}
