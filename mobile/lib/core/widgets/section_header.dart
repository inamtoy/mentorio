import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Section heading inside a page: about 24 above the text and 12 below,
/// the same with or without a [trailing] action.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing, this.inset = true});
  final String text;
  final Widget? trailing;

  /// Adds the page's side margin; off inside an already padded list.
  final bool inset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(inset ? Space.page : 0, Space.md, inset ? Space.page : 0, 0),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinTouchTarget),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(text, style: context.text.titleLarge, maxLines: 1),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}
