/// The running app's own version, in the same shape `version:` in
/// `pubspec.yaml` gives the plugin it used to ask.
///
/// Both halves live here so a release moves them together: `1.0.0-alpha+1`
/// in `pubspec.yaml` is [appVersion] `1.0.0-alpha` and [appBuildNumber] `1`.
const String appVersion = '1.0.0-alpha';
const String appBuildNumber = '1';
