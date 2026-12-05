// Chat widget split from chat_widgets.dart (Phase 3). Class bodies are
// verbatim; _QuoteBar/_ChatDateDivider were renamed QuoteBar/ChatDateDivider
// because Dart privates cannot cross libraries.

import '../reference_typography.dart';
import 'wujian_flow.dart';
import '../reverie_scene.dart';
import '../../models/ui_layout.dart';
import '../conversation_presentation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/chat_controller.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../services/character_naming.dart';
import '../../widgets/common_widgets.dart';
import '../inline_display_text.dart';
import '../assistant_markdown.dart';
import '../../models/markdown_display.dart';
import '../../models/inline_display.dart';
import 'chat_media_widgets.dart';
import 'chat_message_actions.dart';

class HimMessage extends StatefulWidget {
  const HimMessage({
    super.key,
    required this.c,
    required this.time,
    required this.text,
    this.displayText,
    required this.prefs,
    this.sticker,
    this.profileDisplayName = kFallbackCharacterDisplayName,
    this.profileAvatarBytes,
    this.tag,
    this.tagVariant = 'solid',
    this.highlight = false,
    this.animate = false,
    this.onRevealStarted,
    this.onRevealSkipped,
    this.onReply,
    this.onDeleteRound,
    this.quotedText,
    this.quotedAuthor,
    this.showDateDivider = false,
    this.dateKey,
  });

  final YxPalette c;
  final String time;
  final String text;
  final String? displayText;
  final StickerPayload? sticker;
  final String? tag;
  final String tagVariant;
  final bool highlight;
  final YxPrefs prefs;
  final String profileDisplayName;
  final Uint8List? profileAvatarBytes;
  final bool animate;
  final VoidCallback? onRevealStarted;
  final VoidCallback? onRevealSkipped;

  /// 长按菜单「回复」;仅角色气泡传入,气泡分段场景下引用目标是这一段本身。
  final VoidCallback? onReply;
  final VoidCallback? onDeleteRound;
  final String? quotedText;
  final String? quotedAuthor;
  final bool showDateDivider;
  final String? dateKey;

  @override
  State<HimMessage> createState() => _HimMessageState();
}

class _HimMessageState extends State<HimMessage> {
  Future<void> _handleLongPress(Offset globalPosition) async {
    final action = await showChatBubbleMenu(
      context: context,
      position: globalPosition,
      showReply: widget.onReply != null,
      showDeleteRound: widget.onDeleteRound != null,
    );
    if (!mounted || action == null) return;
    switch (action) {
      case ChatBubbleAction.copy:
        await Clipboard.setData(
          ClipboardData(
            text: validatedInlineDisplay(
              widget.text,
              widget.displayText,
            ).map((run) => run.text).join(),
          ),
        );
        break;
      case ChatBubbleAction.selectAll:
        await showChatTextSelection(
          context,
          widget.text,
          displayText: widget.displayText,
          accent: widget.c.danger,
        );
        break;
      case ChatBubbleAction.reply:
        widget.onReply?.call();
        break;
      case ChatBubbleAction.deleteRound:
        widget.onDeleteRound?.call();
        break;
      case ChatBubbleAction.cancelSend:
        // Only outgoing queued bubbles offer this action.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final layout = ConversationPresentation.dailyOf(context);
    final messenger = layout == DailyLayout.messenger;
    final window = layout == DailyLayout.reverie || layout == DailyLayout.noir;
    final letter =
        ConversationPresentation.dailyOf(context) == DailyLayout.letter;
    return Padding(
      padding: EdgeInsets.only(
        top: messenger ? messengerCssPixels(context, 10) : 0,
        bottom: messenger
            ? messengerCssPixels(context, 10)
            : letter
            ? 24
            : window
            ? 17
            : 14,
      ),
      child: MessageWindow(
        enabled: window,
        c: c,
        label: widget.profileDisplayName,
        time: widget.prefs.showChatTime ? widget.time : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!letter && !window)
              Padding(
                padding: EdgeInsets.only(top: messenger ? 0 : 18),
                child: YxAvatar(
                  c: c,
                  size: messenger ? messengerCssPixels(context, 30) : 28,
                  cornerRadius: messenger
                      ? messengerCssPixels(context, 5)
                      : null,
                  transparentFrame: messenger,
                  imageBytes: widget.profileAvatarBytes,
                  text: widget.profileDisplayName.characters.first,
                ),
              ),
            if (!letter && !window)
              SizedBox(width: messenger ? messengerCssPixels(context, 12) : 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showDateDivider && widget.dateKey != null)
                    ChatDateDivider(
                      c: c,
                      dateKey: widget.dateKey!,
                      role: context.l10n.chatRoleHim,
                    ),
                  if (letter) ...[
                    WujianByLine(
                      c: c,
                      name: widget.profileDisplayName,
                      time: widget.prefs.showChatTime ? widget.time : null,
                      avatarBytes: widget.profileAvatarBytes,
                    ),
                    const SizedBox(height: 9),
                  ],
                  if (!letter && !window && !messenger)
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            messenger
                                ? widget.time
                                : widget.prefs.showChatTime
                                ? '${letter || window ? widget.profileDisplayName : context.l10n.chatRoleHim}  ${widget.time}'
                                : letter || window
                                ? widget.profileDisplayName
                                : context.l10n.chatRoleHim,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mono(c, 9.5, color: c.ink3),
                          ),
                        ),
                        if (widget.tag != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: YxTag(
                              c: c,
                              text: widget.tag!,
                              variant: widget.tagVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  if (!letter && !window && !messenger)
                    const SizedBox(height: 4),
                  GestureDetector(
                    onLongPressStart:
                        widget.sticker == null || widget.onDeleteRound != null
                        ? (details) => unawaited(
                            _handleLongPress(details.globalPosition),
                          )
                        : null,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: letter || window
                            ? double.infinity
                            : messenger
                            ? messengerBubbleMaxWidth(context)
                            : 300,
                      ),
                      padding: letter
                          ? EdgeInsets.zero
                          : window
                          ? const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 14,
                            )
                          : messenger
                          ? EdgeInsets.all(messengerCssPixels(context, 10))
                          : const EdgeInsets.fromLTRB(14, 10, 14, 11),
                      decoration: letter || window
                          ? null
                          : messenger
                          ? messengerBubble(
                              c.surfaceSoft.withValues(
                                alpha: widget.prefs.chatBubbleOpacity,
                              ),
                              cssScale: messengerCssPixels(context, 1),
                            )
                          : BoxDecoration(
                              color: c.surfaceSoft.withValues(
                                alpha: widget.prefs.chatBubbleOpacity,
                              ),
                              border: Border.all(
                                color: widget.highlight
                                    ? c.warn
                                    : c.surfaceEdge,
                                width: widget.highlight ? 2 : 1,
                              ),
                              borderRadius: messenger
                                  ? BorderRadius.circular(4)
                                  : const BorderRadius.only(
                                      topRight: Radius.circular(6),
                                      bottomRight: Radius.circular(6),
                                      bottomLeft: Radius.circular(0),
                                      topLeft: Radius.circular(0),
                                    ),
                            ),
                      child: Container(
                        padding: EdgeInsets.only(
                          left: letter || window || messenger ? 0 : 10,
                        ),
                        decoration: letter || window || messenger
                            ? null
                            : BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: c.character,
                                    width: 3,
                                  ),
                                ),
                              ),
                        child: widget.sticker != null
                            ? StickerImage(sticker: widget.sticker!)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (widget.quotedText != null && !messenger)
                                    QuoteBar(c: c, text: widget.quotedText!),
                                  AnimatedRevealText(
                                    text: widget.text,
                                    displayText: widget.displayText,
                                    accent: c.danger,
                                    animate: widget.animate,
                                    style: letter
                                        ? referenceUiText(
                                            c,
                                            widget.prefs.fontSize,
                                            height: 1.85,
                                            color: c.ink1,
                                          )
                                        : window
                                        ? referenceUiText(
                                            c,
                                            12 * widget.prefs.fontSize / 16,
                                            height: 2,
                                          ).copyWith(
                                            fontSize:
                                                12 * widget.prefs.fontSize / 16,
                                          )
                                        : messenger
                                        ? messengerContentText(
                                            context,
                                            c,
                                            widget.prefs.fontSize,
                                          )
                                        : contentSerif(
                                            c,
                                            widget.prefs.fontSize,
                                          ),
                                    onRevealStarted: widget.onRevealStarted,
                                    onRevealSkipped: widget.onRevealSkipped,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                  if (messenger && widget.quotedText != null)
                    MessengerQuote(
                      c: c,
                      text: widget.quotedText!,
                      author: widget.quotedAuthor,
                    ),
                  if (letter &&
                      widget.sticker == null &&
                      widget.text.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    WujianMessageActions(
                      c: c,
                      onCopy: () => unawaited(
                        Clipboard.setData(
                          ClipboardData(
                            text: validatedInlineDisplay(
                              widget.text,
                              widget.displayText,
                            ).map((run) => run.text).join(),
                          ),
                        ),
                      ),
                      onReply: widget.onReply,
                      onDeleteRound: widget.onDeleteRound,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TypingHimMessage extends StatelessWidget {
  const TypingHimMessage({
    super.key,
    required this.c,
    required this.time,
    required this.prefs,
    this.profileDisplayName = kFallbackCharacterDisplayName,
    this.profileAvatarBytes,
    this.showHeader = true,
  });

  final YxPalette c;
  final String time;
  final bool showHeader;
  final YxPrefs prefs;
  final String profileDisplayName;
  final Uint8List? profileAvatarBytes;

  @override
  Widget build(BuildContext context) {
    final layout = ConversationPresentation.dailyOf(context);
    if (layout != DailyLayout.classic) {
      final window =
          layout == DailyLayout.reverie || layout == DailyLayout.noir;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: MessageWindow(
          enabled: window,
          c: c,
          label: profileDisplayName,
          time: prefs.showChatTime ? time : null,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: JumpingDots(c: c, size: prefs.fontSize),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: showHeader ? 18 : 0),
            child: YxAvatar(
              c: c,
              size: 28,
              imageBytes: profileAvatarBytes,
              text: profileDisplayName.characters.first,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showHeader)
                  Text(
                    '${context.l10n.chatRoleHim}  $time',
                    style: mono(c, 9.5, color: c.ink3),
                  ),
                const SizedBox(height: 4),
                Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
                  decoration: BoxDecoration(
                    color: c.surfaceSoft.withValues(
                      alpha: prefs.chatBubbleOpacity,
                    ),
                    border: Border.all(color: c.surfaceEdge),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(6),
                      bottomRight: Radius.circular(6),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: c.character, width: 3),
                      ),
                    ),
                    child: JumpingDots(c: c, size: prefs.fontSize),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedRevealText extends StatefulWidget {
  const AnimatedRevealText({
    super.key,
    required this.text,
    this.displayText,
    this.accent,
    required this.animate,
    required this.style,
    this.onRevealStarted,
    this.onRevealSkipped,
    this.spanBuilder,
  });

  final Widget Function(TextSpan)? spanBuilder;
  final String text;
  final String? displayText;
  final Color? accent;
  final bool animate;
  final TextStyle style;
  final VoidCallback? onRevealStarted;
  final VoidCallback? onRevealSkipped;

  @override
  State<AnimatedRevealText> createState() => _AnimatedRevealTextState();
}

class _AnimatedRevealTextState extends State<AnimatedRevealText>
    with SingleTickerProviderStateMixin {
  // Shared with ChatController.revealCps (mirrors
  // Emerald-client/src/windows/room/useVnPresenter.ts, 40 CPS).
  static const _revealCps = ChatController.revealCps;
  late final AnimationController _controller;
  late final bool _animate;
  bool _skipped = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _animate = widget.animate;
    if (_animate) {
      _controller.duration = Duration(
        milliseconds:
            (inlinePlainText(widget.text).characters.length / _revealCps * 1000)
                .round()
                .clamp(1, 60000),
      );
      _controller.forward();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onRevealStarted?.call();
      });
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() {
      _skipped = true;
      _controller.value = 1;
      widget.onRevealSkipped?.call();
    }),
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final count =
            (_controller.value * inlinePlainText(widget.text).characters.length)
                .floor();
        final cursor = _animate && !_skipped && _controller.value < 1
            ? '▍'
            : '';
        if (cursor.isEmpty &&
            hasMarkdownSyntax(widget.displayText ?? widget.text)) {
          final source =
              widget.displayText != null &&
                  inlinePlainText(widget.displayText!) ==
                      inlinePlainText(widget.text)
              ? widget.displayText!
              : widget.text;
          return AssistantMarkdown(
            text: source,
            style: widget.style,
            accent: widget.accent ?? Theme.of(context).colorScheme.primary,
          );
        }
        final span = inlineDisplaySpan(
          text: widget.text,
          displayText: widget.displayText,
          style: widget.style,
          accent: widget.accent ?? Theme.of(context).colorScheme.primary,
          visibleCharacters: _skipped || !_animate ? null : count,
          cursor: cursor,
        );
        return widget.spanBuilder?.call(span) ?? Text.rich(span);
      },
    ),
  );
}

class JumpingDots extends StatefulWidget {
  const JumpingDots({super.key, required this.c, required this.size});

  final YxPalette c;
  final double size;

  @override
  State<JumpingDots> createState() => _JumpingDotsState();
}

class _JumpingDotsState extends State<JumpingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final active = (_controller.value * 3).floor().clamp(0, 2);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(
                  0,
                  i == active ? -3 : 0,
                  0,
                ),
                child: Text(
                  '.',
                  style: serif(
                    widget.c,
                    widget.size,
                    color: widget.c.ink2.withValues(
                      alpha: i == active ? 1 : 0.42,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
