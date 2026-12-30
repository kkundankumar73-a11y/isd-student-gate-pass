import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/models.dart';
import 'gate_pass_store.dart';
import 'ist_clock.dart';

enum ReportType {
  dailyMovement,
  currentlyOutside,
  notReturnedBy6Pm,
  goneHome,
  goneToMarket,
  medicalVisit,
  goingAlone,
  visitorEntryExit,
  staffActivity,
}

extension ReportTypeX on ReportType {
  String get title {
    switch (this) {
      case ReportType.dailyMovement:
        return 'Daily Student Movement Report';
      case ReportType.currentlyOutside:
        return 'Students Currently Outside Campus';
      case ReportType.notReturnedBy6Pm:
        return 'Students Not Returned by 6 PM';
      case ReportType.goneHome:
        return 'Students Gone Home';
      case ReportType.goneToMarket:
        return 'Students Gone to Market';
      case ReportType.medicalVisit:
        return 'Medical Visit Report';
      case ReportType.goingAlone:
        return 'Students Going Home Alone Report';
      case ReportType.visitorEntryExit:
        return 'Visitor Entry & Exit Report';
      case ReportType.staffActivity:
        return 'Staff-wise Activity Report';
    }
  }
}

class ExportedReportFile {
  final String filename;
  final String format; // PDF, XLS, CSV
  final Uint8List bytes;
  final String? savedPath;
  final int rowCount;

  const ExportedReportFile({
    required this.filename,
    required this.format,
    required this.bytes,
    this.savedPath,
    required this.rowCount,
  });
}

/// Pure-Dart zero-dependency report exporter supporting CSV, Excel (.xls
/// SpreadsheetML), and valid PDF 1.4 documents covering all 18 daily report
/// columns required by International School of Dumka.
class ReportExporter {
  static const List<String> dailyHeaders = [
    'Serial No',
    'Student Name',
    'Hostel Roll No',
    'Class',
    'Checkout Purpose',
    'Accompanying Person',
    'Parent / Guardian Name',
    'Mobile Number',
    'Checkout Date',
    'Checkout Time',
    'Check-in Date',
    'Check-in Time',
    'Total Time Outside',
    'Current Status',
    'Digital Signature Ref',
    'Photograph Ref',
    'Staff Member Name',
    'Approval Details',
  ];

  static List<GatePassTransaction> filterTransactions(
    GatePassStore store, {
    required ReportType type,
    String? dateKey,
    String? classFilter,
    HostelCategory? hostelFilter,
    String? purposeFilter,
  }) {
    Iterable<GatePassTransaction> rows = store.transactions;

    if (dateKey != null && dateKey.isNotEmpty) {
      rows = rows.where((t) =>
          t.checkoutTimeIso.startsWith(dateKey) ||
          (t.checkinTimeIso != null && t.checkinTimeIso!.startsWith(dateKey)));
    }
    if (classFilter != null && classFilter.isNotEmpty && classFilter != 'All') {
      rows = rows.where((t) => t.classSection == classFilter);
    }
    if (hostelFilter != null) {
      rows = rows.where((t) => t.hostelCategory == hostelFilter);
    }
    if (purposeFilter != null &&
        purposeFilter.isNotEmpty &&
        purposeFilter != 'All') {
      rows = rows.where((t) => t.purposeName == purposeFilter);
    }

    switch (type) {
      case ReportType.dailyMovement:
      case ReportType.staffActivity:
        return rows.toList();
      case ReportType.currentlyOutside:
        return rows.where((t) => t.isOutside).toList();
      case ReportType.notReturnedBy6Pm:
        return rows.where(store.isTransactionOverdue).toList();
      case ReportType.goneHome:
        return rows.where((t) => t.isHomePurpose).toList();
      case ReportType.goneToMarket:
        return rows
            .where((t) => t.purposeName.toLowerCase().contains('market'))
            .toList();
      case ReportType.medicalVisit:
        return rows
            .where((t) =>
                t.purposeName.toLowerCase().contains('medical') ||
                t.purposeName.toLowerCase().contains('hospital'))
            .toList();
      case ReportType.goingAlone:
        return rows.where((t) => t.goingHomeAlone).toList();
      case ReportType.visitorEntryExit:
        return const [];
    }
  }

  static List<List<String>> buildRows(
    GatePassStore store, {
    required ReportType type,
    String? dateKey,
    String? classFilter,
    HostelCategory? hostelFilter,
    String? purposeFilter,
  }) {
    final now = store.clock.nowIst();

    if (type == ReportType.visitorEntryExit) {
      final list = store.visitors.where((v) {
        if (dateKey != null && dateKey.isNotEmpty) {
          return v.entryTimeIso.startsWith(dateKey);
        }
        return true;
      }).toList();
      return List.generate(list.length, (i) {
        final v = list[i];
        final entryDt = IstClock.parseIst(v.entryTimeIso);
        final exitDt =
            v.exitTimeIso != null ? IstClock.parseIst(v.exitTimeIso!) : null;
        return [
          '${i + 1}',
          v.visitorName,
          v.mobile,
          v.visitorType == VisitorType.student
              ? 'Meet Student (${v.studentName} - ${v.hostelRollNo})'
              : 'Meet ${v.personToMeet}',
          v.purpose,
          IstClock.formatDate(entryDt),
          IstClock.formatTime(entryDt),
          exitDt != null ? IstClock.formatTime(exitDt) : '-',
          v.isInside ? 'INSIDE CAMPUS' : 'EXITED',
          v.staffName,
        ];
      });
    }

    final txs = filterTransactions(
      store,
      type: type,
      dateKey: dateKey,
      classFilter: classFilter,
      hostelFilter: hostelFilter,
      purposeFilter: purposeFilter,
    );

    return List.generate(txs.length, (i) {
      final t = txs[i];
      final outDt = IstClock.parseIst(t.checkoutTimeIso);
      final inDt =
          t.checkinTimeIso != null ? IstClock.parseIst(t.checkinTimeIso!) : null;
      final status = t.isReturned
          ? 'INSIDE CAMPUS'
          : (store.isTransactionOverdue(t)
              ? 'RETURN OVERDUE (6 PM)'
              : 'OUTSIDE CAMPUS');
      final approval = t.managementApproved
          ? 'Approved by ${t.approvedBy}'
          : (t.isAuthorisedGuardian ? 'Authorised Guardian' : 'Standard');
      return [
        '${i + 1}',
        t.studentName,
        t.hostelRollNo,
        t.classSection,
        t.purposeName,
        t.accompanyingRelation,
        t.accompanyingPersonName,
        t.accompanyingMobile,
        IstClock.formatDate(outDt),
        IstClock.formatTime(outDt),
        inDt != null ? IstClock.formatDate(inDt) : '-',
        inDt != null ? IstClock.formatTime(inDt) : '-',
        IstClock.formatDurationOutside(t.checkoutTimeIso, t.checkinTimeIso, now),
        status,
        t.hasDigitalSignature ? 'SIG-${t.passNo}' : 'None',
        t.photoRef.isEmpty ? '-' : t.photoRef,
        t.checkinStaffName.isEmpty
            ? t.checkoutStaffName
            : '${t.checkoutStaffName} / ${t.checkinStaffName}',
        approval,
      ];
    });
  }

  static List<String> headersFor(ReportType type) {
    if (type == ReportType.visitorEntryExit) {
      return const [
        'S.No',
        'Visitor Name',
        'Mobile',
        'Meeting Target',
        'Purpose',
        'Date',
        'Entry Time',
        'Exit Time',
        'Status',
        'Staff Member',
      ];
    }
    return dailyHeaders;
  }

  /// Generate CSV string & bytes.
  static ExportedReportFile generateCsv(
    GatePassStore store, {
    required ReportType type,
    String? dateKey,
    String? classFilter,
    HostelCategory? hostelFilter,
    String? purposeFilter,
    String? saveDirectory,
  }) {
    final headers = headersFor(type);
    final rows = buildRows(
      store,
      type: type,
      dateKey: dateKey,
      classFilter: classFilter,
      hostelFilter: hostelFilter,
      purposeFilter: purposeFilter,
    );

    final sb = StringBuffer();
    sb.writeln(headers.map(_csvEscape).join(','));
    for (final row in rows) {
      sb.writeln(row.map(_csvEscape).join(','));
    }

    final bytes = Uint8List.fromList(utf8.encode(sb.toString()));
    final dateTag = dateKey ?? IstClock.dateKey(store.clock.nowIst());
    final filename = 'ISD_${type.name}_$dateTag.csv';
    final saved = _writeOptional(saveDirectory, filename, bytes);
    return ExportedReportFile(
      filename: filename,
      format: 'CSV',
      bytes: bytes,
      savedPath: saved,
      rowCount: rows.length,
    );
  }

  /// Generate Excel-compatible SpreadsheetML (.xls) file that opens directly in
  /// Microsoft Excel, LibreOffice Calc, and Google Sheets.
  static ExportedReportFile generateExcel(
    GatePassStore store, {
    required ReportType type,
    String? dateKey,
    String? classFilter,
    HostelCategory? hostelFilter,
    String? purposeFilter,
    String? saveDirectory,
  }) {
    final headers = headersFor(type);
    final rows = buildRows(
      store,
      type: type,
      dateKey: dateKey,
      classFilter: classFilter,
      hostelFilter: hostelFilter,
      purposeFilter: purposeFilter,
    );
    final dateTag = dateKey ?? IstClock.dateKey(store.clock.nowIst());

    final sb = StringBuffer();
    sb.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    sb.writeln('<?mso-application progid="Excel.Sheet"?>');
    sb.writeln(
        '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">');
    sb.writeln('<Worksheet ss:Name="ISD Report"><Table>');

    // Title row
    sb.writeln(
        '<Row><Cell><Data ss:Type="String">${_xmlEscape("INTERNATIONAL SCHOOL OF DUMKA - ${type.title} ($dateTag)")}</Data></Cell></Row>');

    // Header row
    sb.write('<Row>');
    for (final h in headers) {
      sb.write('<Cell><Data ss:Type="String">${_xmlEscape(h)}</Data></Cell>');
    }
    sb.writeln('</Row>');

    // Data rows
    for (final row in rows) {
      sb.write('<Row>');
      for (final cell in row) {
        sb.write(
            '<Cell><Data ss:Type="String">${_xmlEscape(cell)}</Data></Cell>');
      }
      sb.writeln('</Row>');
    }

    sb.writeln('</Table></Worksheet></Workbook>');

    final bytes = Uint8List.fromList(utf8.encode(sb.toString()));
    final filename = 'ISD_${type.name}_$dateTag.xls';
    final saved = _writeOptional(saveDirectory, filename, bytes);
    return ExportedReportFile(
      filename: filename,
      format: 'XLS',
      bytes: bytes,
      savedPath: saved,
      rowCount: rows.length,
    );
  }

  /// Generate a clean, standards-compliant PDF 1.4 report document in pure Dart.
  static ExportedReportFile generatePdf(
    GatePassStore store, {
    required ReportType type,
    String? dateKey,
    String? classFilter,
    HostelCategory? hostelFilter,
    String? purposeFilter,
    String? saveDirectory,
  }) {
    final rows = buildRows(
      store,
      type: type,
      dateKey: dateKey,
      classFilter: classFilter,
      hostelFilter: hostelFilter,
      purposeFilter: purposeFilter,
    );
    final dateTag = dateKey ?? IstClock.dateKey(store.clock.nowIst());

    final lines = <String>[
      'INTERNATIONAL SCHOOL OF DUMKA (ISD)',
      'Motto: Truth, Harmony & Excellence | Time Zone: Asia/Kolkata (IST)',
      '${type.title} | Date: $dateTag | Total Records: ${rows.length}',
      '----------------------------------------------------------------------------------------------------',
    ];

    if (rows.isEmpty) {
      lines.add('No movement records found for the selected date and filters.');
    } else if (type == ReportType.visitorEntryExit) {
      for (final r in rows) {
        lines.add(
            '#${r[0]} ${r[1]} (${r[2]}) | ${r[3]} | Purpose: ${r[4]} | In: ${r[6]} Out: ${r[7]} | ${r[8]} | Staff: ${r[9]}');
      }
    } else {
      for (final r in rows) {
        lines.add(
            '#${r[0]} ${r[1]} (${r[2]}, ${r[3]}) | Purpose: ${r[4]} | With: ${r[6]} (${r[5]}, ${r[7]})');
        lines.add(
            '    Out: ${r[8]} ${r[9]} | In: ${r[10]} ${r[11]} | Duration: ${r[12]} | Status: ${r[13]}');
        lines.add(
            '    Sig: ${r[14]} | Photo: ${r[15]} | Staff: ${r[16]} | Approval: ${r[17]}');
      }
    }

    final bytes = _buildMinimalPdf(lines);
    final filename = 'ISD_${type.name}_$dateTag.pdf';
    final saved = _writeOptional(saveDirectory, filename, bytes);
    return ExportedReportFile(
      filename: filename,
      format: 'PDF',
      bytes: bytes,
      savedPath: saved,
      rowCount: rows.length,
    );
  }

  static Uint8List _buildMinimalPdf(List<String> lines) {
    // Build a valid multi-line A4 Landscape PDF 1.4 document.
    final content = StringBuffer();
    content.writeln('BT');
    content.writeln('/F1 12 Tf');
    content.writeln('36 560 Td');
    content.writeln('15 TL');
    for (int i = 0; i < lines.length && i < 34; i++) {
      if (i == 1) {
        content.writeln('/F1 9 Tf');
        content.writeln('13 TL');
      }
      final safe = _pdfEscape(lines[i]);
      if (i == 0) {
        content.writeln('($safe) Tj');
      } else {
        content.writeln('T* ($safe) Tj');
      }
    }
    content.writeln('ET');
    final streamStr = content.toString();

    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>\nendobj\n',
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
      '5 0 obj\n<< /Length ${streamStr.length} >>\nstream\n$streamStr\nendstream\nendobj\n',
    ];

    final out = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(out.length);
      out.write(obj);
    }
    final xrefPos = out.length;
    out.writeln('xref');
    out.writeln('0 ${objects.length + 1}');
    out.writeln('0000000000 65535 f ');
    for (int i = 1; i < offsets.length; i++) {
      out.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    out.writeln('trailer');
    out.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
    out.writeln('startxref');
    out.writeln('$xrefPos');
    out.writeln('%%EOF');

    return Uint8List.fromList(latin1.encode(out.toString()));
  }

  static String? _writeOptional(
      String? dirPath, String filename, Uint8List bytes) {
    if (dirPath == null || dirPath.isEmpty) return null;
    try {
      final dir = Directory(dirPath);
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final file = File('${dir.path}/$filename');
      file.writeAsBytesSync(bytes);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  static String _csvEscape(String value) {
    final v = value.replaceAll('"', '""');
    if (v.contains(',') || v.contains('"') || v.contains('\n')) {
      return '"$v"';
    }
    return v;
  }

  static String _xmlEscape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _pdfEscape(String s) {
    final ascii = s.replaceAll(RegExp(r'[^\x20-\x7E]'), '?');
    return ascii
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }
}
