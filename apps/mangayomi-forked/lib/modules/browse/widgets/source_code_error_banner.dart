import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/source_code_errors.dart';

/// In developer mode, what failed when [source]'s code was run, on the page
/// itself: which call, the error and its stack, to copy or to fix in the
/// code editor straight away, rather than leaving to read the logs and
/// coming back. Readers, outside developer mode, see nothing: the screen
/// has fallen back and goes on.
class SourceCodeErrorBanner extends ConsumerWidget {
  const SourceCodeErrorBanner({super.key, required this.source});

  final Source source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(developerModeStateProvider)) return const SizedBox.shrink();
    return ValueListenableBuilder<Map<int, SourceCodeError>>(
      valueListenable: SourceCodeErrors.notifier,
      builder: (context, errors, _) {
        final error = errors[source.id];
        if (error == null) return const SizedBox.shrink();
        return _Banner(source: source, error: error);
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.source, required this.error});

  final Source source;
  final SourceCodeError error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final fg = scheme.onErrorContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Material(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(Icons.code_off_rounded, color: fg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.source_code_error_title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.source_code_error_failed(error.what),
                          style: theme.textTheme.bodySmall?.copyWith(color: fg),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.dismiss,
                    color: fg,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => SourceCodeErrors.clear(source.id),
                  ),
                ],
              ),
              // The error first, then where it came from; scrolls when long.
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 160),
                child: SingleChildScrollView(
                  child: SelectableText(
                    '${error.message}\n\n${error.stack}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: fg,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: fg),
                    icon: const Icon(Icons.content_copy_rounded),
                    label: Text(l10n.copy_error),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: error.toString()),
                      );
                      botToast(l10n.error_copied, second: 2);
                    },
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: fg),
                    icon: const Icon(Icons.code_rounded),
                    label: Text(l10n.edit_code),
                    onPressed: () =>
                        context.push('/codeEditor', extra: source.id),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
