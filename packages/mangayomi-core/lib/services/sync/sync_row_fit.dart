// Fits a local row to the sync protocol's field limits before upload.
// Mirrors the field schema and fitSyncRow in mangayomi_sync's validation.dart;
// the core package cannot depend on that app package, so the limits used for
// uploads live here until the protocol schema is shared from one place.

const _maxLink = 65536;
const _maxCategoriesPerManga = 200;

enum _Kind {
  clientId,
  integer,
  number,
  boolean,
  text,
  itemType,
  status,
  trackStatus,
  texts,
  clientIds,
  webUrl,
}

/// What [fitSyncRow] does with a value over its field's limit.
enum _Fit {
  /// Nothing: the row cannot be sent.
  refuse,

  /// Shortens it. For text that is only shown.
  clip,

  /// Leaves it out. For an optional address, such as a cover.
  drop,
}

class _Field {
  const _Field(
    this.name,
    this.kind, {
    this.max = 0,
    this.fit = _Fit.refuse,
  });

  final String name;
  final _Kind kind;

  /// Longest text, or most entries in a list.
  final int max;

  final _Fit fit;

  bool fits(String text) =>
      text.length <= max &&
      (kind != _Kind.webUrl ||
          text.isEmpty ||
          RegExp(r'^https?://').hasMatch(text));
}

const _clientId = _Field('clientId', _Kind.clientId, fit: _Fit.refuse);
const _mangaClientId = _Field(
  'mangaClientId',
  _Kind.clientId,
  fit: _Fit.refuse,
);
const _updatedAt = _Field('updatedAt', _Kind.number, fit: _Fit.refuse);
const _itemType = _Field('itemType', _Kind.itemType, fit: _Fit.refuse);

const _fields = <String, List<_Field>>{
  'categories': [
    _clientId,
    _Field('name', _Kind.text, max: 200, fit: _Fit.clip),
    _Field('forItemType', _Kind.itemType),
    _Field('pos', _Kind.integer),
    _Field('hide', _Kind.boolean),
    _Field('shouldUpdate', _Kind.boolean),
    _updatedAt,
  ],
  'manga': [
    _clientId,
    _Field('source', _Kind.text, max: 200),
    _Field('sourceId', _Kind.integer),
    _Field('link', _Kind.text, max: _maxLink),
    _itemType,
    _Field('name', _Kind.text, max: 500, fit: _Fit.clip),
    _Field('imageUrl', _Kind.text, max: _maxLink, fit: _Fit.drop),
    _Field('description', _Kind.text, max: 10000, fit: _Fit.clip),
    _Field('author', _Kind.text, max: 500, fit: _Fit.clip),
    _Field('artist', _Kind.text, max: 500, fit: _Fit.clip),
    _Field('status', _Kind.status),
    _Field('genre', _Kind.texts, max: 100, fit: _Fit.clip),
    _Field('lang', _Kind.text, max: 20),
    _Field('lastUpdate', _Kind.number),
    _Field('favorite', _Kind.boolean),
    _Field('dateAdded', _Kind.number),
    _Field('lastRead', _Kind.number),
    _Field('isLocalArchive', _Kind.boolean),
    _Field('customCoverFromTracker', _Kind.text, max: _maxLink, fit: _Fit.drop),
    _Field('smartUpdateDays', _Kind.integer),
    _Field(
      'categoryClientIds',
      _Kind.clientIds,
      max: _maxCategoriesPerManga,
      fit: _Fit.clip,
    ),
    _updatedAt,
  ],
  'chapters': [
    _clientId,
    _mangaClientId,
    _Field('name', _Kind.text, max: 500, fit: _Fit.clip),
    _Field('url', _Kind.text, max: _maxLink),
    _Field('scanlator', _Kind.text, max: 200, fit: _Fit.clip),
    _Field('dateUpload', _Kind.number),
    _Field('isFiller', _Kind.boolean),
    _Field('thumbnailUrl', _Kind.text, max: _maxLink, fit: _Fit.drop),
    _Field('description', _Kind.text, max: 5000, fit: _Fit.clip),
    _Field('downloadSize', _Kind.integer),
    _Field('duration', _Kind.integer),
    _Field('isRead', _Kind.boolean),
    _Field('isBookmarked', _Kind.boolean),
    _Field('lastPageRead', _Kind.text, max: 50),
    _updatedAt,
  ],
  'tracks': [
    _clientId,
    _mangaClientId,
    _Field('syncId', _Kind.integer),
    _Field('mediaId', _Kind.integer),
    _Field('libraryId', _Kind.integer),
    _Field('title', _Kind.text, max: 500, fit: _Fit.clip),
    _Field('lastChapterRead', _Kind.number),
    _Field('totalChapter', _Kind.integer),
    _Field('score', _Kind.number),
    _Field('status', _Kind.trackStatus),
    _Field('startedReadingDate', _Kind.number),
    _Field('finishedReadingDate', _Kind.number),
    _Field('trackingUrl', _Kind.webUrl, max: _maxLink, fit: _Fit.drop),
    _itemType,
    _updatedAt,
  ],
  'histories': [
    _clientId,
    _mangaClientId,
    _Field('chapterClientId', _Kind.clientId),
    _itemType,
    _Field('date', _Kind.number),
    _Field('readingTimeSeconds', _Kind.integer),
    _updatedAt,
  ],
  'updates': [
    _clientId,
    _mangaClientId,
    _Field('chapterName', _Kind.text, max: 500, fit: _Fit.clip),
    _Field('date', _Kind.number),
    _updatedAt,
  ],
};

/// [row] of [entity] made to pass the sync request checks: text that is only
/// shown is shortened, an optional address over its limit left out. A value
/// that cannot change without changing what it means cannot be made to fit:
/// then `row` is null and `tooLong` names its field.
({Map<String, dynamic>? row, String? tooLong}) fitSyncRow(
  String entity,
  Map<String, dynamic> row,
) {
  final fields = _fields[entity];
  if (fields == null) throw ArgumentError.value(entity, 'entity');
  Map<String, dynamic>? fitted;
  Map<String, dynamic> edit() => fitted ??= Map.of(row);
  for (final field in fields) {
    final value = row[field.name];
    switch ((field.kind, value)) {
      case (_Kind.text || _Kind.webUrl, final String text)
          when !field.fits(text):
        switch (field.fit) {
          case _Fit.refuse:
            return (row: null, tooLong: field.name);
          case _Fit.clip:
            edit()[field.name] = _clip(text, field.max);
          case _Fit.drop:
            edit()[field.name] = null;
        }
      case (_Kind.texts, final List texts)
          when texts.any((e) => e is String && e.length > field.max):
        edit()[field.name] = [
          for (final e in texts) e is String ? _clip(e, field.max) : e,
        ];
      case (_Kind.clientIds, final List ids) when ids.length > field.max:
        edit()[field.name] = ids.sublist(0, field.max);
      default:
    }
  }
  return (row: fitted ?? row, tooLong: null);
}

/// [text] cut to [max] code units, never between the two halves of a
/// character outside the basic plane.
String _clip(String text, int max) {
  if (text.length <= max) return text;
  var end = max;
  final last = text.codeUnitAt(end - 1);
  if (last >= 0xD800 && last <= 0xDBFF) end -= 1;
  return text.substring(0, end);
}
