import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/services/fetch_sources_list.dart';

/// One repository's listing of an extension.
class ExtensionOffer {
  const ExtensionOffer(this.repo, this.listing);

  final Repo repo;
  final Source listing;
}

/// The update to offer for [installed] among [offers], or null when none is
/// newer than what is installed.
///
/// The repository it was installed from decides: only a build it offers is an
/// update. Any repository can list an extension under the same id, and
/// nothing tells a fork from an impostor listing it, so a build only another
/// repository has is neither installed nor offered: taking it would move the
/// extension to a repository it was not installed from. An extension with no
/// recorded repository has none to protect and takes the newest build
/// anywhere, as it always did.
ExtensionOffer? chooseUpdate(
  Source installed,
  Iterable<ExtensionOffer> offers,
) {
  final installedVersion = installed.version ?? '';
  final newer = [
    for (final offer in offers)
      if (compareVersions(installedVersion, offer.listing.version ?? '') < 0)
        offer,
  ];
  if (newer.isEmpty) return null;
  final origin = installed.repo;
  if (origin == null) return _newest(newer);
  final fromOrigin = [
    for (final offer in newer)
      if (isSameRepo(offer.repo, origin)) offer,
  ];
  return fromOrigin.isEmpty ? null : _newest(fromOrigin);
}

ExtensionOffer _newest(List<ExtensionOffer> offers) => offers.reduce(
  (a, b) =>
      compareVersions(a.listing.version ?? '', b.listing.version ?? '') < 0
      ? b
      : a,
);

/// The repositories to ask, in order, to update or reinstall [installed]
/// from [repos] (those added for its kind).
///
/// The one it was installed from, when it is still in the list; otherwise
/// every repository, since only it knows where the extension lives now.
/// Reinstalling an extension whose code is missing ([anyVersion]) may ask the
/// others too, as installing does.
List<Repo> reposForUpdate(
  List<Repo> repos,
  Source installed, {
  required bool anyVersion,
}) {
  final origin = installed.repo;
  final target = origin == null
      ? null
      : repos.where((r) => isSameRepo(r, origin)).firstOrNull;
  if (target == null) return repos;
  if (!anyVersion) return [target];
  return [target, ...repos.where((r) => !isSameRepo(r, target))];
}

/// The addresses extensions were installed from that [repos] no longer has,
/// when it matters: another repository offers such an extension an update
/// this list would otherwise never see. A repository can move, and its old
/// address then still names the new one.
Set<String> movedOriginCandidates(
  Iterable<Source> installed,
  List<Repo> repos,
  Map<int, List<ExtensionOffer>> offers,
) {
  final candidates = <String>{};
  for (final source in installed) {
    final origin = source.repo;
    final url = origin?.jsonUrl ?? '';
    if (url.isEmpty || repos.any((r) => isSameRepo(r, origin))) continue;
    final newerAnywhere = (offers[source.id] ?? const []).any(
      (offer) =>
          compareVersions(
            source.version ?? '',
            offer.listing.version ?? '',
          ) <
          0,
    );
    if (newerAnywhere) candidates.add(url);
  }
  return candidates;
}
