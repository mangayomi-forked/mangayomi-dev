// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_tracker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LocalTracker)
final localTrackerProvider = LocalTrackerFamily._();

final class LocalTrackerProvider extends $NotifierProvider<LocalTracker, void> {
  LocalTrackerProvider._({
    required LocalTrackerFamily super.from,
    required ({int syncId, ItemType? itemType, dynamic widgetRef})
    super.argument,
  }) : super(
         retry: null,
         name: r'localTrackerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$localTrackerHash();

  @override
  String toString() {
    return r'localTrackerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  LocalTracker create() => LocalTracker();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LocalTrackerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$localTrackerHash() => r'7a1d0c2f9b3e4d5a6c7b8e9f0a1b2c3d4e5f6a7b';

final class LocalTrackerFamily extends $Family
    with
        $ClassFamilyOverride<
          LocalTracker,
          void,
          void,
          void,
          ({int syncId, ItemType? itemType, dynamic widgetRef})
        > {
  LocalTrackerFamily._()
    : super(
        retry: null,
        name: r'localTrackerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LocalTrackerProvider call({
    required int syncId,
    required ItemType? itemType,
    required dynamic widgetRef,
  }) => LocalTrackerProvider._(
    argument: (syncId: syncId, itemType: itemType, widgetRef: widgetRef),
    from: this,
  );

  @override
  String toString() => r'localTrackerProvider';
}

abstract class _$LocalTracker extends $Notifier<void> {
  late final _$args =
      ref.$arg as ({int syncId, ItemType? itemType, dynamic widgetRef});
  int get syncId => _$args.syncId;
  ItemType? get itemType => _$args.itemType;
  dynamic get widgetRef => _$args.widgetRef;

  void build({
    required int syncId,
    required ItemType? itemType,
    required dynamic widgetRef,
  });
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    element.handleCreate(
      ref,
      () => build(
        syncId: _$args.syncId,
        itemType: _$args.itemType,
        widgetRef: _$args.widgetRef,
      ),
    );
  }
}
