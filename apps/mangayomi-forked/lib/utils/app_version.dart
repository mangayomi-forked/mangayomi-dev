/// The running app's own version, split from `version:` in `pubspec.yaml` the
/// way it is written there: the part before `+` is [appVersion], the number
/// after it is [appBuild]. Both move together, so nothing here repeats them.
///
/// Named without Flutter's own `appBuildNumber`, which shares the import in
/// several screens.
const String appVersion = '1.0.0-alpha.1';
const String appBuild = '1';
