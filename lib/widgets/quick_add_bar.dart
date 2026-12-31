import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';
import 'wagara_widgets.dart';

class QuickAddBar extends StatefulWidget {
  final List<CategoryModel> categories;
  final String currency;
  final Future<void> Function({
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  }) onSubmit;

  const QuickAddBar({
    super.key,
    required this.categories,
    required this.currency,
    required this.onSubmit,
  });

  @override
  State<QuickAddBar> createState() => _QuickAddBarState();
}

class _QuickAddBarState extends State<QuickAddBar> {
  String _type = 'expense';
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  String? _categoryId;
  bool _saving = false;

  static const _idrNominals = [10000, 25000, 50000, 100000, 200000];
  static const _jpyNominals = [100, 500, 1000, 5000, 10000];

  @override
  void initState() {
    super.initState();
    _syncCategory();
  }

  @override
  void didUpdateWidget(covariant QuickAddBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCategory();
  }

  void _syncCategory() {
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

  double get _parsedAmount => parseAmountInput(_amountCtrl.text);

  void _addNominal(int delta) {
    final next = (_parsedAmount + delta).round();
    final formatted = formatAmountInput(next, widget.currency);
    setState(() {
      _amountCtrl.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  String _nominalLabel(int val) {
    if (widget.currency == 'JPY') {
      return val >= 1000 ? '+¥${val ~/ 1000}k' : '+¥$val';
    }
    return '+${val ~/ 1000}rb';
  }

  Future<void> _submit() async {
    final amount = _parsedAmount;
    if (amount <= 0 || _categoryId == null || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        date: todayIso(),
        note: _noteCtrl.text.trim(),
      );
      if (mounted) {
        _amountCtrl.clear();
        _noteCtrl.clear();
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final filtered = widget.categories.where((c) => c.type == _type).toList();
    final nominals = widget.currency == 'JPY' ? _jpyNominals : _idrNominals;
    final symbol = widget.currency == 'JPY' ? '¥' : 'Rp';

    return SeigaihaCard(
      showMotif: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.bolt, size: 18, color: t.accentPrimary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Pencatatan Cepat',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: t.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: t.bgCanvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: t.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PillTab(
                      label: 'Keluar',
                      active: _type == 'expense',
                      activeBg: t.expenseSoft,
                      activeFg: t.expenseText,
                      inactiveFg: t.textSecondary,
                      onTap: () => setState(() {
                        _type = 'expense';
                        _syncCategory();
                      }),
                    ),
                    _PillTab(
                      label: 'Masuk',
                      active: _type == 'income',
                      activeBg: t.incomeSoft,
                      activeFg: t.incomeText,
                      inactiveFg: t.textSecondary,
                      onTap: () => setState(() {
                        _type = 'income';
                        _syncCategory();
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 860;
              final isTablet = constraints.maxWidth >= 560;
              final amountField = TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter(widget.currency)],
                style: tabularStyle(const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 6),
                    child: Text(
                      symbol,
                      style: TextStyle(fontWeight: FontWeight.w700, color: t.textSecondary, fontSize: 12.5),
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  hintText: '0',
                ),
              );

              Widget buildChip(int val) {
                return InkWell(
                  onTap: () => _addNominal(val),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 36,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: t.bgElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _nominalLabel(val),
                        style: tabularStyle(TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: t.textPrimary)),
                      ),
                    ),
                  ),
                );
              }

              final categoryField = UwitKuDropdownField<String>(
                key: ValueKey('quick_cat_${_type}_$_categoryId'),
                value: _categoryId,
                hintText: 'Kategori',
                options: filtered
                    .map(
                      (c) => UwitKuDropdownOption(
                        value: c.id,
                        label: c.name,
                        dotColor: parseHexColor(c.color),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              );

              final noteField = TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(hintText: 'Catatan singkat...'),
              );

              final submitBtn = FilledButton.icon(
                onPressed: (_saving || _parsedAmount <= 0 || _categoryId == null) ? null : _submit,
                icon: const Icon(Icons.add, size: 18),
                label: Text(_saving ? '...' : 'Simpan'),
              );

              if (isWide) {
                return Row(
                  children: [
                    SizedBox(width: 150, child: amountField),
                    const SizedBox(width: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final val in nominals) buildChip(val)],
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: categoryField),
                    const SizedBox(width: 10),
                    Expanded(child: noteField),
                    const SizedBox(width: 10),
                    submitBtn,
                  ],
                );
              }

              if (isTablet) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: 170, child: amountField),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: [
                              for (var i = 0; i < nominals.length; i++) ...[
                                if (i > 0) const SizedBox(width: 6),
                                Expanded(child: buildChip(nominals[i])),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(flex: 4, child: categoryField),
                        const SizedBox(width: 8),
                        Expanded(flex: 5, child: noteField),
                        const SizedBox(width: 8),
                        submitBtn,
                      ],
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  amountField,
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < nominals.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(child: buildChip(nominals[i])),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  categoryField,
                  const SizedBox(height: 8),
                  noteField,
                  const SizedBox(height: 10),
                  submitBtn,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PillTab extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;
  final VoidCallback onTap;

  const _PillTab({
    required this.label,
    required this.active,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? activeFg : inactiveFg),
        ),
      ),
    );
  }
}
