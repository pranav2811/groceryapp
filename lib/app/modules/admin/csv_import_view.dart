import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/catalog_csv.dart';
import '../../components/busy_button.dart';
import '../../components/feedback.dart';
import '../../data/repositories/catalog_repository.dart';

/// Pick a CSV, check what was understood, then import it.
class CsvImportView extends StatefulWidget {
  const CsvImportView({super.key});

  @override
  State<CsvImportView> createState() => _CsvImportViewState();
}

class _CsvImportViewState extends State<CsvImportView> {
  CatalogCsv? _csv;
  var _busy = false;
  var _done = 0;

  Future<void> _pick() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final csv = CatalogCsv.parse(utf8.decode(bytes, allowMalformed: true));
      if (mounted) setState(() => _csv = csv);
    } on FormatException catch (e) {
      showError(e.message);
    } catch (e) {
      debugPrint('Reading the CSV failed: $e');
      showError('Could not read that file.');
    }
  }

  Future<void> _import(CatalogCsv csv) async {
    setState(() {
      _busy = true;
      _done = 0;
    });
    final imported = await guarded(
      () => Get.find<CatalogRepository>().import(
        csv.rows,
        onProgress: (done) {
          if (mounted) setState(() => _done = done);
        },
      ),
      failure: 'The import stopped part-way. It is safe to run it again.',
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (imported) _csv = null;
    });
    if (imported) showMessage('Imported ${csv.rows.length} products');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final csv = _csv;
    return Scaffold(
      appBar: AppBar(title: const Text('Import from CSV')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'The first row must name the columns. Name, Category and Price '
            'are required; MRP, Weight, Description and Image URLs are optional.\n\n'
            'Importing the same product again updates it.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.attach_file),
            label: const Text('Choose file'),
          ),
          if (csv != null) ...[
            const SizedBox(height: 20),
            Text(
              '${csv.rows.length} products in '
              '${csv.rows.map((r) => r.category).toSet().length} categories',
              style: text.titleMedium,
            ),
            for (final error in csv.errors.take(20))
              Text('Skipped. $error', style: text.bodySmall),
            if (csv.errors.length > 20)
              Text(
                'and ${csv.errors.length - 20} more skipped rows',
                style: text.bodySmall,
              ),
            const SizedBox(height: 20),
            if (_busy) ...[
              LinearProgressIndicator(value: _done / csv.rows.length),
              const SizedBox(height: 12),
            ],
            BusyButton(
              label: 'Import',
              busy: _busy,
              onPressed: csv.rows.isEmpty ? null : () => _import(csv),
            ),
          ],
        ],
      ),
    );
  }
}
