import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';
import 'wagara_widgets.dart';

class AddTransactionSheet extends StatefulWidget {
  final List<CategoryModel> categories;
  final String currency;
  final double? initialAmount;
  final TransactionModel? editing;
  final Future<void> Function({
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  }) onSubmit;

  const AddTransactionSheet({
    super.key,
    required this.categories,
    required this.currency,
    this.initialAmount,
    this.editing,
    required this.onSubmit,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late String _type;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late String _date;
  String? _categoryId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _type = e?.type ?? 'expense';
    _amountCtrl = TextEditingController(
      text: e != null
          ? formatAmountInput(e.amount, widget.currency)
          : (widget.initialAmount != null ? formatAmountInput(widget.initialAmount!, widget.currency) : ''),
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _date = e?.date ?? todayIso();
    _categoryId = e?.categoryId;
    _syncDefaultCategory();
  }

  void _syncDefaultCategory() {
    final matching = widget.categories.where((c) => c.type == _type).toList();
    if (matching.isEmpty) {
      _categoryId = null;
    } else if (!matching.any((c) => c.id == _categoryId)) {
      _categoryId = matching.first.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2018),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = toIsoDate(picked));
    }
  }

  Future<void> _save() async {
    final amount = parseAmountInput(_amountCtrl.text);
    if (amount <= 0) {
      setState(() => _error = 'Nominal harus lebih dari 0');
      return;
    }
    if (_categoryId == null) {
      setState(() => _error = 'Pilih kategori');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSubmit(
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        date: _date,
        note: _noteCtrl.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final filteredCats = widget.categories.where((c) => c.type == _type).toList();
    final isEdit = widget.editing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEdit ? 'Edit Transaksi' : 'Tambah Transaksi',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Tutup',
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedPillBar<String>(
              selectedValue: _type,
              options: [
                SegmentedPillOption(value: 'expense', label: 'Pengeluaran', activeColor: t.expenseSoft, activeTextColor: t.expenseText),
                SegmentedPillOption(value: 'income', label: 'Pemasukan', activeColor: t.incomeSoft, activeTextColor: t.incomeText),
              ],
              onChanged: (v) => setState(() {
                _type = v;
                _syncDefaultCategory();
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter(widget.currency)],
              autofocus: !isEdit,
              decoration: InputDecoration(
                labelText: 'Nominal (${widget.currency})',
                hintText: widget.currency == 'JPY' ? '5,000' : '50.000',
              ),
            ),
            const SizedBox(height: 12),
            UwitKuDropdownField<String>(
              key: ValueKey('sheet_cat_${_type}_$_categoryId'),
              value: _categoryId,
              labelText: 'Kategori',
              options: filteredCats
                  .map(
                    (c) => UwitKuDropdownOption(
                      value: c.id,
                      label: c.name,
                      dotColor: parseHexColor(c.color),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(9),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal',
                  suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                ),
                child: Text(formatShortDate(_date), style: const TextStyle(fontSize: 14)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: t.expenseText, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Menyimpan...' : (isEdit ? 'Simpan Perubahan' : 'Simpan Transaksi')),
            ),
          ],
        ),
      ),
    );
  }
}
