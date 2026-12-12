import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tekton_core/tekton_core.dart' show AppSheetHeader, AppSpacing, SuccessCheck;

/// Body of the sheet that confirms a record was just created: animated check, title, content and actions.
class CreatedSheet extends StatefulWidget {
  const CreatedSheet({required this.title, required this.children, required this.actions, super.key});

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  State<CreatedSheet> createState() => _CreatedSheetState();
}

class _CreatedSheetState extends State<CreatedSheet> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    // Absorbs drags on the content, so that a careless swipe does not close the sheet before it is read.
    onVerticalDragUpdate: (_) {},
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: SuccessCheck()),
          const SizedBox(height: AppSpacing.s8),
          AppSheetHeader(title: widget.title, showClose: false),
          ...widget.children,
          const SizedBox(height: AppSpacing.s16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: widget.actions,
          ),
        ],
      ),
    ),
  );
}
