import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/file_transfer.dart';
import '../utils/formatters.dart';
import '../widgets/grouped_transactions.dart';
import '../widgets/wagara_widgets.dart';

class TransactionsScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onAddTransaction;
  final void Function(TransactionModel tx) onEditTransaction;

  const TransactionsScreen({
    super.key,
    required this.controller,
    required this.onAddTransaction,
    required this.onEditTransaction,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filterType = 'all';
  String _filterCategory = 'all';
  String _query = '';

  void _openExportCsvDialog(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;
    final filename = 'uwitku-transaksi-${todayIso()}.csv';
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('Konfirmasi Ekspor CSV', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(dlgCtx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Unduh file CSV otomatis siap buka di Excel?', style: TextStyle(fontSize: 13, color: t.textPrimary)),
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
                  Text('Format: CSV UTF-8 (Excel-ready)', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                  const SizedBox(height: 3),
                  Text('Jumlah data: ${c.transactions.length} transaksi', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dlgCtx).pop(), child: const Text('Batal')),
          FilledButton.icon(
            onPressed: () async {
              final saved = await downloadTextFile(
                filename: filename,
                content: c.exportTransactionsCsv(),
                mimeType: 'text/csv;charset=utf-8',
              );
              if (dlgCtx.mounted) Navigator.of(dlgCtx).pop();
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

  Future<void> _confirmAndImportCsv(BuildContext context, String sourceName, String content) async {
    final t = context.uwit;
    final c = widget.controller;
    final validCount = c.countValidCsvRows(content);
    if (validCount <= 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada baris transaksi valid pada CSV (format: tanggal,tipe,kategori,catatan,nominal).')),
        );
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmCtx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: const Text('Konfirmasi Impor CSV', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Yakin ingin mengimpor data transaksi dari:', style: TextStyle(fontSize: 13, color: t.textPrimary)),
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
                  Text('Sumber: $sourceName', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textPrimary)),
                  const SizedBox(height: 3),
                  Text('$validCount transaksi valid siap diimpor', style: TextStyle(fontSize: 11.5, color: t.incomeText, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(confirmCtx).pop(false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.of(confirmCtx).pop(true),
            child: const Text('Ya, Impor'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final count = await c.importTransactionsCsv(content);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count transaksi berhasil diimpor')),
        );
      }
    }
  }

  void _openImportCsvDialog(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;
    final ctrl = TextEditingController();
    var busy = false;
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (dlgCtx, setDlgState) => AlertDialog(
          backgroundColor: t.bgSurface,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Impor CSV', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              IconButton(onPressed: busy ? null : () => Navigator.of(dlgCtx).pop(), icon: const Icon(Icons.close, size: 18)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Format otomatis: tanggal,tipe,kategori,catatan,nominal',
                  style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final picked = await pickTextFile(accept: '.csv,text/csv');
                          if (picked == null) {
                            if (dlgCtx.mounted) {
                              ScaffoldMessenger.of(dlgCtx).showSnackBar(
                                const SnackBar(content: Text('File tidak dipilih. Anda juga bisa tempel CSV di bawah.')),
                              );
                            }
                            return;
                          }
                          if (dlgCtx.mounted) Navigator.of(dlgCtx).pop();
                          if (context.mounted) {
                            await _confirmAndImportCsv(context, picked.name, picked.content);
                          }
                        },
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: const Text('Pilih File (.csv)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final saved = await downloadTextFile(
                            filename: 'uwitku-template.csv',
                            content: c.generateCsvTemplate(),
                            mimeType: 'text/csv;charset=utf-8',
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(saved == null ? 'Penyimpanan dibatalkan' : 'Template $saved berhasil disimpan'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.download_outlined, size: 17),
                  label: const Text('Unduh Template (.csv)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Atau tempel isi CSV di sini',
                    hintText: '2026-12-30,expense,Belanja,Groceries,50000',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.of(dlgCtx).pop(), child: const Text('Batal')),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      final raw = ctrl.text.trim();
                      if (raw.isEmpty) return;
                      setDlgState(() => busy = true);
                      if (dlgCtx.mounted) Navigator.of(dlgCtx).pop();
                      if (context.mounted) {
                        await _confirmAndImportCsv(context, 'Teks CSV', raw);
                      }
                    },
              child: Text(busy ? 'Memproses...' : 'Lanjut Impor'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;

    final effectiveFilterCategory =
        (_filterCategory == 'all' || c.categories.any((cat) => cat.id == _filterCategory)) ? _filterCategory : 'all';

    final filtered = c.transactions.where((tx) {
      if (_filterType != 'all' && tx.type != _filterType) return false;
      if (effectiveFilterCategory != 'all' && tx.categoryId != effectiveFilterCategory) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final qDigits = q.replaceAll(RegExp(r'[^0-9]'), '');
        final matchesText = tx.categoryName.toLowerCase().contains(q) || (tx.note?.toLowerCase().contains(q) ?? false);
        final matchesAmount = (qDigits.isNotEmpty && tx.amount.round().toString().contains(qDigits)) ||
            formatCurrency(tx.amount, c.currency).toLowerCase().contains(q);
        return matchesText || matchesAmount;
      }
      return true;
    }).toList();

    final netTotal = filtered.fold<double>(0, (sum, tx) => sum + (tx.type == 'income' ? tx.amount : -tx.amount));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openImportCsvDialog(context),
                  icon: const Icon(Icons.upload_file_outlined, size: 17),
                  label: const Text('Impor CSV', overflow: TextOverflow.ellipsis),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: c.transactions.isEmpty ? null : () => _openExportCsvDialog(context),
                  icon: const Icon(Icons.download_outlined, size: 17),
                  label: const Text('Ekspor CSV', overflow: TextOverflow.ellipsis),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: widget.onAddTransaction,
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Tambah', overflow: TextOverflow.ellipsis),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ),
            ],
          ),
        ),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final searchField = TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari kategori, catatan, atau nominal...',
                  prefixIcon: Icon(Icons.search, size: 19),
                ),
                onChanged: (v) => setState(() => _query = v.trim()),
              );
              final typeFilter = SegmentedPillBar<String>(
                selectedValue: _filterType,
                options: [
                  const SegmentedPillOption(value: 'all', label: 'Semua'),
                  SegmentedPillOption(value: 'expense', label: 'Pengeluaran', activeColor: t.expenseSoft, activeTextColor: t.expenseText),
                  SegmentedPillOption(value: 'income', label: 'Pemasukan', activeColor: t.incomeSoft, activeTextColor: t.incomeText),
                ],
                onChanged: (v) => setState(() => _filterType = v),
              );
              final categoryFilter = UwitKuDropdownField<String>(
                key: ValueKey('tx_cat_$effectiveFilterCategory'),
                value: effectiveFilterCategory,
                labelText: 'Kategori',
                options: [
                  const UwitKuDropdownOption(value: 'all', label: 'Semua Kategori'),
                  ...c.categories.map(
                    (cat) => UwitKuDropdownOption(
                      value: cat.id,
                      label: cat.name,
                      dotColor: parseHexColor(cat.color),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _filterCategory = v ?? 'all'),
              );

              if (constraints.maxWidth >= 680) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 4, child: searchField),
                    const SizedBox(width: 10),
                    Expanded(flex: 4, child: typeFilter),
                    const SizedBox(width: 10),
                    Expanded(flex: 3, child: categoryFilter),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  searchField,
                  const SizedBox(height: 10),
                  typeFilter,
                  const SizedBox(height: 12),
                  categoryFilter,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          pinkMotif: true,
          padding: const EdgeInsets.all(16),
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 38, color: t.textSecondary),
                        const SizedBox(height: 8),
                        Text('Tidak ada transaksi yang sesuai filter.', textAlign: TextAlign.center, style: TextStyle(color: t.textSecondary)),
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GroupedTransactions(
                      transactions: filtered,
                      currency: c.currency,
                      hideAmounts: c.hideAmounts,
                      onEdit: widget.onEditTransaction,
                      onDelete: c.deleteTransaction,
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total (${filtered.length} transaksi)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.textPrimary),
                        ),
                        Text(
                          '${netTotal < 0 ? '−' : netTotal > 0 ? '+' : ''}${formatCurrency(netTotal.abs(), c.currency, hidden: c.hideAmounts)}',
                          style: tabularStyle(
                            TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: netTotal >= 0 ? t.incomeText : t.expenseText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
