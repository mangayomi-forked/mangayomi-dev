/// The running app's own version, split from `version:` in `pubspec.yaml` the
/// way it is written there.
///
/// Both halves live here so a release moves them together: `1.0.0-alpha.1+1`
/// in `pubspec.yaml` is [appVersion] `1.0.0-alpha.1` and [appBuild] `1`.
///
/// Named without Flutter's own `appBuildNumber`, which shares the import in
/// several screens.
const String appVersion = '1.0.0-alpha.1';
const String appBuild = '1';
