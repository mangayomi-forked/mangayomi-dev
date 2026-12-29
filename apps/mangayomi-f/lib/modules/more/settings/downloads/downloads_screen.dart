import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/utils/file_picker_directory.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/modules/library/providers/file_scanner.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi/modules/more/settings/downloads/providers/auto_download_provider.dart';
import 'package:mangayomi_core/modules/more/settings/downloads/providers/downloads_state_provider.dart';
import 'package:mangayomi_core/repositories/category_repository.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi_core/utils/local_directory_access.dart';
import 'package:numberpicker/numberpicker.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:path/path.dart' as p;

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  /// The categories to pick for automatic downloads, every media type
  /// together, in the order the library shows them.
  List<(int, String, String)> _downloadCategoryChoices() {
    final l10n = l10nLocalizations(context)!;
    final categories = categoryRepository.getAll()
      ..sort((a, b) {
        final byType = a.forItemType.index.compareTo(b.forItemType.index);
        return byType != 0 ? byType : (a.pos ?? 0).compareTo(b.pos ?? 0);
      });
    return [
      for (final c in categories)
        (
          c.id!,
          c.name ?? '',
          switch (c.forItemType) {
            ItemType.manga => l10n.manga,
            ItemType.anime => l10n.anime,
            ItemType.novel => l10n.novel,
          },
        ),
    ];
  }

  String _categoryNamesLabel(
    List<(int, String, String)> choices,
    List<int> picked,
    String empty,
  ) {
    final names = [
      for (final (id, name, _) in choices)
        if (picked.contains(id)) name,
    ];
    return names.isEmpty ? empty : names.join(', ');
  }

  Future<List<int>?> _showDownloadCategoriesDialog({
    required String title,
    required List<(int, String, String)> choices,
    required List<int> selected,
  }) {
    final picked = selected.toSet();
    final l10n = l10nLocalizations(context)!;
    return showDialog<List<int>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: context.width(0.8),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (id, name, type) in choices)
                    CheckboxListTile(
                      value: picked.contains(id),
                      title: Text(name),
                      subtitle: Text(
                        type,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.secondaryColor,
                        ),
                      ),
                      onChanged: (v) => setDialogState(
                        () => v == true ? picked.add(id) : picked.remove(id),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, picked.toList()),
              child: Text(l10n.ok),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saveAsCBZArchiveState = ref.watch(saveAsCBZArchiveStateProvider);
    final deleteDownloadAfterReading = ref.watch(
      deleteDownloadAfterReadingStateProvider,
    );
    final deleteAfterReadingSlot = ref.watch(
      deleteAfterReadingSlotStateProvider,
    );
    final deleteBookmarked = ref.watch(
      deleteBookmarkedAfterReadingStateProvider,
    );
    final onlyOnWifiState = ref.watch(onlyOnWifiStateProvider);
    final concurrentDownloads = ref.watch(concurrentDownloadsStateProvider);
    final allowConcurrentDownloads = ref.watch(
      allowConcurrentDownloadsStateProvider,
    );
    final downloadDelaySeconds = ref.watch(downloadDelaySecondsStateProvider);
    final downloadAhead = ref.watch(downloadAheadWhileReadingStateProvider);
    final localFolders = ref.watch(localFoldersStateProvider);
    final downloadLocation = ref.watch(downloadLocationStateProvider);
    final downloadNew = ref.watch(downloadNewChaptersProvider);
    final downloadNewIn = ref.watch(downloadNewChaptersCategoriesProvider);
    final downloadNewNotIn = ref.watch(
      downloadNewChaptersExcludedCategoriesProvider,
    );
    final downloadChoices = _downloadCategoryChoices();
    final l10n = l10nLocalizations(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n!.downloads)),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: Column(
          children: [
            SwitchListTile(
              value: onlyOnWifiState,
              title: Text(l10n.only_on_wifi),
              onChanged: (value) {
                ref.read(onlyOnWifiStateProvider.notifier).set(value);
              },
            ),
            SwitchListTile(
              value: saveAsCBZArchiveState,
              title: Text(l10n.save_as_cbz_archive),
              onChanged: (value) {
                ref.read(saveAsCBZArchiveStateProvider.notifier).set(value);
              },
            ),
            SwitchListTile(
              value: deleteDownloadAfterReading,
              title: Text(l10n.delete_download_after_reading),
              onChanged: (value) {
                ref
                    .read(deleteDownloadAfterReadingStateProvider.notifier)
                    .set(value);
              },
            ),
            if (deleteDownloadAfterReading) ...[
              ListTile(
                title: const Text('Delete the download of'),
                subtitle: Text(
                  deleteAfterReadingSlot == 0
                      ? 'The chapter just read'
                      : '$deleteAfterReadingSlot chapters back',
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
                onTap: () async {
                  final picked = await showDialog<int>(
                    context: context,
                    builder: (dialogContext) => SimpleDialog(
                      title: const Text('Delete the download of'),
                      children: [
                        for (var n = 0; n <= 4; n++)
                          SimpleDialogOption(
                            onPressed: () => Navigator.pop(dialogContext, n),
                            child: Text(
                              n == 0
                                  ? 'The chapter just read'
                                  : '$n chapters back',
                            ),
                          ),
                      ],
                    ),
                  );
                  if (picked == null) return;
                  ref
                      .read(deleteAfterReadingSlotStateProvider.notifier)
                      .set(picked);
                },
              ),
              SwitchListTile(
                value: deleteBookmarked,
                title: const Text('Also delete bookmarked chapters'),
                subtitle: const Text(
                  'Bookmarked chapters are kept offline otherwise.',
                ),
                onChanged: (value) {
                  ref
                      .read(deleteBookmarkedAfterReadingStateProvider.notifier)
                      .set(value);
                },
              ),
            ],
            SwitchListTile(
              value: downloadNew,
              title: Text(l10n.download_new_chapters),
              subtitle: Text(l10n.download_new_chapters_info),
              onChanged: (value) {
                ref.read(downloadNewChaptersProvider.notifier).set(value);
              },
            ),
            if (downloadNew && downloadChoices.isNotEmpty) ...[
              ListTile(
                title: Text(l10n.download_new_chapters_in_categories),
                subtitle: Text(
                  _categoryNamesLabel(
                    downloadChoices,
                    downloadNewIn,
                    l10n.every_category,
                  ),
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
                onTap: () async {
                  final picked = await _showDownloadCategoriesDialog(
                    title: l10n.download_new_chapters_in_categories,
                    choices: downloadChoices,
                    selected: downloadNewIn,
                  );
                  if (picked == null) return;
                  ref
                      .read(downloadNewChaptersCategoriesProvider.notifier)
                      .set(picked);
                },
              ),
              ListTile(
                title: Text(l10n.download_new_chapters_not_in_categories),
                subtitle: Text(
                  _categoryNamesLabel(
                    downloadChoices,
                    downloadNewNotIn,
                    l10n.none,
                  ),
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
                onTap: () async {
                  final picked = await _showDownloadCategoriesDialog(
                    title: l10n.download_new_chapters_not_in_categories,
                    choices: downloadChoices,
                    selected: downloadNewNotIn,
                  );
                  if (picked == null) return;
                  ref
                      .read(
                        downloadNewChaptersExcludedCategoriesProvider.notifier,
                      )
                      .set(picked);
                },
              ),
            ],
            ListTile(
              onTap: () {
                int currentAhead = downloadAhead;
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text('Download ahead while reading'),
                      content: StatefulBuilder(
                        builder: (context, setState) => SizedBox(
                          height: 200,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              NumberPicker(
                                value: currentAhead,
                                minValue: 0,
                                maxValue: 10,
                                step: 1,
                                haptics: true,
                                textMapper: (numberText) => numberText,
                                onChanged: (value) =>
                                    setState(() => currentAhead = value),
                              ),
                            ],
                          ),
                        ),
                      ),
                      actions: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                context.l10n.cancel,
                                style: TextStyle(color: context.primaryColor),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(
                                      downloadAheadWhileReadingStateProvider
                                          .notifier,
                                    )
                                    .set(currentAhead);
                                Navigator.pop(context);
                              },
                              child: Text(
                                context.l10n.ok,
                                style: TextStyle(color: context.primaryColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
              title: const Text('Download ahead while reading'),
              subtitle: Text(
                downloadAhead == 0
                    ? 'Off. Only the chapters queued by hand are downloaded.'
                    : '$downloadAhead unread chapters after the one being read',
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            SwitchListTile(
              value: allowConcurrentDownloads,
              title: Text(l10n.allow_concurrent_downloads),
              subtitle: Text(l10n.allow_concurrent_downloads_subtitle),
              onChanged: (value) {
                ref
                    .read(allowConcurrentDownloadsStateProvider.notifier)
                    .set(value);
              },
            ),
            if (allowConcurrentDownloads)
              ListTile(
                onTap: () {
                  int currentIntValue = concurrentDownloads;
                  showDialog(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: Text(context.l10n.concurrent_downloads),
                        content: StatefulBuilder(
                          builder: (context, setState) => SizedBox(
                            height: 200,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                NumberPicker(
                                  value: currentIntValue,
                                  minValue: 1,
                                  maxValue: 255,
                                  step: 1,
                                  haptics: true,
                                  textMapper: (numberText) => numberText,
                                  onChanged: (value) =>
                                      setState(() => currentIntValue = value),
                                ),
                              ],
                            ),
                          ),
                        ),
                        actions: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () async {
                                  Navigator.pop(context);
                                },
                                child: Text(
                                  context.l10n.cancel,
                                  style: TextStyle(color: context.primaryColor),
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  ref
                                      .read(
                                        concurrentDownloadsStateProvider
                                            .notifier,
                                      )
                                      .set(currentIntValue);
                                  Navigator.pop(context);
                                },
                                child: Text(
                                  context.l10n.ok,
                                  style: TextStyle(color: context.primaryColor),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
                title: Text(context.l10n.concurrent_downloads),
                subtitle: Text(
                  "$concurrentDownloads",
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
              ),
            ListTile(
              onTap: () {
                int currentDelay = downloadDelaySeconds;
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: Text(context.l10n.download_delay),
                      content: StatefulBuilder(
                        builder: (context, setState) => SizedBox(
                          height: 200,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              NumberPicker(
                                value: currentDelay,
                                minValue: 0,
                                maxValue: 120,
                                step: 1,
                                haptics: true,
                                textMapper: (numberText) => numberText,
                                onChanged: (value) =>
                                    setState(() => currentDelay = value),
                              ),
                            ],
                          ),
                        ),
                      ),
                      actions: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                context.l10n.cancel,
                                style: TextStyle(color: context.primaryColor),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                ref
                                    .read(
                                      downloadDelaySecondsStateProvider
                                          .notifier,
                                    )
                                    .set(currentDelay);
                                Navigator.pop(context);
                              },
                              child: Text(
                                context.l10n.ok,
                                style: TextStyle(color: context.primaryColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
              title: Text(context.l10n.download_delay),
              subtitle: Text(
                downloadDelaySeconds == 0
                    ? l10n.download_delay_subtitle
                    : "$downloadDelaySeconds s (+ jitter)",
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            ListTile(
              onTap: () async {
                final result =
                    await LocalDirectoryAccess.pickDirectory() ??
                    await pickDirectoryPath(
                      linuxOptions: const LinuxOptions(lockParentWindow: true),
                    );
                if (result != null) {
                  ref.read(downloadLocationStateProvider.notifier).set(result);
                }
              },
              title: Text(l10n.download_location),
              subtitle: Text(
                downloadLocation.$2.isEmpty
                    ? downloadLocation.$1
                    : downloadLocation.$2,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            ListTile(
              onTap: () async {
                final result =
                    await LocalDirectoryAccess.pickDirectory() ??
                    await pickDirectoryPath(
                      linuxOptions: const LinuxOptions(lockParentWindow: true),
                    );
                if (result != null) {
                  if (!context.mounted) return;
                  final name = await _showLocalFolderNameDialog(
                    context,
                    LocalFolder.fromPath(path: result).name ??
                        p.basename(result),
                  );
                  if (name == null || name.trim().isEmpty) return;
                  final temp = localFolders.toList();
                  temp.add(LocalFolder(name: name.trim(), path: result));
                  ref.read(localFoldersStateProvider.notifier).set(temp);
                }
              },
              title: Text(context.l10n.add_local_folder),
            ),
            ListTile(
              onTap: () async => ref.read(scanLocalLibraryProvider.future),
              title: Text(context.l10n.rescan_local_folder),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Text(
                          context.l10n.local_folder,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const Spacer(),
                        IconButton.outlined(
                          tooltip: context.l10n.local_folder_structure,
                          onPressed: () => _showHelpDialog(context),
                          icon: const Icon(Icons.question_mark),
                        ),
                      ],
                    ),
                  ),
                  FutureBuilder<LocalFolder?>(
                    future: getDefaultLocalFolder(),
                    builder: (context, snapshot) => Column(
                      children: [
                        if (snapshot.data?.path != null)
                          _buildLocalFolder(
                            l10n,
                            localFolders,
                            snapshot.data!,
                            isDefault: true,
                          ),
                        ...localFolders.map(
                          (e) => _buildLocalFolder(l10n, localFolders, e),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showLocalFolderNameDialog(
    BuildContext context,
    String initialName,
  ) async {
    final controller = TextEditingController(text: initialName);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.name),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: context.l10n.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    final data = (
      "LocalFolder",
      [
        (
          "MangaName",
          [
            ("cover.jpg", Icons.image_outlined),
            (
              "Chapter1",
              [
                ("Page1.jpg", Icons.image_outlined),
                ("Page2.jpeg", Icons.image_outlined),
                ("Page3.png", Icons.image_outlined),
                ("Page4.webp", Icons.image_outlined),
              ],
            ),
            ("Chapter2.cbz", Icons.folder_zip_outlined),
            ("Chapter3.zip", Icons.folder_zip_outlined),
            ("Chapter4.cbt", Icons.folder_zip_outlined),
            ("Chapter5.tar", Icons.folder_zip_outlined),
          ],
        ),
        (
          "AnimeName",
          [
            ("cover.jpg", Icons.image_outlined),
            ("Episode1.mp4", Icons.video_file_outlined),
            (
              "Episode1_subtitles",
              [
                ("en.srt", Icons.subtitles_outlined),
                ("de.srt", Icons.subtitles_outlined),
              ],
            ),
            ("Episode2.mov", Icons.video_file_outlined),
            ("Episode3.avi", Icons.video_file_outlined),
            ("Episode4.flv", Icons.video_file_outlined),
            ("Episode5.wmv", Icons.video_file_outlined),
            ("Episode6.mpeg", Icons.video_file_outlined),
            ("Episode7.mkv", Icons.video_file_outlined),
          ],
        ),
        (
          "NovelName",
          [
            ("cover.jpg", Icons.image_outlined),
            ("NovelName.epub", Icons.book_outlined),
          ],
        ),
      ],
    );

    Widget buildSubFolder((String, dynamic) data, int level) {
      if (data.$2 is List) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  for (int i = 1; i < level; i++)
                    const WidgetSpan(child: SizedBox(width: 20)),
                  if (level > 0)
                    WidgetSpan(child: Icon(Icons.subdirectory_arrow_right)),
                  WidgetSpan(child: Icon(Icons.folder)),
                  const WidgetSpan(child: SizedBox(width: 5)),
                  TextSpan(text: data.$1),
                ],
              ),
            ),
            ...(data.$2 as List<(String, dynamic)>).map(
              (e) => buildSubFolder(e, level + 1),
            ),
          ],
        );
      }
      return Text.rich(
        TextSpan(
          children: [
            for (int i = 1; i < level; i++)
              const WidgetSpan(child: SizedBox(width: 20)),
            if (level > 0)
              WidgetSpan(child: Icon(Icons.subdirectory_arrow_right)),
            WidgetSpan(child: Icon(data.$2 as IconData)),
            const WidgetSpan(child: SizedBox(width: 5)),
            TextSpan(text: data.$1),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(context.l10n.local_folder_structure),
              content: SizedBox(
                width: context.width(0.6),
                height: context.height(0.8),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: SingleChildScrollView(child: buildSubFolder(data, 0)),
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: Text(context.l10n.cancel),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildLocalFolder(
    AppLocalizations l10n,
    List<LocalFolder> localFolders,
    LocalFolder folder, {
    bool isDefault = false,
  }) {
    final folderName = folder.name ?? "";
    final folderPath = folder.path ?? "";
    return Card(
      key: Key('folder_${folderName}_${folderPath.hashCode}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary
                  .withValues(alpha: 0.12),
              child: Icon(
                isDefault ? Icons.home_outlined : Icons.folder_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        fit: FlexFit.loose,
                        child: Text(
                          folderName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isDefault)
                        _buildFolderLabel(l10n.default0)
                      else
                        _buildFolderLabel(l10n.custom),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    folderPath,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (!isDefault)
              IconButton(
                tooltip: l10n.delete,
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: Text(l10n.delete),
                        content: Text("$folderName\n$folderPath"),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Text(l10n.cancel),
                          ),
                          TextButton(
                            onPressed: () {
                              final temp = localFolders.toList();
                              temp.removeWhere(
                                (element) =>
                                    element.name == folder.name &&
                                    element.path == folder.path,
                              );
                              ref
                                  .read(localFoldersStateProvider.notifier)
                                  .set(temp);
                              Navigator.pop(context);
                            },
                            child: Text(l10n.ok),
                          ),
                        ],
                      );
                    },
                  );
                },
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderLabel(String label) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 58, maxWidth: 82),
      child: Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    );
  }
}
