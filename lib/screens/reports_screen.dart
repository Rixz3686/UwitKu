import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/file_transfer.dart';
import '../utils/formatters.dart';
import '../widgets/wagara_widgets.dart';

class ReportsScreen extends StatefulWidget {
  final AppController controller;
  const ReportsScreen({super.key, required this.controller});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _rangeMode = '6m'; // weekly | 6m | 12m | multi
  String _viewMode = 'cashflow'; // cashflow | net
  String _compareStart = '';
  String _compareEnd = '';
  int _reviewYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final prevMonthStart = DateTime(now.year, now.month - 1, 1);
    final prevMonthEnd = DateTime(now.year, now.month, 0);
    _compareStart = toIsoDate(prevMonthStart);
    _compareEnd = toIsoDate(prevMonthEnd);
  }

  List<MonthlyHistoryPoint> _buildChartPoints(AppController c) {
    if (_rangeMode == 'weekly') {
      final now = DateTime.now();
      final out = <MonthlyHistoryPoint>[];
      var running = 0.0;
      for (var w = 7; w >= 0; w--) {
        final endDt = now.subtract(Duration(days: w * 7));
        final startDt = endDt.subtract(const Duration(days: 6));
        final sIso = toIsoDate(startDt);
        final eIso = toIsoDate(endDt);
        double inc = 0;
        double exp = 0;
        for (final tx in c.allTransactions) {
          if (tx.date.compareTo(sIso) >= 0 && tx.date.compareTo(eIso) <= 0) {
            if (tx.type == 'income') {
              inc += tx.amount;
            } else {
              exp += tx.amount;
            }
          }
        }
        final net = inc - exp;
        running += net;
        out.add(MonthlyHistoryPoint(
          ym: sIso,
          label: '${startDt.day}/${startDt.month}',
          income: inc,
          expense: exp,
          net: net,
          endingBalance: running,
        ));
      }
      return out;
    }
    if (_rangeMode == 'multi') {
      final byYear = <String, (double, double)>{};
      for (final tx in c.allTransactions) {
        if (tx.date.length < 4) continue;
        final yr = tx.date.substring(0, 4);
        final prev = byYear[yr] ?? (0.0, 0.0);
        byYear[yr] = tx.type == 'income' ? (prev.$1 + tx.amount, prev.$2) : (prev.$1, prev.$2 + tx.amount);
      }
      final years = byYear.keys.toList()..sort();
      if (years.isEmpty) return c.historical;
      var running = 0.0;
      return [
        for (final yr in years)
          () {
            final pair = byYear[yr]!;
            final net = pair.$1 - pair.$2;
            running += net;
            return MonthlyHistoryPoint(ym: yr, label: yr, income: pair.$1, expense: pair.$2, net: net, endingBalance: running);
          }(),
      ];
    }
    return c.historical;
  }

  void _openMonthDetailDialog(BuildContext context, MonthlyHistoryPoint row) {
    final t = context.uwit;
    final c = widget.controller;
    final txs = c.allTransactions.where((tx) => tx.date.startsWith(row.ym)).toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text('Detail Transaksi: ${row.label}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: SizedBox(
          width: 440,
          height: 300,
          child: txs.isEmpty
              ? Center(child: Text('Tidak ada transaksi pada periode ini.', style: TextStyle(color: t.textSecondary)))
              : ListView.separated(
                  itemCount: txs.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: t.borderSubtle),
                  itemBuilder: (_, i) {
                    final tx = txs[i];
                    final isInc = tx.type == 'income';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(tx.note?.isNotEmpty == true ? tx.note! : tx.categoryName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text('${formatShortDate(tx.date)} · ${tx.categoryName}', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                      trailing: Text(
                        '${isInc ? '+' : '−'}${formatCurrency(tx.amount, c.currency, hidden: c.hideAmounts)}',
                        style: tabularStyle(TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: isInc ? t.incomeText : t.expenseText)),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _openExportReportDialog(BuildContext context, AppController c) {
    final t = context.uwit;
    final (pStart, pEnd) = c.currentPeriodRange;
    final filename = 'uwitku-laporan-${todayIso()}.csv';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('Konfirmasi Ekspor Laporan', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Unduh laporan keuangan lengkap format Excel/CSV?', style: TextStyle(fontSize: 13, color: t.textPrimary)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.bgCanvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: t.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nama file: $filename', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textPrimary)),
                  const SizedBox(height: 3),
                  Text('Periode: ${formatShortDate(pStart)} - ${formatShortDate(pEnd)}', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                  const SizedBox(height: 3),
                  Text('Jumlah data: ${c.transactions.length} transaksi', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
          FilledButton.icon(
            onPressed: () async {
              final saved = await downloadTextFile(
                filename: filename,
                content: c.exportReportCsv(),
                mimeType: 'text/csv;charset=utf-8',
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(saved == null ? 'Penyimpanan dibatalkan' : 'File $saved berhasil disimpan'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.download_outlined, size: 17),
            label: const Text('Ya, Unduh'),
          ),
        ],
      ),
    );
  }

  void _openPrintSummaryDialog(BuildContext context, AppController c) {
    final t = context.uwit;
    final (pStart, pEnd) = c.currentPeriodRange;
    final s = c.summary;
    final filename = 'uwitku-ringkasan-${todayIso()}.txt';
    final lines = [
      'LAPORAN KEUANGAN UWITKU',
      'Periode: ${formatShortDate(pStart)} - ${formatShortDate(pEnd)}',
      'Total Pemasukan: ${formatCurrency(s.totalIncome, c.currency)}',
      'Total Pengeluaran: ${formatCurrency(s.totalExpense, c.currency)}',
      'Arus Kas Bersih: ${formatCurrency(s.totalIncome - s.totalExpense, c.currency)}',
      '',
      'Kategori Pengeluaran:',
      ...s.expenseByCategory.where((e) => e.total > 0).map((e) => '- ${e.name}: ${formatCurrency(e.total, c.currency)}'),
    ].join('\n');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('Konfirmasi Ekspor Ringkasan', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: SelectableText(lines, style: tabularStyle(TextStyle(fontSize: 12, color: t.textPrimary))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: lines));
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ringkasan laporan disalin')));
              }
            },
            icon: const Icon(Icons.copy_all_outlined, size: 16),
            label: const Text('Salin'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final saved = await downloadTextFile(filename: filename, content: lines);
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(saved == null ? 'Penyimpanan dibatalkan' : 'File $saved berhasil disimpan'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.download_outlined, size: 16),
            label: const Text('Ya, Unduh'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;
    final s = c.summary;
    final cur = c.currency;
    final hide = c.hideAmounts;
    final hist = c.historical;
    final chartPoints = _buildChartPoints(c);
    final ratio = s.totalIncome > 0 ? (s.totalExpense / s.totalIncome * 100) : 0.0;

    const dowLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final dowTotals = List<double>.filled(7, 0);
    final byDate = <String, (int, double)>{};
    final yearStr = _reviewYear.toString();
    double cmpInc = 0;
    double cmpExp = 0;
    double yrInc = 0;
    double yrExp = 0;
    final yrCats = <String, double>{};

    for (final tx in c.allTransactions) {
      if (tx.date.compareTo(_compareStart) >= 0 && tx.date.compareTo(_compareEnd) <= 0) {
        if (tx.type == 'income') {
          cmpInc += tx.amount;
        } else {
          cmpExp += tx.amount;
        }
      }
      if (tx.type == 'expense') {
        final dt = DateTime.tryParse(tx.date);
        if (dt != null) {
          dowTotals[(dt.weekday - 1).clamp(0, 6)] += tx.amount;
        }
      }
      final prev = byDate[tx.date] ?? (0, 0.0);
      byDate[tx.date] = (prev.$1 + 1, prev.$2 + tx.amount);
      if (tx.date.startsWith(yearStr)) {
        if (tx.type == 'income') {
          yrInc += tx.amount;
        } else {
          yrExp += tx.amount;
          yrCats[tx.categoryName] = (yrCats[tx.categoryName] ?? 0) + tx.amount;
        }
      }
    }

    final incDelta = s.totalIncome - cmpInc;
    final expDelta = s.totalExpense - cmpExp;
    final netDelta = (s.totalIncome - s.totalExpense) - (cmpInc - cmpExp);
    final maxDow = dowTotals.fold<double>(1, (m, v) => v > m ? v : m);

    final now = DateTime.now();
    final heatCells = <({String date, int count, double total})>[];
    double maxHeat = 1;
    for (var i = 89; i >= 0; i--) {
      final iso = toIsoDate(now.subtract(Duration(days: i)));
      final info = byDate[iso] ?? (0, 0.0);
      if (info.$2 > maxHeat) maxHeat = info.$2;
      heatCells.add((date: iso, count: info.$1, total: info.$2));
    }

    final yrNet = yrInc - yrExp;
    final yrSavingsRate = yrInc > 0 ? ((yrNet / yrInc) * 100).round() : 0;
    final topYrCat = yrCats.entries.isEmpty ? '-' : (yrCats.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openExportReportDialog(context, c),
                  icon: const Icon(Icons.table_chart_outlined, size: 17),
                  label: const Text('Ekspor Excel/CSV', overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openPrintSummaryDialog(context, c),
                  icon: const Icon(Icons.print_outlined, size: 17),
                  label: const Text('Ekspor PDF / Cetak', overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: t.warningSoft, borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.lightbulb_outline, size: 18, color: t.warning),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ringkasan Rasio', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: t.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      'Pengeluaran periode ini mencapai ${ratio.toStringAsFixed(1)}% dari total pemasukan. ${ratio > 80 ? 'Tinjau kategori terbesar agar tabungan tetap terjaga.' : 'Rasio pengeluaran masih dalam batas aman.'}',
                      style: tabularStyle(TextStyle(fontSize: 12, color: t.textSecondary)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          pinkMotif: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _rangeMode == 'weekly'
                    ? 'Grafik Arus Kas Mingguan'
                    : _rangeMode == 'multi'
                        ? 'Grafik Tren Multi-Tahun'
                        : (_rangeMode == '12m' ? 'Grafik Tren 12 Bulan' : 'Grafik Tren 6 Bulan'),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
              ),
              const SizedBox(height: 10),
              SegmentedPillBar<String>(
                selectedValue: _rangeMode,
                options: const [
                  SegmentedPillOption(value: 'weekly', label: 'Mingguan'),
                  SegmentedPillOption(value: '6m', label: '6 Bulan'),
                  SegmentedPillOption(value: '12m', label: '12 Bulan'),
                  SegmentedPillOption(value: 'multi', label: 'Multi-Tahun'),
                ],
                onChanged: (v) {
                  setState(() => _rangeMode = v);
                  if (v == '6m') c.setHistoricalMonths(6);
                  if (v == '12m') c.setHistoricalMonths(12);
                },
              ),
              const SizedBox(height: 6),
              SegmentedPillBar<String>(
                selectedValue: _viewMode,
                options: const [
                  SegmentedPillOption(value: 'cashflow', label: 'Arus Kas'),
                  SegmentedPillOption(value: 'net', label: 'Saldo'),
                ],
                onChanged: (v) => setState(() => _viewMode = v),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 220,
                child: chartPoints.isEmpty
                    ? Center(child: Text('Belum ada data historis.', style: TextStyle(color: t.textSecondary)))
                    : RepaintBoundary(
                        child: CustomPaint(
                          painter: _CashflowChartPainter(
                            points: chartPoints,
                            viewMode: _viewMode,
                            currency: cur,
                            hideAmounts: hide,
                            incomeColor: t.incomeText,
                            expenseColor: t.expenseText,
                            gridColor: t.borderSubtle,
                            labelColor: t.textSecondary,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _viewMode == 'cashflow'
                    ? [
                        _LegendDot(color: t.incomeText, label: 'Pemasukan'),
                        const SizedBox(width: 16),
                        _LegendDot(color: t.expenseText, label: 'Pengeluaran'),
                      ]
                    : [
                        _LegendDot(color: t.incomeText, label: 'Saldo Akhir'),
                      ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final tiles = [
              SummaryCardWidget(
                tone: SummaryCardTone.income,
                title: 'Pemasukan Periode',
                amount: s.totalIncome,
                currency: cur,
                hidden: hide,
                icon: Icons.south_west,
                hint: 'Total dana masuk',
              ),
              SummaryCardWidget(
                tone: SummaryCardTone.expense,
                title: 'Pengeluaran Periode',
                amount: s.totalExpense,
                currency: cur,
                hidden: hide,
                icon: Icons.north_east,
                hint: s.totalIncome > 0 ? '${ratio.toStringAsFixed(1)}% dari pemasukan' : 'Belum ada pemasukan',
              ),
              SummaryCardWidget(
                tone: s.balance >= 0 ? SummaryCardTone.sakura : SummaryCardTone.cream,
                title: 'Arus Kas Bersih',
                amount: s.balance,
                currency: cur,
                hidden: hide,
                icon: Icons.account_balance_wallet_outlined,
                hint: s.balance >= 0 ? 'Surplus periode ini' : 'Defisit periode ini',
              ),
            ];
            if (constraints.maxWidth >= 680) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tiles[0]),
                    const SizedBox(width: 10),
                    Expanded(child: tiles[1]),
                    const SizedBox(width: 10),
                    Expanded(child: tiles[2]),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tiles[0],
                const SizedBox(height: 8),
                tiles[1],
                const SizedBox(height: 8),
                tiles[2],
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Riwayat Bulanan (Ketuk untuk detail)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 10),
              for (final row in hist.reversed)
                InkWell(
                  onTap: () => _openMonthDetailDialog(context, row),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.borderSubtle))),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 62,
                          child: Text(row.label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: t.textPrimary)),
                        ),
                        Expanded(
                          child: Text(
                            '+${formatCurrency(row.income, cur, hidden: hide)}',
                            style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.incomeText)),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '-${formatCurrency(row.expense, cur, hidden: hide)}',
                            style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.expenseText)),
                          ),
                        ),
                        Text(
                          formatCurrency(row.net, cur, hidden: hide),
                          style: tabularStyle(
                            TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: row.net >= 0 ? t.incomeText : t.expenseText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Laporan Arus Kas (Cash Flow Statement)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 10),
              _CashflowRow(
                label: 'Arus Kas Masuk (Operasional)',
                value: '+${formatCurrency(s.totalIncome, cur, hidden: hide)}',
                color: t.incomeText,
                borderColor: t.borderSubtle,
              ),
              _CashflowRow(
                label: 'Arus Kas Keluar (Operasional)',
                value: '−${formatCurrency(s.totalExpense, cur, hidden: hide)}',
                color: t.expenseText,
                borderColor: t.borderSubtle,
              ),
              _CashflowRow(
                label: 'Arus Kas Bersih Periode Ini',
                value: formatCurrency(s.totalIncome - s.totalExpense, cur, hidden: hide),
                color: t.textPrimary,
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.compare_arrows, size: 18, color: t.accentPrimary),
                  const SizedBox(width: 8),
                  Text('Perbandingan Antarperiode', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(_compareStart) ?? DateTime.now(),
                          firstDate: DateTime(2018),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setState(() => _compareStart = toIsoDate(picked));
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Pembanding Mulai'),
                        child: Text(formatShortDate(_compareStart), style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(_compareEnd) ?? DateTime.now(),
                          firstDate: DateTime(2018),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setState(() => _compareEnd = toIsoDate(picked));
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Pembanding Akhir'),
                        child: Text(formatShortDate(_compareEnd), style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _DeltaBox(label: 'Delta Masuk', amount: incDelta, cur: cur, hide: hide)),
                  const SizedBox(width: 8),
                  Expanded(child: _DeltaBox(label: 'Delta Keluar', amount: expDelta, cur: cur, hide: hide)),
                  const SizedBox(width: 8),
                  Expanded(child: _DeltaBox(label: 'Delta Bersih', amount: netDelta, cur: cur, hide: hide)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pengeluaran per Hari (Senin–Minggu)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 10),
              for (var i = 0; i < 7; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 34,
                        child: Text(dowLabels[i], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (dowTotals[i] / maxDow).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: t.bgCanvas,
                            color: t.expense,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        formatCurrency(dowTotals[i], cur, hidden: hide),
                        style: tabularStyle(const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Heatmap Aktivitas Transaksi (90 Hari Terakhir)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: heatCells.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 13,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemBuilder: (_, idx) {
                  final h = heatCells[idx];
                  final intensity = h.total > 0 ? (h.total / maxHeat).clamp(0.22, 1.0) : 0.0;
                  return Tooltip(
                    message: '${h.date}: ${h.count} transaksi (${formatCurrency(h.total, cur, hidden: hide)})',
                    child: Container(
                      decoration: BoxDecoration(
                        color: intensity > 0 ? t.accentPrimary.withValues(alpha: intensity) : t.bgCanvas,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: t.borderSubtle),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Laporan Keuangan Tahunan ($_reviewYear)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 100,
                    child: UwitKuDropdownField<int>(
                      key: ValueKey('yr_rev_$_reviewYear'),
                      value: _reviewYear,
                      labelText: 'Tahun',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      options: [
                        for (final y in [now.year, now.year - 1, now.year - 2]) UwitKuDropdownOption(value: y, label: '$y'),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _reviewYear = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final yearBoxes = [
                    _YearBox(
                      label: 'Total Pemasukan',
                      value: formatCurrency(yrInc, cur, hidden: hide),
                      color: t.incomeText,
                    ),
                    _YearBox(
                      label: 'Total Pengeluaran',
                      value: formatCurrency(yrExp, cur, hidden: hide),
                      color: t.expenseText,
                    ),
                    _YearBox(
                      label: 'Tabungan Bersih ($yrSavingsRate%)',
                      value: formatCurrency(yrNet, cur, hidden: hide),
                      color: t.textPrimary,
                    ),
                    _YearBox(
                      label: 'Kategori Terbesar',
                      value: topYrCat,
                      color: t.textPrimary,
                    ),
                  ];

                  if (constraints.maxWidth >= 680) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < yearBoxes.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(child: yearBoxes[i]),
                          ],
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: yearBoxes[0]),
                            const SizedBox(width: 8),
                            Expanded(child: yearBoxes[1]),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: yearBoxes[2]),
                            const SizedBox(width: 8),
                            Expanded(child: yearBoxes[3]),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rincian Kategori Pengeluaran', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 10),
              if (s.expenseByCategory.every((e) => e.total == 0))
                Text('Belum ada data pengeluaran periode ini.', style: TextStyle(color: t.textSecondary, fontSize: 13))
              else
                for (final item in s.expenseByCategory.where((e) => e.total > 0))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            Text(
                              formatCurrency(item.total, cur, hidden: hide),
                              style: tabularStyle(const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: s.totalExpense > 0 ? (item.total / s.totalExpense).clamp(0.0, 1.0) : 0,
                            minHeight: 6,
                            backgroundColor: t.progressTrack,
                            color: parseHexColor(item.color),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CashflowRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color? borderColor;
  final bool bold;

  const _CashflowRow({
    required this.label,
    required this.value,
    required this.color,
    this.borderColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: borderColor != null ? BoxDecoration(border: Border(bottom: BorderSide(color: borderColor!))) : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: bold ? t.textPrimary : t.textSecondary),
            ),
          ),
          Text(value, style: tabularStyle(TextStyle(fontSize: 12.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w700, color: color))),
        ],
      ),
    );
  }
}

class _DeltaBox extends StatelessWidget {
  final String label;
  final double amount;
  final String cur;
  final bool hide;

  const _DeltaBox({required this.label, required this.amount, required this.cur, required this.hide});

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: t.bgCanvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: t.textSecondary), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(
            '${amount >= 0 ? '+' : ''}${formatCurrency(amount, cur, hidden: hide)}',
            style: tabularStyle(const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _YearBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _YearBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.bgCanvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: t.textSecondary), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(value, style: tabularStyle(TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.uwit.textSecondary)),
      ],
    );
  }
}

class _CashflowChartPainter extends CustomPainter {
  final List<MonthlyHistoryPoint> points;
  final String viewMode;
  final String currency;
  final bool hideAmounts;
  final Color incomeColor;
  final Color expenseColor;
  final Color gridColor;
  final Color labelColor;

  _CashflowChartPainter({
    required this.points,
    required this.viewMode,
    required this.currency,
    required this.hideAmounts,
    required this.incomeColor,
    required this.expenseColor,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const leftPad = 56.0;
    const rightPad = 14.0;
    const topPad = 14.0;
    const bottomPad = 26.0;
    final plotW = math.max(10.0, size.width - leftPad - rightPad);
    final plotH = math.max(10.0, size.height - topPad - bottomPad);

    double minVal = 0;
    double maxVal = 0;
    for (final p in points) {
      if (viewMode == 'net') {
        minVal = math.min(minVal, p.endingBalance);
        maxVal = math.max(maxVal, p.endingBalance);
      } else {
        maxVal = math.max(maxVal, math.max(p.income, p.expense));
      }
    }
    if (maxVal - minVal < 1) maxVal = minVal + 100;
    final span = maxVal - minVal;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final ratio = i / 4;
      final y = topPad + plotH * ratio;
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + plotW, y), gridPaint);
      final tickVal = maxVal - span * ratio;
      final tp = TextPainter(
        text: TextSpan(
          text: hideAmounts ? '•••' : formatShortTick(tickVal, currency),
          style: TextStyle(fontSize: 10, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 6, y - tp.height / 2));
    }

    double yFor(double v) => topPad + plotH - ((v - minVal) / span) * plotH;
    double xFor(int idx) => points.length == 1 ? leftPad + plotW / 2 : leftPad + (idx / (points.length - 1)) * plotW;

    for (var i = 0; i < points.length; i++) {
      if (points.length > 8 && i % 2 == 1 && i != points.length - 1) continue;
      final tp = TextPainter(
        text: TextSpan(text: points[i].label, style: TextStyle(fontSize: 10, color: labelColor)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(xFor(i) - tp.width / 2, topPad + plotH + 6));
    }

    void drawSeries(List<double> values, Color color) {
      final pts = [for (var i = 0; i < values.length; i++) Offset(xFor(i), yFor(values[i]))];
      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final midX = (pts[i].dx + pts[i + 1].dx) / 2;
        linePath.cubicTo(midX, pts[i].dy, midX, pts[i + 1].dy, pts[i + 1].dx, pts[i + 1].dy);
      }
      final baseY = yFor(minVal.clamp(0.0, maxVal));
      final areaPath = Path.from(linePath)
        ..lineTo(pts.last.dx, baseY)
        ..lineTo(pts.first.dx, baseY)
        ..close();

      canvas.drawPath(areaPath, Paint()..color = color.withValues(alpha: 0.14));
      canvas.drawPath(
        linePath,
        Paint()
          ..color = color
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke,
      );
      final dotPaint = Paint()..color = color;
      for (final pt in pts) {
        canvas.drawCircle(pt, 3.2, dotPaint);
      }
    }

    if (viewMode == 'net') {
      drawSeries(points.map((e) => e.endingBalance).toList(), incomeColor);
    } else {
      drawSeries(points.map((e) => e.income).toList(), incomeColor);
      drawSeries(points.map((e) => e.expense).toList(), expenseColor);
    }
  }

  @override
  bool shouldRepaint(covariant _CashflowChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.viewMode != viewMode ||
      oldDelegate.hideAmounts != hideAmounts ||
      oldDelegate.currency != currency ||
      oldDelegate.incomeColor != incomeColor ||
      oldDelegate.expenseColor != expenseColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelColor != labelColor;
}
