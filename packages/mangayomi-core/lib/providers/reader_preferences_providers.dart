import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// Draws reader content under a screen cutout.
final readerShowContentInCutoutStateProvider =
    NotifierProvider<ReaderShowContentInCutoutState, bool>(
      ReaderShowContentInCutoutState.new,
    );

class ReaderShowContentInCutoutState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.readerShowContentInCutout ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.readerShowContentInCutout = value);
  }
}

/// Prefetches reader pages ahead only on Wi-Fi.
final readerLoadAheadWifiOnlyStateProvider =
    NotifierProvider<ReaderLoadAheadWifiOnlyState, bool>(
      ReaderLoadAheadWifiOnlyState.new,
    );

class ReaderLoadAheadWifiOnlyState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.readerLoadAheadWifiOnly ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.readerLoadAheadWifiOnly = value);
  }
}

/// Shows the page actions menu on a long tap.
final readerLongTapActionsStateProvider =
    NotifierProvider<ReaderLongTapActionsState, bool>(
      ReaderLongTapActionsState.new,
    );

class ReaderLongTapActionsState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.readerLongTapActions ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.readerLongTapActions = value);
  }
}

/// Shows the vertical chapter navigator in the reader.
final readerVerticalNavigatorEnabledStateProvider =
    NotifierProvider<ReaderVerticalNavigatorEnabledState, bool>(
      ReaderVerticalNavigatorEnabledState.new,
    );

class ReaderVerticalNavigatorEnabledState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.readerVerticalNavigatorEnabled ??
        false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.readerVerticalNavigatorEnabled = value);
  }
}

/// Places the vertical chapter navigator on the left side.
final readerVerticalNavigatorOnLeftStateProvider =
    NotifierProvider<ReaderVerticalNavigatorOnLeftState, bool>(
      ReaderVerticalNavigatorOnLeftState.new,
    );

class ReaderVerticalNavigatorOnLeftState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.readerVerticalNavigatorOnLeft ??
        false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.readerVerticalNavigatorOnLeft = value);
  }
}

/// Height of the vertical chapter navigator as a fraction of the reader's
/// height, from 0.1 to 0.8; 0.35 is the normal height.
final readerVerticalNavigatorHeightStateProvider =
    NotifierProvider<ReaderVerticalNavigatorHeightState, double>(
      ReaderVerticalNavigatorHeightState.new,
    );

class ReaderVerticalNavigatorHeightState extends Notifier<double> {
  @override
  double build() {
    return settingsRepository.currentOrNull?.readerVerticalNavigatorHeight ??
        0.35;
  }

  void set(double value) {
    state = value;
    settingsRepository.update((s) => s.readerVerticalNavigatorHeight = value);
  }
}

/// Notices when some chapters have no detectable number and sort unnumbered.
/// On by default, so existing installs keep the notice.
final warnUnrecognizedChaptersStateProvider =
    NotifierProvider<WarnUnrecognizedChaptersState, bool>(
      WarnUnrecognizedChaptersState.new,
    );

class WarnUnrecognizedChaptersState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.warnUnrecognizedChapters ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.warnUnrecognizedChapters = value);
  }
}
