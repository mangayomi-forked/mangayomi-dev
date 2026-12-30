import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/extension_server_update.dart';

/// Offers a newer M-Extension-Server release with the app's Shiori dialog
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
    final l10n = l10nLocalizations(context)!;
    final tokens = context.shiori;
    final release = widget.update.release;
    final notes = release.notes.trim();
    final shortScreen = MediaQuery.sizeOf(context).height < 480;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ShioriSpace.s12,
      children: [
        _versions(context),
        Text(
          l10n.extension_server_update_description,
          style: tokens.caption,
        ),
        if (notes.isNotEmpty) _notes(context, notes),
        if (_isUpdating)
          _progress(context, l10n)
        else if (_errorMessage != null)
          _error(context)
        else if (_isDone)
          Text(
            l10n.extension_server_files_ready,
            style: tokens.text.meta.copyWith(color: tokens.color.accentInk),
          ),
      ],
    );
    return ShioriDialog(
      title: l10n.extension_server_update_available,
      content: SizedBox(
        width: 440,
        child: shortScreen ? SingleChildScrollView(child: content) : content,
      ),
      actions: [
        ShioriButton.quiet(
          label: _isDone ? l10n.close : l10n.cancel,
          onPressed: _isUpdating ? null : () => Navigator.pop(context),
        ),
        if (!_isUpdating && !_isDone)
          ShioriButton(
            icon: Symbols.system_update_alt_rounded,
            label: l10n.update,
            onPressed: _handleUpdate,
          ),
      ],
    );
  }

  Widget _versions(BuildContext context) {
    final tokens = context.shiori;
    final l10n = l10nLocalizations(context)!;
    final arrow = Directionality.of(context) == TextDirection.rtl
        ? Symbols.arrow_back_rounded
        : Symbols.arrow_forward_rounded;
    Widget version(String label, String version, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ShioriSpace.s4,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.caption,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'v$version',
              maxLines: 1,
              style: tokens.text.section.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(ShioriSpace.s12),
      decoration: BoxDecoration(
        color: tokens.color.ink2,
        borderRadius: BorderRadius.circular(ShioriShape.card),
      ),
      child: Row(
        spacing: ShioriSpace.s12,
        children: [
          if (widget.update.installedVersion.isNotEmpty) ...[
            Expanded(
              child: version(
                l10n.update_installed_version,
                widget.update.installedVersion,
                tokens.color.fgMuted,
              ),
            ),
            Icon(arrow, size: 20, color: tokens.color.fgMuted),
          ],
          Expanded(
            child: version(
              l10n.update_new_version,
              widget.update.release.version,
              tokens.color.accentInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _notes(BuildContext context, String notes) {
    final tokens = context.shiori;
    final screenHeight = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: math.max(96, math.min(260, screenHeight * 0.32)),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: tokens.color.hairline),
          borderRadius: BorderRadius.circular(ShioriShape.card),
        ),
        child: Scrollbar(
          controller: _notesScrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _notesScrollController,
            padding: const EdgeInsets.all(ShioriSpace.s12),
            child: SelectionArea(
              child: Text(
                notes,
                style: tokens.text.meta.copyWith(
                  color: tokens.color.fg,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context, dynamic l10n) {
    final tokens = context.shiori;
    final progress = _total > 0 ? (_received / _total).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ShioriSpace.s8,
      children: [
        DefaultTextStyle.merge(
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
          child: Row(
            spacing: ShioriSpace.s8,
            children: [
              Expanded(
                child: Text(
                  l10n.extension_server_updating,
                  style: tokens.text.meta.copyWith(
                    color: tokens.color.fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_total > 0)
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%  ·  ${(_received / 1048576.0).toStringAsFixed(1)} / ${(_total / 1048576.0).toStringAsFixed(1)} MB',
                  style: tokens.caption,
                ),
            ],
          ),
        ),
        ShioriProgressBar(value: _total > 0 ? progress : null),
      ],
    );
  }

  Widget _error(BuildContext context) {
    final tokens = context.shiori;
    final tone = tokens.color.error.foreground;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ShioriSpace.s8,
      children: [
        Icon(Symbols.error_rounded, fill: 1, color: tone, size: 20),
        Expanded(
          child: Text(
            _errorMessage ?? '',
            style: tokens.text.meta.copyWith(color: tone),
          ),
        ),
      ],
    );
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
