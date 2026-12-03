// Chat widget split from chat_widgets.dart (Phase 3). Class bodies are
// verbatim; _QuoteBar/_ChatDateDivider were renamed QuoteBar/ChatDateDivider
// because Dart privates cannot cross libraries.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../widgets/common_widgets.dart';
import '../chat_image.dart';

class MetaLine extends StatelessWidget {
  const MetaLine({super.key, required this.c, required this.text});

  final YxPalette c;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: c.ink4, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          style: mono(c, 11, color: c.ink3),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class ChatDateDivider extends StatelessWidget {
  const ChatDateDivider({
    super.key,
    required this.c,
    required this.dateKey,
    required this.role,
  });
  final YxPalette c;
  final String dateKey;
  final String role;

  @override
  Widget build(BuildContext context) {
    final parsed = DateTime.tryParse(dateKey);
    final now = DateTime.now();
    final label = parsed == null
        ? dateKey
        : (parsed.year == now.year &&
                  parsed.month == now.month &&
                  parsed.day == now.day
              ? context.l10n.chatTodayDivider
              : (parsed.year == now.year &&
                        parsed.month == now.month &&
                        parsed.day == now.day - 1
                    ? context.l10n.chatYesterdayDivider
                    : dateKey));
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 5),
      child: Center(
        child: Text(label, style: mono(c, 9.5, color: c.ink3)),
      ),
    );
  }
}

class StickerImage extends StatelessWidget {
  const StickerImage({super.key, required this.sticker});

  final StickerPayload sticker;

  @override
  Widget build(BuildContext context) {
    final bytes = _decodeDataUrl(sticker.dataUrl);
    if (bytes == null) return Text(context.l10n.stickerLoadFailed);
    // Image.memory uses Flutter's multi-frame image pipeline, including GIF.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220, maxHeight: 220),
      child: Image.memory(
        bytes,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => Text(context.l10n.stickerLoadFailed),
      ),
    );
  }

  Uint8List? _decodeDataUrl(String dataUrl) {
    final match = RegExp(
      r'^data:image/[a-z0-9.+-]+;base64,([A-Za-z0-9+/=_-]+)$',
      caseSensitive: false,
    ).firstMatch(dataUrl.trim());
    if (match == null) return null;
    try {
      return base64Decode(match.group(1)!);
    } on FormatException {
      return null;
    }
  }
}

class CanonicalChatImage extends StatefulWidget {
  const CanonicalChatImage({super.key, required this.ref, this.load});

  final ChatMediaRef ref;
  final Future<Uint8List?> Function(ChatMediaRef ref)? load;

  @override
  State<CanonicalChatImage> createState() => _CanonicalChatImageState();
}

class _CanonicalChatImageState extends State<CanonicalChatImage> {
  Uint8List? _bytes;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant CanonicalChatImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ref.sha256 != widget.ref.sha256 ||
        oldWidget.ref.filename != widget.ref.filename ||
        oldWidget.ref.availability != widget.ref.availability) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final loader = widget.load;
    final digest = widget.ref.sha256;
    if (loader == null ||
        digest == null ||
        digest.isEmpty ||
        widget.ref.availability == 'unavailable') {
      if (!mounted || generation != _generation) return;
      setState(() {
        _bytes = Uint8List(0);
      });
      return;
    }
    try {
      final bytes = await loader(widget.ref);
      if (!mounted || generation != _generation) return;
      setState(() {
        _bytes = bytes ?? Uint8List(0);
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _bytes = Uint8List(0);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null) {
      return const SizedBox(
        width: 100,
        height: 70,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return ChatImage(
      bytes: bytes,
      missingLabel: widget.ref.filename.isEmpty ? null : widget.ref.filename,
    );
  }
}
