import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi/modules/manga/detail/widgets/expandable_text.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';

class ReadMoreWidget extends StatefulWidget {
  const ReadMoreWidget({
    super.key,
    required this.text,
    required this.onChanged,
    this.initExpanded = false,
    this.images,
  });
  final Function(bool) onChanged;
  final String text;
  final bool initExpanded;
  final Widget? images;

  @override
  ReadMoreWidgetState createState() => ReadMoreWidgetState();
}

class ReadMoreWidgetState extends State<ReadMoreWidget>
    with TickerProviderStateMixin {
  late bool expanded = widget.initExpanded;
  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    if (widget.text.isEmpty) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [Text(l10n.no_description)],
      );
    }
    final text = ExpandableText(
      widget.text.trim(),
      expandText: '',
      maxLines: 3,
      expanded: expanded,
      linkColor: Colors.transparent,
      animation: true,
      animationDuration: ShioriMotion.exitSlow,
      expandOnTextTap: true,
      collapseOnTextTap: true,
      prefixText: '',
      showGradientOverlay: false,
      showExpandCollapseIcon: true,
      expandIcon: Symbols.keyboard_arrow_down_rounded,
      collapseIcon: Symbols.keyboard_arrow_up_rounded,
      onExpandedChanged: (value) {
        setState(() => expanded = value);
        widget.onChanged(value);
      },
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ShioriSpace.s8),
      child: widget.images == null
          ? text
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [text, widget.images!],
            ),
    );
  }
}
