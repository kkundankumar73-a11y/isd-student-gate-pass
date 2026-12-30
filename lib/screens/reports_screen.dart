import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/file_download_service.dart';
import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../services/report_exporter.dart';
import '../theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  final GatePassStore store;
  const ReportsScreen({super.key, required this.store});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportType _type = ReportType.dailyMovement;
  late DateTime _selectedDate;
  bool _filterByDate = true;
  String _classFilter = 'All';
  HostelCategory? _hostelFilter;
  String _purposeFilter = 'All';
  ExportedReportFile? _lastExport;
  SavedLocalFileResult? _lastSaved;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.store.clock.nowIst();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _filterByDate = true;
      });
    }
  }

  Future<void> _export(String format) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final dateKey = _filterByDate ? IstClock.dateKey(_selectedDate) : null;

      late ExportedReportFile file;
      if (format == 'PDF') {
        file = ReportExporter.generatePdf(
          widget.store,
          type: _type,
          dateKey: dateKey,
          classFilter: _classFilter,
          hostelFilter: _hostelFilter,
          purposeFilter: _purposeFilter,
        );
      } else if (format == 'XLS') {
        file = ReportExporter.generateExcel(
          widget.store,
          type: _type,
          dateKey: dateKey,
          classFilter: _classFilter,
          hostelFilter: _hostelFilter,
          purposeFilter: _purposeFilter,
        );
      } else {
        file = ReportExporter.generateCsv(
          widget.store,
          type: _type,
          dateKey: dateKey,
          classFilter: _classFilter,
          hostelFilter: _hostelFilter,
          purposeFilter: _purposeFilter,
        );
      }

      final saved = await FileDownloadService.saveToDownloads(
        filename: file.filename,
        format: file.format,
        bytes: file.bytes,
      );

      if (!mounted) return;
      setState(() {
        _lastExport = file;
        _lastSaved = saved;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: IsdTheme.bottleGreen,
          duration: const Duration(seconds: 5),
          content: Text(
            'Saved ${file.format} to ${saved.displayPath}',
          ),
          action: saved.uri != null
              ? SnackBarAction(
                  label: 'OPEN',
                  textColor: IsdTheme.goldenYellow,
                  onPressed: () => FileDownloadService.openSavedFile(
                    uri: saved.uri,
                    format: file.format,
                  ),
                )
              : null,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: IsdTheme.statusOutsideRed,
          content: Text('Failed to save report: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateKey = _filterByDate ? IstClock.dateKey(_selectedDate) : null;
    final headers = ReportExporter.headersFor(_type);
    final rows = ReportExporter.buildRows(
      widget.store,
      type: _type,
      dateKey: dateKey,
      classFilter: _classFilter,
      hostelFilter: _hostelFilter,
      purposeFilter: _purposeFilter,
    );

    final classes = <String>{
      'All',
      ...widget.store.students.map((s) => s.classSection),
    }.toList();
    final purposes = <String>{
      'All',
      ...widget.store.purposes.map((p) => p.nameEn),
    }.toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        DropdownButtonFormField<ReportType>(
          initialValue: _type,
          decoration: const InputDecoration(
            labelText: 'Select Report Type',
            prefixIcon: Icon(Icons.description),
          ),
          items: ReportType.values
              .map((r) => DropdownMenuItem(value: r, child: Text(r.title)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _type = v);
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(_filterByDate
                    ? 'Date: ${IstClock.formatDate(_selectedDate)}'
                    : 'All Dates'),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('All Dates'),
              selected: !_filterByDate,
              onSelected: (v) => setState(() => _filterByDate = !v),
            ),
          ],
        ),
        if (_type != ReportType.visitorEntryExit) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _classFilter,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: classes
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _classFilter = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _purposeFilter,
                  decoration: const InputDecoration(labelText: 'Purpose'),
                  items: purposes
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _purposeFilter = v);
                  },
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),

        // Download Buttons: PDF, Excel, CSV (Saves directly to Downloads/ISD_Gate_Pass/)
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: IsdTheme.statusOutsideRed,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: _isSaving ? null : () => _export('PDF'),
                icon: const Icon(Icons.picture_as_pdf, size: 18),
                label: const Text('PDF'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: IsdTheme.statusInsideGreen,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: _isSaving ? null : () => _export('XLS'),
                icon: const Icon(Icons.table_chart, size: 18),
                label: const Text('Excel'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: IsdTheme.shieldTeal,
                  minimumSize: const Size(0, 44),
                ),
                onPressed: _isSaving ? null : () => _export('CSV'),
                icon: const Icon(Icons.download, size: 18),
                label: const Text('CSV'),
              ),
            ),
          ],
        ),

        if (_lastExport != null && _lastSaved != null) ...[
          const SizedBox(height: 10),
          Card(
            color: IsdTheme.bottleGreenLight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: IsdTheme.statusInsideGreen),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Downloaded ${_lastExport!.filename}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Saved to: ${_lastSaved!.displayPath}\n'
                    'Format: ${_lastExport!.format} • ${_lastExport!.rowCount} record(s) • ${_lastExport!.bytes.length} bytes',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (_lastSaved!.uri != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => FileDownloadService.openSavedFile(
                              uri: _lastSaved!.uri,
                              format: _lastExport!.format,
                            ),
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Open File'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => FileDownloadService.shareSavedFile(
                              uri: _lastSaved!.uri,
                              filename: _lastExport!.filename,
                              format: _lastExport!.format,
                            ),
                            icon: const Icon(Icons.share, size: 16),
                            label: const Text('Share'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 12),
        Text(
          'PREVIEW (${rows.length} record${rows.length == 1 ? "" : "s"})',
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 13,
            color: IsdTheme.bottleGreenDark,
          ),
        ),
        const SizedBox(height: 6),
        if (rows.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('No records match the selected filters.')),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor:
                  WidgetStateProperty.all(IsdTheme.bottleGreenLight),
              columns: headers
                  .map((h) => DataColumn(
                        label: Text(
                          h,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ))
                  .toList(),
              rows: rows
                  .map((r) => DataRow(
                        cells: r
                            .map((c) => DataCell(Text(c,
                                style: const TextStyle(fontSize: 12))))
                            .toList(),
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }
}
