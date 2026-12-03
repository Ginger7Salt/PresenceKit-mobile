// Life-records widget split from life_records_widgets.dart (Phase 3).
// Bodies are verbatim; shared private helpers and the thumbnail widget
// were renamed public because Dart privates cannot cross libraries.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/life_records_controller.dart';
import '../../services/app_settings_store.dart';
import '../../l10n/l10n.dart';
import '../../models/app_models.dart';
import '../../models/life_record.dart';
import '../common_widgets.dart';
import '../../controllers/finance_controller.dart';
import '../finance_widgets.dart';
import 'life_records_common.dart';

class LifeRecordEditor extends StatefulWidget {
  const LifeRecordEditor({
    super.key,
    required this.controller,
    required this.record,
    required this.image,
    required this.mime,
    required this.expectedRealm,
  });
  final LifeRecordsController controller;
  final LifeRecord? record;
  final Uint8List? image;
  final String? mime;
  final String expectedRealm;
  @override
  State<LifeRecordEditor> createState() => _LifeRecordEditorState();
}

class _LifeRecordEditorState extends State<LifeRecordEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.record?.title,
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.record?.note,
  );
  late String _category =
      widget.record?.category ??
      (widget.controller.category.isEmpty
          ? 'diet'
          : widget.controller.category);
  late DateTime _date =
      DateTime.tryParse(widget.record?.date ?? '') ?? DateTime.now();
  late final List<_LifeItemFields> _items =
      widget.record?.items.map(_LifeItemFields.new).toList() ?? [];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    for (final row in _items) {
      row.dispose();
    }
    super.dispose();
  }

  void _importRecognition() {
    final imported = LifeRecognitionImport.parse(
      widget.record!.recognitionDescription,
    );
    setState(() {
      if (imported.title != null) _title.text = imported.title!;
      _note.text = imported.note;
      if (imported.items != null) {
        for (final row in _items) {
          row.dispose();
        }
        _items
          ..clear()
          ..addAll(imported.items!.map(_LifeItemFields.new));
      }
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final record = <String, dynamic>{
      ...?widget.record?.data,
      'title': _title.text.trim(),
      'note': _note.text.trim(),
      'category': _category,
      'occurred_on': LifeRecord.day(_date),
      'captured_at':
          widget.record?.data['captured_at'] ??
          DateTime.now().toUtc().toIso8601String(),
      'recognition_status': widget.record?.recognition ?? 'pending',
      'items': _items.map((row) => row.value).toList(),
      if (widget.mime != null) 'image_mime': widget.mime,
    };
    record['user_edited_fields'] = {
      ...?(widget.record?.data['user_edited_fields'] as List?)?.cast<String>(),
      for (final key in ['title', 'note', 'category', 'occurred_on', 'items'])
        if (jsonEncode(record[key]) != jsonEncode(widget.record?.data[key]) &&
            (key != 'items' || _items.isNotEmpty || widget.record != null) &&
            (key != 'title' && key != 'note' ||
                (record[key] as String).isNotEmpty ||
                widget.record != null))
          key,
    }.toList();
    final ok = await widget.controller.save(
      record,
      widget.record == null ? widget.image : null,
      expectedRealm: widget.expectedRealm,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = widget.controller.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.record == null ? l.lifeAdd : l.lifeEdit),
        content: SizedBox(
          width: 520,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.image != null)
                    SizedBox(
                      height: 180,
                      width: double.infinity,
                      child: Image.memory(
                        widget.image!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Text(l.lifeImageFormat),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    value: _category,
                    decoration: InputDecoration(labelText: l.lifeCategory),
                    items: ['diet', 'bill', 'cart']
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(lifeCategory(l, value)),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _category = value!),
                  ),
                  TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime(1900),
                              lastDate: DateTime(2100, 12, 31),
                            );
                            if (date != null && mounted) {
                              setState(() => _date = date);
                            }
                          },
                    icon: const Icon(Icons.calendar_today),
                    label: Text('${l.lifeDate}: ${LifeRecord.day(_date)}'),
                  ),
                  TextFormField(
                    controller: _title,
                    maxLength: 120,
                    decoration: InputDecoration(labelText: l.lifeRecordTitle),
                  ),
                  TextFormField(
                    controller: _note,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: 2000,
                    decoration: InputDecoration(labelText: l.lifeNote),
                  ),
                  if (widget.record?.recognitionDescription.isNotEmpty ==
                      true) ...[
                    TextButton.icon(
                      onPressed: _saving ? null : _importRecognition,
                      icon: const Icon(Icons.playlist_add_check_rounded),
                      label: Text(l.lifeImportRecognition),
                    ),
                  ],
                  Text(l.lifeItems),
                  ..._items.map(
                    (row) => Padding(
                      key: ObjectKey(row),
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: row.fields['name'],
                            decoration: InputDecoration(
                              labelText: l.lifeItemName,
                            ),
                            maxLength: 120,
                            validator: (value) =>
                                value!.trim().isEmpty ? l.lifeRequired : null,
                          ),
                          ...['quantity', 'unit', 'amount', 'currency'].map(
                            (key) => TextFormField(
                              controller: row.fields[key],
                              maxLength: key == 'currency' ? 3 : 32,
                              keyboardType: key == 'amount' || key == 'quantity'
                                  ? const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    )
                                  : TextInputType.text,
                              decoration: InputDecoration(
                                labelText: switch (key) {
                                  'quantity' => l.lifeQuantity,
                                  'unit' => l.lifeUnit,
                                  'amount' => l.lifeAmount,
                                  _ => l.lifeCurrency,
                                },
                              ),
                              validator: (value) {
                                final text = value!.trim();
                                if (key == 'currency' &&
                                    row.fields['amount']!.text
                                        .trim()
                                        .isNotEmpty &&
                                    !RegExp(r'^[A-Za-z]{3}$').hasMatch(text)) {
                                  return l.lifeCurrencyRequired;
                                }
                                if ((key == 'amount' || key == 'quantity') &&
                                    text.isNotEmpty &&
                                    (!RegExp(
                                          r'^-?\d{1,12}(\.\d{1,6})?$',
                                        ).hasMatch(text) ||
                                        (key == 'quantity' &&
                                            double.parse(text) <= 0))) {
                                  return l.lifeNumberInvalid;
                                }
                                return null;
                              },
                            ),
                          ),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () {
                                    setState(() => _items.remove(row));
                                    row.dispose();
                                  },
                            child: Text(l.lifeRemoveItem),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _saving || _items.length >= 100
                        ? null
                        : () => setState(() => _items.add(_LifeItemFields({}))),
                    icon: const Icon(Icons.add),
                    label: Text(l.lifeAddItem),
                  ),
                  if (_error != null) Text(lifeStatus(l, _error)),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(l.lifeCancel),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? l.lifeSaving : l.lifeSave),
          ),
        ],
      ),
    );
  }
}

class _LifeItemFields {
  _LifeItemFields(Map<String, dynamic> data)
    : original = Map<String, dynamic>.from(data),
      fields = {
        for (final key in ['name', 'quantity', 'unit', 'amount', 'currency'])
          key: TextEditingController(text: data[key]?.toString() ?? ''),
      };
  final Map<String, TextEditingController> fields;
  final Map<String, dynamic> original;
  Map<String, dynamic> get value => {
    ...original,
    ...fields.map(
      (key, controller) => MapEntry(
        key,
        key == 'currency'
            ? controller.text.trim().toUpperCase()
            : controller.text.trim(),
      ),
    ),
  };
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
  }
}
