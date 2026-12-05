import 'package:flutter/material.dart';
import '../controllers/reasoning_controller.dart';
import '../l10n/l10n.dart';
import '../models/app_models.dart';
import '../models/ui_layout.dart';
import 'chat/wujian_flow.dart';
import 'common_widgets.dart';
import 'conversation_presentation.dart';
import 'reference_typography.dart';

class ReasoningPanel extends StatefulWidget {
  const ReasoningPanel({
    super.key,
    required this.c,
    required this.turnId,
    required this.name,
    required this.initiallyExpanded,
    required this.load,
    this.opacity = 0.85,
    this.unavailable = false,
  });
  final double opacity;
  final YxPalette c;
  final String turnId;
  final String name;
  final bool initiallyExpanded;
  final bool unavailable;
  final Future<String> Function(String) load;
  @override
  State<ReasoningPanel> createState() => _ReasoningPanelState();
}

class _ReasoningPanelState extends State<ReasoningPanel> {
  late final controller = ReasoningController(widget.load);
  late bool expanded = widget.initiallyExpanded;
  @override
  void initState() {
    super.initState();
    if (expanded) controller.fetch(widget.turnId);
  }

  @override
  void didUpdateWidget(ReasoningPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (expanded && oldWidget.turnId != widget.turnId) {
      controller.fetch(widget.turnId);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => expanded = !expanded);
    if (expanded) controller.fetch(widget.turnId);
  }

  /// Prototype fold card for the default (letter) flow: card face with a
  /// header row (title + expand hint) and a hairline-divided body.
  Widget _buildFold(BuildContext context) {
    final c = widget.c;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: wujianFoldDecoration(c).copyWith(
          color: wujianCardColor(
            c,
          ).withValues(alpha: widget.opacity.clamp(0, 1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: _toggle,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Row(
                  children: [
                    Icon(Icons.psychology_outlined, size: 16, color: c.ink2),
                    const SizedBox(width: 7),
                    Text(
                      l10n.reasoningFoldTitle,
                      style: referenceUiText(c, 12.5, color: c.ink2),
                    ),
                    const Spacer(),
                    Text(
                      expanded ? l10n.reasoningClose : l10n.reasoningOpen,
                      style: referenceUiText(c, 11, color: c.ink3),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 15,
                      color: c.ink3,
                    ),
                  ],
                ),
              ),
            ),
            if (expanded) ...[
              Container(height: 1, color: c.surfaceEdge),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: controller.text.isNotEmpty
                    ? SelectableText(
                        '${l10n.reasoningHeading(widget.name)}\n${controller.text}',
                        textAlign: TextAlign.left,
                        style: referenceUiText(
                          c,
                          12,
                          height: 1.75,
                          color: c.ink3,
                        ),
                      )
                    : widget.unavailable || controller.failed
                    ? TextButton(
                        onPressed: () => controller.fetch(widget.turnId),
                        child: Text(l10n.reasoningUnavailable),
                      )
                    : Text(
                        l10n.loadingStatus,
                        style: referenceUiText(c, 12, color: c.ink3),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      ConversationPresentation.dailyOf(context) == DailyLayout.letter
      ? AnimatedBuilder(
          animation: controller,
          builder: (context, _) => _buildFold(context),
        )
      : AnimatedBuilder(
          animation: controller,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: expanded
                    ? widget.c.surfaceSoft.withValues(
                        alpha: widget.opacity.clamp(0, 1),
                      )
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: widget.c.ink2,
                          backgroundColor: widget.c.surfaceSoft.withValues(
                            alpha: widget.opacity,
                          ),
                          textStyle: mono(widget.c, 9.5, color: widget.c.ink2),
                        ),
                        onPressed: () {
                          setState(() => expanded = !expanded);
                          if (expanded) controller.fetch(widget.turnId);
                        },
                        child: Text(
                          expanded
                              ? context.l10n.reasoningClose
                              : context.l10n.reasoningOpen,
                        ),
                      ),
                    ),
                    if (expanded)
                      if (controller.text.isNotEmpty)
                        SelectableText(
                          '${context.l10n.reasoningHeading(widget.name)}\n${controller.text}',
                          textAlign: TextAlign.left,
                          style: serif(widget.c, 14, color: widget.c.ink2),
                        )
                      else if (widget.unavailable || controller.failed)
                        TextButton(
                          onPressed: () => controller.fetch(widget.turnId),
                          child: Text(context.l10n.reasoningUnavailable),
                        )
                      else
                        Text(
                          context.l10n.loadingStatus,
                          style: serif(widget.c, 13, color: widget.c.ink3),
                        ),
                    if (expanded) const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        );
}
