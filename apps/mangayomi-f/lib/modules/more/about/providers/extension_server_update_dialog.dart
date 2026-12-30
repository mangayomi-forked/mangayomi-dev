import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/extension_server_update.dart';

/// Offers a newer M-Extension-Server release with the app's Material dialog
/// style. A tap beside the dialog does not close it while updating.
Future<void> showExtensionServerUpdatePrompt(
  BuildContext context,
  ExtensionServerUpdate update,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ExtensionServerUpdateDialog(update: update),
  );
}

class ExtensionServerUpdateDialog extends ConsumerStatefulWidget {
  final ExtensionServerUpdate update;

  const ExtensionServerUpdateDialog({required this.update, super.key});

  @override
  ConsumerState<ExtensionServerUpdateDialog> createState() =>
      _ExtensionServerUpdateDialogState();
}

class _ExtensionServerUpdateDialogState
    extends ConsumerState<ExtensionServerUpdateDialog> {
  bool _isUpdating = false;
  bool _isDone = false;
  int _total = 0;
  int _received = 0;
  String? _errorMessage;
  final ScrollController _notesScrollController = ScrollController();

  @override
  void dispose() {
    _notesScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = l10nLocalizations(context)!;
    final release = widget.update.release;
    final notes = _cleanNotes(release.notes);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 6,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.7,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.system_update_rounded,
                      color: colorScheme.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.extension_server_update_available,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'v${widget.update.installedVersion}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'v${release.version}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.extension_server_update_description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 18),
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.4,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.3,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Scrollbar(
                      controller: _notesScrollController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _notesScrollController,
                        child: SelectableText(
                          notes,
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.45,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (_isUpdating) ...[
                const SizedBox(height: 18),
                _buildProgressCard(theme, colorScheme, l10n),
              ] else if (_errorMessage != null) ...[
                const SizedBox(height: 18),
                _buildErrorBanner(theme, colorScheme),
              ] else if (_isDone) ...[
                const SizedBox(height: 18),
                Text(
                  l10n.extension_server_files_ready,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isUpdating
                        ? null
                        : () => Navigator.pop(context),
                    child: Text(_isDone ? l10n.close : l10n.cancel),
                  ),
                  if (!_isUpdating && !_isDone) ...[
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      icon: const Icon(
                        Icons.system_update_alt_rounded,
                        size: 18,
                      ),
                      label: Text(l10n.update),
                      onPressed: _handleUpdate,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    ThemeData theme,
    ColorScheme colorScheme,
    dynamic l10n,
  ) {
    final progress = _total > 0 ? (_received / _total).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.extension_server_updating,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
              if (_total > 0)
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%  ·  ${(_received / 1048576.0).toStringAsFixed(1)} / ${(_total / 1048576.0).toStringAsFixed(1)} MB',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSecondaryContainer.withValues(
                      alpha: 0.8,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _total > 0 ? progress : null,
              minHeight: 8,
              backgroundColor: colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: colorScheme.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage ?? '',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _cleanNotes(String raw) {
    final lines = raw.split('\n');
    final formatted = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('**Full Changelog**') ||
          trimmed.startsWith('Full Changelog:')) {
        continue;
      }
      formatted.add(line);
    }
    return formatted.join('\n').trim();
  }

  Future<void> _handleUpdate() async {
    final l10n = l10nLocalizations(context)!;
    setState(() {
      _isUpdating = true;
      _errorMessage = null;
      _received = 0;
      _total = 0;
    });
    try {
      await installExtensionServerUpdate(
        release: widget.update.release,
        ref: ref,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
          });
        },
      );
      if (mounted) {
        setState(() {
          _isUpdating = false;
          _isDone = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUpdating = false;
          _errorMessage = l10n.update_download_failed('$e');
        });
      }
    }
  }
}
