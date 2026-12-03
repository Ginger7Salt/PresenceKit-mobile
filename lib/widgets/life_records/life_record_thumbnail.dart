// Life-records widget split from life_records_widgets.dart (Phase 3).
// Bodies are verbatim; shared private helpers and the thumbnail widget
// were renamed public because Dart privates cannot cross libraries.

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../controllers/life_records_controller.dart';
import '../../models/life_record.dart';

class LifeRecordThumbnail extends StatefulWidget {
  const LifeRecordThumbnail({
    super.key,
    required this.controller,
    required this.record,
  });
  final LifeRecordsController controller;
  final LifeRecord record;
  @override
  State<LifeRecordThumbnail> createState() => LifeRecordThumbnailState();
}

class LifeRecordThumbnailState extends State<LifeRecordThumbnail> {
  late final Future<Uint8List?> image = widget.controller.service.image(
    widget.controller.origin(),
    widget.controller.owner(),
    widget.record.id,
  );
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: 72,
      height: 72,
      child: FutureBuilder<Uint8List?>(
        future: image,
        builder: (context, snapshot) => snapshot.data == null
            ? const Center(child: Icon(Icons.image_outlined))
            : Image.memory(
                snapshot.data!,
                fit: BoxFit.cover,
                cacheWidth: 288,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined),
              ),
      ),
    ),
  );
}
