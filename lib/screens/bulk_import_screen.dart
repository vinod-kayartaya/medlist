import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/medicine.dart';
import '../services/storage_service.dart';
import '../state/medlist_controller.dart';

class BulkImportScreen extends StatefulWidget {
  const BulkImportScreen({super.key, required this.controller});

  final MedListController controller;

  @override
  State<BulkImportScreen> createState() => _BulkImportScreenState();
}

class _BulkImportScreenState extends State<BulkImportScreen> {
  final TextEditingController _textController = TextEditingController();
  List<Medicine> _parsed = [];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _onTextChanged(String value) {
    setState(() {
      _parsed = StorageService.parseBulkLines(value);
    });
  }

  void _insertSample() {
    const sample = 'Ecosprin, Tablet, 75 mg\n'
        'Thyronorm, Tablet, 50 mcg\n'
        'Shelcal, Tablet, 500 mg\n'
        'Cremaffin, Syrup, 200 ml\n'
        'ಬಿ-ಕಾಂಪ್ಲೆಕ್ಸ್ (B-Complex), Capsule, 10s';
    _textController.text = sample;
    _onTextChanged(sample);
  }

  Future<void> _exportCurrentList() async {
    final lines = widget.controller.medicines
        .map((m) => '${m.name}, ${m.type.label}, ${m.dosage}')
        .join('\n');
    await Clipboard.setData(ClipboardData(text: lines));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${widget.controller.medicines.length} medicines to clipboard',
        ),
      ),
    );
  }

  Future<void> _importNow() async {
    if (_parsed.isEmpty) return;
    final added = await widget.controller.bulkImport(_parsed);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'Imported $added new medicine(s)'
              : 'All entered medicines already exist in your list',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulk Import & Backup'),
        actions: [
          TextButton.icon(
            onPressed: _exportCurrentList,
            icon: const Icon(Icons.copy_all_rounded, size: 18),
            label: const Text('Copy Backup'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            color: const Color(0xFFF0FDFA),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Paste one medicine per line',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Format: Name, Type, Dosage\n'
                    '• Example: Dolo, Tablet, 650 mg\n'
                    '• Or just the name: Crocin (defaults to Tablet)\n'
                    '• Supports English and ಕನ್ನಡ',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _insertSample,
                      child: const Text('Fill Sample Format'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _textController,
            onChanged: _onTextChanged,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText:
                  'Dolo, Tablet, 650 mg\nBenadryl, Syrup, 100 ml\nPan-D, Capsule, 40 mg',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          if (_parsed.isNotEmpty) ...[
            Text(
              'Preview (${_parsed.length} item${_parsed.length == 1 ? '' : 's'} detected)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ..._parsed.take(10).map((m) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(m.type.icon, color: m.type.color, size: 20),
                  title: Text(m.displayTitle),
                  subtitle: Text(m.type.label),
                )),
            if (_parsed.length > 10)
              Text(
                '...and ${_parsed.length - 10} more',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: _parsed.isEmpty ? null : _importNow,
              icon: const Icon(Icons.download_done_rounded),
              label: Text(
                _parsed.isEmpty
                    ? 'Paste lines above to import'
                    : 'Import ${_parsed.length} Medicine(s)',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
