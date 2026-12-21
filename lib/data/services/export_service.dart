import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../features/money_management/models/money_transaction.dart';
import '../../features/money_management/models/savings_entry.dart';
import '../repositories/money_repository.dart';
import 'category_service.dart';
import 'storage_service.dart';

/// What goes into an exported statement. Lets the owner show a parent the
/// spending without the savings, for example.
class ExportOptions {
  const ExportOptions({
    required this.cycleIds,
    this.includeAllowance = true,
    this.includeExpenses = true,
    this.includeSavings = false,
    this.title = 'Statement',
    this.owner = '',
  });

  /// Cycles to include, e.g. `2026-11`.
  final List<String> cycleIds;

  /// Money received: allowance and other income.
  final bool includeAllowance;
  final bool includeExpenses;

  /// Savings movements and the amount saved per wallet.
  final bool includeSavings;
  final String title;
  final String owner;

  bool get hasContent => includeAllowance || includeExpenses || includeSavings;
}

/// Builds statements (PDF and CSV) from the finance ledger.
class ExportService {
  ExportService(this._repo);

  final MoneyRepository _repo;

  /// Every cycle that has any activity, newest first, always including the
  /// current one.
  List<String> availableCycles() {
    final ids = <String>{_repo.currentMonthId};
    final stamps = <int>[
      for (final t in _repo.getTransactions()) t.dateMs,
      for (final e in _repo.getSavingsEntries()) e.dateMs,
      for (final t in _repo.getTransfers()) t.dateMs,
    ].where((ms) => ms > 0);
    if (stamps.isNotEmpty) {
      final first = DateTime.fromMillisecondsSinceEpoch(
        stamps.reduce((a, b) => a < b ? a : b),
      );
      var id = _repo.monthIdFromDate(first);
      final last = _repo.currentMonthId;
      var guard = 0;
      while (guard++ < 240) {
        ids.add(id);
        if (id == last) break;
        id = _repo.nextMonthId(id);
      }
    }
    final list = ids.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  /// Short code for the PDF (the standard PDF fonts cannot draw symbols
  /// such as the taka sign).
  static String get currencyCode {
    final cur = StorageService.getString('currency', fallback: 'BDT (৳)');
    final code = cur.split(' ').first.trim();
    return code.isEmpty ? 'BDT' : code;
  }

  static final _num = NumberFormat('#,##0.00', 'en_US');
  static String money(double v) => '$currencyCode ${_num.format(v)}';

  /// The built-in PDF fonts only cover Latin-1; anything else becomes "?".
  static String _safe(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0x2013 || r == 0x2014) {
        b.write('-');
      } else if (r == 0x2019 || r == 0x2018) {
        b.write("'");
      } else if (r < 0x100) {
        b.writeCharCode(r);
      } else {
        b.write('?');
      }
    }
    return b.toString();
  }

  // ── CSV ─────────────────────────────────────────────────────

  String buildCsv(ExportOptions o) {
    final wallets = {for (final w in _repo.getWallets()) w.id: w.name};
    final dateFmt = DateFormat('yyyy-MM-dd');
    String q(String v) {
      final needs = v.contains(',') || v.contains('"') || v.contains('\n');
      return needs ? '"${v.replaceAll('"', '""')}"' : v;
    }

    String f(double v) => v.toStringAsFixed(2);

    final sb = StringBuffer()
      ..writeln('DayLee ${o.title}')
      ..writeln('Generated,${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}');
    for (final id in o.cycleIds) {
      final s = _repo.computeCycleSummary(id);
      sb
        ..writeln()
        ..writeln('Cycle,${q(_repo.cycleTitleFromId(id))},${q(_repo.cycleLabelFromId(id))}');
      if (o.includeAllowance) {
        sb.writeln('Received (allowance & income),${f(s.receivedTotal)}');
      }
      if (o.includeExpenses) sb.writeln('Spent,${f(s.spentTotal)}');
      if (o.includeSavings) sb.writeln('Moved to savings,${f(-s.savingsTotal)}');

      if (o.includeAllowance) {
        sb
          ..writeln()
          ..writeln('Received')
          ..writeln('Date,Wallet,Source,Note,Amount');
        for (final t in _cycleTransactions(id, MoneyTransactionType.income)) {
          sb.writeln(
            '${dateFmt.format(DateTime.fromMillisecondsSinceEpoch(t.dateMs))},'
            '${q(wallets[t.sourceWalletId] ?? 'Unknown')},${q(CategoryService.label(t.category))},'
            '${q(t.note)},${f(t.amount)}',
          );
        }
      }
      if (o.includeExpenses) {
        sb
          ..writeln()
          ..writeln('Expenses')
          ..writeln('Date,Wallet,Category,Note,Amount');
        for (final t in _cycleTransactions(id, MoneyTransactionType.expense)) {
          sb.writeln(
            '${dateFmt.format(DateTime.fromMillisecondsSinceEpoch(t.dateMs))},'
            '${q(wallets[t.sourceWalletId] ?? 'Unknown')},${q(CategoryService.label(t.category))},'
            '${q(t.note)},${f(t.amount)}',
          );
        }
      }
      if (o.includeSavings) {
        sb
          ..writeln()
          ..writeln('Savings')
          ..writeln('Date,Wallet,Type,Note,Amount');
        for (final e in _cycleSavings(id)) {
          sb.writeln(
            '${dateFmt.format(DateTime.fromMillisecondsSinceEpoch(e.dateMs))},'
            '${q(wallets[e.walletId] ?? 'Unknown')},${savingsEntryTypeToString(e.type)},'
            '${q(e.note)},${f(e.amount)}',
          );
        }
      }
    }
    if (o.includeSavings) {
      sb
        ..writeln()
        ..writeln('Saved right now')
        ..writeln('Wallet,Savings');
      for (final w in _repo.getWallets()) {
        sb.writeln('${q(w.name)},${f(w.savingsBalance)}');
      }
    }
    return sb.toString();
  }

  // ── Data helpers ────────────────────────────────────────────

  List<MoneyTransaction> _cycleTransactions(
    String monthId,
    MoneyTransactionType type,
  ) {
    final start = _repo.monthStartFromId(monthId).millisecondsSinceEpoch;
    final end = _repo.monthEndExclusiveFromId(monthId).millisecondsSinceEpoch;
    return _repo
        .getTransactions()
        .where(
          (t) =>
              t.type == type &&
              t.category != MoneyRepository.adjustmentCategory &&
              t.dateMs >= start &&
              t.dateMs < end,
        )
        .toList()
      ..sort((a, b) => a.dateMs.compareTo(b.dateMs));
  }

  List<SavingsEntry> _cycleSavings(String monthId) {
    final start = _repo.monthStartFromId(monthId).millisecondsSinceEpoch;
    final end = _repo.monthEndExclusiveFromId(monthId).millisecondsSinceEpoch;
    return _repo
        .getSavingsEntries()
        .where((e) => e.dateMs >= start && e.dateMs < end)
        .toList()
      ..sort((a, b) => a.dateMs.compareTo(b.dateMs));
  }

  // ── PDF ─────────────────────────────────────────────────────

  static const PdfColor _brand = PdfColor.fromInt(0xFF059669);
  static const PdfColor _pink = PdfColor.fromInt(0xFF34D399);
  static const PdfColor _brandSoft = PdfColor.fromInt(0xFFE6F6EE);
  static const PdfColor _ink = PdfColor.fromInt(0xFF10231A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF5B7266);
  static const PdfColor _line = PdfColor.fromInt(0xFFD6E8DD);
  static const PdfColor _zebra = PdfColor.fromInt(0xFFF4FAF7);
  static const PdfColor _green = PdfColor.fromInt(0xFF16A34A);
  static const PdfColor _red = PdfColor.fromInt(0xFFDC2626);
  static const PdfColor _amber = PdfColor.fromInt(0xFFF59E0B);
  static const PdfColor _blue = PdfColor.fromInt(0xFF2563EB);

  pw.MemoryImage? _logoImage;

  /// The real DayLee logo (the same PNG as the app icon).
  pw.Widget _logo(double size) {
    final img = _logoImage;
    if (img == null) return pw.SizedBox(width: size, height: size);
    return pw.SizedBox(width: size, height: size, child: pw.Image(img));
  }

  static PdfColor _pdf(dynamic flutterColor) =>
      PdfColor.fromInt((flutterColor.toARGB32() as int) | 0xFF000000);

  Future<Uint8List> buildPdf(ExportOptions o) async {
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      _logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {
      _logoImage = null; // the statement still prints without the logo
    }
    final doc = pw.Document(
      title: 'DayLee ${o.title}',
      author: 'DayLee',
      creator: 'DayLee',
    );
    final wallets = {for (final w in _repo.getWallets()) w.id: w.name};
    final dateFmt = DateFormat('d MMM');
    final generated = DateFormat('d MMM yyyy, h:mm a').format(DateTime.now());
    final cycles = [...o.cycleIds]..sort();

    final rangeLabel = cycles.isEmpty
        ? ''
        : (cycles.length == 1
              ? _repo.cycleTitleFromId(cycles.first)
              : '${_repo.cycleTitleFromId(cycles.first)} - ${_repo.cycleTitleFromId(cycles.last)}');

    var totalReceived = 0.0, totalSpent = 0.0, totalSaved = 0.0;
    for (final id in cycles) {
      final s = _repo.computeCycleSummary(id);
      totalReceived += s.receivedTotal;
      totalSpent += s.spentTotal;
      totalSaved += -s.savingsTotal;
    }
    final lastSummary = cycles.isEmpty ? null : _repo.computeCycleSummary(cycles.last);
    final lastLeft = lastSummary == null
        ? 0.0
        : lastSummary.closingTotal - (o.includeSavings ? 0 : lastSummary.savingsTotal);

    pw.Widget card(String label, String value, PdfColor color) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: _line),
          ),
          child: pw.Row(
            children: [
              pw.Container(
                width: 3,
                height: 30,
                decoration: pw.BoxDecoration(
                  color: color,
                  borderRadius: pw.BorderRadius.circular(2),
                ),
              ),
              pw.SizedBox(width: 9),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(_safe(label.toUpperCase()),
                        style: const pw.TextStyle(fontSize: 7, color: _muted, letterSpacing: 0.6)),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _safe(value),
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    pw.Widget sectionTitle(String t, {PdfColor color = _brand}) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 16, bottom: 7),
      child: pw.Row(
        children: [
          pw.Container(
            width: 4,
            height: 12,
            decoration: pw.BoxDecoration(color: color, borderRadius: pw.BorderRadius.circular(2)),
          ),
          pw.SizedBox(width: 7),
          pw.Text(
            _safe(t),
            style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: _ink),
          ),
        ],
      ),
    );

    /// A titled table made of separate row widgets, so a page break can fall
    /// between rows (the title, header and first row always stay together).
    List<pw.Widget> tableSection(
      String title,
      PdfColor titleColor,
      List<String> head,
      List<List<String>> rows, {
      int amountCol = -1,
      PdfColor amountColor = _ink,
      List<double>? flex,
    }) {
      final f = flex ?? List<double>.filled(head.length, 1);
      pw.Widget line(List<String> cells, {bool header = false, int index = 0, bool last = false}) {
        return pw.Container(
          decoration: header
              ? const pw.BoxDecoration(
                  gradient: pw.LinearGradient(colors: [_brand, _pink]),
                  borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(8)),
                )
              : pw.BoxDecoration(
                  color: index.isOdd ? _zebra : PdfColors.white,
                  border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.4)),
                ),
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5.5),
          child: pw.Row(
            children: [
              for (var c = 0; c < head.length; c++)
                pw.Expanded(
                  flex: (f[c] * 100).round(),
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                    child: pw.Text(
                      _safe(cells[c]),
                      textAlign: c == amountCol ? pw.TextAlign.right : pw.TextAlign.left,
                      maxLines: 1,
                      style: header
                          ? pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white)
                          : pw.TextStyle(
                              fontSize: 9,
                              color: c == amountCol ? amountColor : _ink,
                              fontWeight: c == amountCol ? pw.FontWeight.bold : pw.FontWeight.normal,
                            ),
                    ),
                  ),
                ),
            ],
          ),
        );
      }

      if (rows.isEmpty) {
        return [
          sectionTitle(title, color: titleColor),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(color: _zebra, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Text(
              'Nothing recorded in this cycle.',
              style: const pw.TextStyle(fontSize: 9, color: _muted),
            ),
          ),
        ];
      }
      return [
        // A Container is not splittable, so the title, header and first row
        // always travel together to the next page.
        pw.Inseparable(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              sectionTitle(title, color: titleColor),
              line(head, header: true),
              line(rows.first, index: 0),
            ],
          ),
        ),
        for (var r = 1; r < rows.length; r++) line(rows[r], index: r),
      ];
    }

    pw.Widget statementTable(CycleSummary s) {
      // Savings moves only appear when the owner chose to include savings;
      // otherwise they are left out of every figure so nothing hints at them.
      final sc = o.includeSavings ? s.savingsCash : 0.0;
      final so = o.includeSavings ? s.savingsOnline : 0.0;
      final other = s.transfersCash + sc + s.adjustmentsCash;
      final otherOnline = s.transfersOnline + so + s.adjustmentsOnline;
      final leftCash = s.closingCash - (o.includeSavings ? 0 : s.savingsCash);
      final leftOnline = s.closingOnline - (o.includeSavings ? 0 : s.savingsOnline);
      final rows = <List<String>>[
        ['Brought forward', money(s.openingCash), money(s.openingOnline), money(s.openingTotal)],
        ['Received', money(s.receivedCash), money(s.receivedOnline), money(s.receivedTotal)],
        ['Spent', '-${money(s.spentCash)}', '-${money(s.spentOnline)}', '-${money(s.spentTotal)}'],
        [
          'Other movements',
          money(other),
          money(otherOnline),
          money(other + otherOnline),
        ],
        ['Left', money(leftCash), money(leftOnline), money(leftCash + leftOnline)],
      ];
      return pw.ClipRRect(
        horizontalRadius: 8,
        verticalRadius: 8,
        child: pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(2.2),
            1: pw.FlexColumnWidth(2),
            2: pw.FlexColumnWidth(2),
            3: pw.FlexColumnWidth(2),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: _brandSoft),
              children: [
                for (final h in ['Cycle statement', 'Cash', 'Online', 'Total'])
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                    child: pw.Text(
                      h,
                      textAlign: h == 'Cycle statement' ? pw.TextAlign.left : pw.TextAlign.right,
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _brand),
                    ),
                  ),
              ],
            ),
            for (var r = 0; r < rows.length; r++)
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: r == rows.length - 1 ? _brandSoft : PdfColors.white,
                  border: const pw.Border(bottom: pw.BorderSide(color: _line, width: 0.4)),
                ),
                children: [
                  for (var c = 0; c < 4; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                      child: pw.Text(
                        _safe(rows[r][c]),
                        textAlign: c == 0 ? pw.TextAlign.left : pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: (r == rows.length - 1 || c == 3)
                              ? pw.FontWeight.bold
                              : pw.FontWeight.normal,
                          color: r == 1 && c > 0
                              ? _green
                              : (r == 2 && c > 0 ? _red : _ink),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
    }

    pw.Widget dailyChart(CycleSummary s) {
      final days = s.dailyExpenses;
      final peak = days.fold<double>(0, (m, v) => v > m ? v : m);
      if (days.isEmpty || peak <= 0) return pw.SizedBox();
      final peakDay = days.indexOf(peak);
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(height: 4),
          pw.Container(
            height: 62,
            padding: const pw.EdgeInsets.fromLTRB(6, 6, 6, 0),
            decoration: pw.BoxDecoration(color: _zebra, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++)
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 0.8),
                      child: pw.Container(
                        height: days[i] <= 0 ? 1.5 : 4 + 48 * (days[i] / peak),
                        decoration: pw.BoxDecoration(
                          color: i == peakDay ? _amber : (days[i] <= 0 ? _line : _brand),
                          borderRadius: const pw.BorderRadius.vertical(top: pw.Radius.circular(1.5)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(_safe(dateFmt.format(s.start)), style: const pw.TextStyle(fontSize: 7, color: _muted)),
              pw.Text(
                _safe('Highest: ${money(peak)} on ${dateFmt.format(s.start.add(Duration(days: peakDay)))}'),
                style: const pw.TextStyle(fontSize: 7, color: _muted),
              ),
              pw.Text(
                _safe(dateFmt.format(s.endExclusive.subtract(const Duration(days: 1)))),
                style: const pw.TextStyle(fontSize: 7, color: _muted),
              ),
            ],
          ),
        ],
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(34, 30, 34, 38),
        ),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Row(
                  children: [
                    _logo(16),
                    pw.SizedBox(width: 7),
                    pw.Text('DayLee',
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _brand)),
                    pw.Spacer(),
                    pw.Text(_safe(rangeLabel), style: const pw.TextStyle(fontSize: 8, color: _muted)),
                  ],
                ),
              ),
        footer: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _line, width: 0.6))),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated by DayLee on $generated',
                style: const pw.TextStyle(fontSize: 7.5, color: _muted),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 7.5, color: _muted),
              ),
            ],
          ),
        ),
        build: (ctx) {
          final widgets = <pw.Widget>[
            // ── Cover
            pw.Container(
              padding: const pw.EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: pw.BoxDecoration(
                gradient: const pw.LinearGradient(
                  colors: [_brand, _pink],
                  begin: pw.Alignment.topLeft,
                  end: pw.Alignment.bottomRight,
                ),
                borderRadius: pw.BorderRadius.circular(16),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      _logo(22),
                      pw.SizedBox(width: 8),
                      pw.Text('DayLee',
                          style: pw.TextStyle(
                              fontSize: 12, color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    _safe(o.title),
                    style: pw.TextStyle(fontSize: 26, color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    _safe([
                      rangeLabel,
                      if (o.owner.trim().isNotEmpty) 'Prepared for ${o.owner.trim()}',
                    ].join('    |    ')),
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            pw.Row(
              children: [
                if (o.includeAllowance) ...[card('Received', money(totalReceived), _green), pw.SizedBox(width: 8)],
                if (o.includeExpenses) ...[card('Spent', money(totalSpent), _red), pw.SizedBox(width: 8)],
                card('Left to spend', money(lastLeft), _brand),
                if (o.includeSavings) ...[pw.SizedBox(width: 8), card('Moved to savings', money(totalSaved), _blue)],
              ],
            ),
          ];

          for (final id in cycles) {
            final s = _repo.computeCycleSummary(id);
            widgets.add(pw.SizedBox(height: 20));
            widgets.add(
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: pw.BoxDecoration(
                  color: _brandSoft,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      _safe(_repo.cycleTitleFromId(id)),
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _brand),
                    ),
                    pw.Text(
                      _safe(_repo.cycleLabelFromId(id)),
                      style: const pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ],
                ),
              ),
            );
            widgets.add(pw.SizedBox(height: 8));
            widgets.add(statementTable(s));

            if (o.includeAllowance) {
              final rows = _cycleTransactions(id, MoneyTransactionType.income);
              widgets.addAll(
                tableSection(
                  'Allowance & income',
                  _green,
                  ['Date', 'Wallet', 'Source', 'Note', 'Amount'],
                  [
                    for (final t in rows)
                      [
                        dateFmt.format(DateTime.fromMillisecondsSinceEpoch(t.dateMs)),
                        wallets[t.sourceWalletId] ?? 'Unknown',
                        CategoryService.label(t.category),
                        t.note,
                        money(t.amount),
                      ],
                  ],
                  amountCol: 4,
                  amountColor: _green,
                  flex: const [1.1, 1.6, 1.6, 2.4, 1.8],
                ),
              );
              widgets.add(_totalLine('Total received', s.receivedTotal, _green));
            }

            if (o.includeExpenses) {
              final rows = _cycleTransactions(id, MoneyTransactionType.expense);
              final cats = s.categoryExpenses.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              if (cats.isNotEmpty && s.spentTotal > 0) {
                widgets.add(sectionTitle('Where the money went', color: _red));
                widgets.add(_categoryBars(cats, s.spentTotal));
                widgets.add(pw.SizedBox(height: 6));
                widgets.add(dailyChart(s));
              }
              widgets.addAll(
                tableSection(
                  'Expenses',
                  _red,
                  ['Date', 'Wallet', 'Category', 'Note', 'Amount'],
                  [
                    for (final t in rows)
                      [
                        dateFmt.format(DateTime.fromMillisecondsSinceEpoch(t.dateMs)),
                        wallets[t.sourceWalletId] ?? 'Unknown',
                        CategoryService.label(t.category),
                        t.note,
                        money(t.amount),
                      ],
                  ],
                  amountCol: 4,
                  amountColor: _red,
                  flex: const [1.1, 1.6, 1.6, 2.4, 1.8],
                ),
              );
              widgets.add(_totalLine('Total spent', s.spentTotal, _red));
            }

            if (o.includeSavings) {
              final rows = _cycleSavings(id);
              widgets.addAll(
                tableSection(
                  'Savings',
                  _blue,
                  ['Date', 'Wallet', 'Type', 'Note', 'Amount'],
                  [
                    for (final e in rows)
                      [
                        dateFmt.format(DateTime.fromMillisecondsSinceEpoch(e.dateMs)),
                        wallets[e.walletId] ?? 'Unknown',
                        e.type == SavingsEntryType.deposit ? 'Saved' : 'Released',
                        e.note,
                        money(e.amount),
                      ],
                  ],
                  amountCol: 4,
                  amountColor: _blue,
                  flex: const [1.1, 1.6, 1.6, 2.4, 1.8],
                ),
              );
            }
          }

          if (o.includeSavings) {
            widgets.addAll(
              tableSection(
                'Saved right now',
                _blue,
                ['Wallet', 'Savings'],
                [
                  for (final w in _repo.getWallets()) [w.name, money(w.savingsBalance)],
                ],
                amountCol: 1,
                amountColor: _blue,
                flex: const [3, 2],
              ),
            );
          }
          widgets.add(pw.SizedBox(height: 18));
          widgets.add(
            pw.Center(
              child: pw.Text(
                'End of statement',
                style: const pw.TextStyle(fontSize: 8, color: _muted),
              ),
            ),
          );
          return widgets;
        },
      ),
    );
    return doc.save();
  }

  pw.Widget _totalLine(String label, double value, PdfColor color) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 7),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Text('$label:   ', style: const pw.TextStyle(fontSize: 9.5, color: _muted)),
        pw.Text(
          _safe(money(value)),
          style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: color),
        ),
      ],
    ),
  );

  pw.Widget _categoryBars(List<MapEntry<String, double>> cats, double total) {
    return pw.Column(
      children: [
        for (final e in cats.take(8))
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 7,
                  height: 7,
                  decoration: pw.BoxDecoration(
                    color: _pdf(CategoryService.color(e.key)),
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.SizedBox(width: 6),
                pw.SizedBox(
                  width: 84,
                  child: pw.Text(
                    _safe(CategoryService.label(e.key)),
                    style: const pw.TextStyle(fontSize: 9, color: _ink),
                  ),
                ),
                pw.Expanded(
                  child: pw.Container(
                    height: 7,
                    decoration: pw.BoxDecoration(color: _line, borderRadius: pw.BorderRadius.circular(4)),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          flex: ((e.value / total).clamp(0.02, 1.0) * 1000).round(),
                          child: pw.Container(
                            decoration: pw.BoxDecoration(
                              color: _pdf(CategoryService.color(e.key)),
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: ((1 - (e.value / total).clamp(0.02, 1.0)) * 1000).round().clamp(1, 1000),
                          child: pw.SizedBox(),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(
                  width: 112,
                  child: pw.Text(
                    _safe('${money(e.value)}  (${(e.value / total * 100).round()}%)'),
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9, color: _ink),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
