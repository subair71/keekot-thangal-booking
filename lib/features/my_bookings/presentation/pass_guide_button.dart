import 'package:cupertino_ui/cupertino_ui.dart' show showCupertinoModalPopup;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/adaptive_presentation.dart';
import '../../visitor_information/presentation/information_page.dart';

class PassGuideButton extends StatelessWidget {
  const PassGuideButton({super.key});
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.checklist_outlined),
    label: const AppText('Before you set out'),
    onPressed: () {
      final height = MediaQuery.sizeOf(context).height;
      final needsMoreRoom =
          height < 600 || MediaQuery.textScalerOf(context).scale(14) > 20;
      final constraints = BoxConstraints(
        maxHeight: height * (needsMoreRoom ? .65 : .37),
      );
      if (usesCupertino(context)) {
        showCupertinoModalPopup<void>(
          context: context,
          useRootNavigator: true,
          semanticsDismissible: true,
          builder: (_) => Material(
            color: MaqamColors.ivory,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: constraints,
              child: const _PassGuideSheet(),
            ),
          ),
        );
      } else {
        showMaqamSheet<void>(
          context: context,
          useRootNavigator: true,
          constraints: constraints,
          builder: (_) => const _PassGuideSheet(),
        );
      }
    },
  );
}

class _PassGuideSheet extends StatelessWidget {
  const _PassGuideSheet();
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: MaqamColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Before you set out',
                  style: TextStyle(
                    color: MaqamColors.deep,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: tr(context, 'Close'),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const GuidelinesCard(embedded: true),
        ],
      ),
    ),
  );
}
