import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';
import '../widgets/wagara_widgets.dart';

class RecurringScreen extends StatefulWidget {
  final AppController controller;
  const RecurringScreen({super.key, required this.controller});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _amtCtrl = TextEditingController();
  final TextEditingController _tenorCtrl = TextEditingController(text: '12');

  String _type = 'expense';
  String? _categoryId;
  int _dayOfMonth = 1;
  String _kind = 'bill';
  String _billingCycle = 'monthly';
  String _kindFilter = 'all';
  bool _saving = false;
  String? _recordingId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amtCtrl.dispose();
    _tenorCtrl.dispose();
    super.dispose();
  }

  ({String label, Color bg, Color fg}) _dueStatus(RecurringModel r, UwitKuColors t) {
    if (!r.isActive) return (label: 'Nonaktif', bg: t.bgElevated, fg: t.textSecondary);
    final now = DateTime.now();
    final ymPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    if (r.lastPaidDate != null && r.lastPaidDate!.startsWith(ymPrefix)) {
      return (label: 'Paid', bg: t.incomeSoft, fg: t.incomeText);
    }
    if (now.day > r.dayOfMonth) {
      return (label: 'Overdue', bg: t.expenseSoft, fg: t.expenseText);
    }
    if (r.dayOfMonth - now.day <= 3) {
      return (label: 'Due Soon', bg: t.warningSoft, fg: t.warning);
    }
    return (label: 'Upcoming', bg: t.bgElevated, fg: t.textPrimary);
  }

  String _kindLabel(String k) {
    switch (k) {
      case 'subscription':
        return 'Langganan';
      case 'installment':
        return 'Cicilan';
      default:
        return 'Rutin';
    }
  }

  Future<void> _submitInline() async {
    final c = widget.controller;
    final name = _nameCtrl.text.trim();
    final amt = parseAmountInput(_amtCtrl.text);
    final cats = c.categories.where((cat) => cat.type == _type).toList();
    final catId = cats.any((cat) => cat.id == _categoryId) ? _categoryId : cats.firstOrNull?.id;
    if (name.isEmpty || amt <= 0 || catId == null) return;

    setState(() => _saving = true);
    try {
      final totTenor = _kind == 'installment' ? (int.tryParse(_tenorCtrl.text) ?? 12).clamp(1, 600) : 0;
      await c.createRecurring(
        name: name,
        type: _type,
        kind: _kind,
        amount: amt,
        categoryId: catId,
        dayOfMonth: _dayOfMonth,
        billingCycle: _billingCycle,
        totalInstallments: totTenor,
      );
      _nameCtrl.clear();
      _amtCtrl.clear();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openEditDialog(BuildContext context, RecurringModel editing) {
    final c = widget.controller;
    final nameCtrl = TextEditingController(text: editing.name);
    final amtCtrl = TextEditingController(text: formatAmountInput(editing.amount, c.currency));
    final totCtrl = TextEditingController(text: (editing.totalInstallments > 0 ? editing.totalInstallments : 12).toString());
    final paidCtrl = TextEditingController(text: editing.paidInstallments.toString());
    var day = editing.dayOfMonth;
    var kind = editing.kind;
    var cycle = editing.billingCycle;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final t = ctx.uwit;
          return AlertDialog(
            backgroundColor: t.bgSurface,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Edit Jadwal Rutin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama')),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter(c.currency)],
                    decoration: InputDecoration(labelText: 'Nominal (${c.currency})'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: UwitKuDropdownField<int>(
                          key: ValueKey('edit_rec_day_$day'),
                          value: day,
                          labelText: 'Tanggal (1-31)',
                          options: List.generate(31, (i) => UwitKuDropdownOption(value: i + 1, label: 'Tgl ${i + 1}')),
                          onChanged: (v) => setLocal(() => day = v ?? 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: UwitKuDropdownField<String>(
                          key: ValueKey('edit_rec_cycle_$cycle'),
                          value: cycle,
                          labelText: 'Siklus',
                          options: const [
                            UwitKuDropdownOption(value: 'monthly', label: 'Bulanan'),
                            UwitKuDropdownOption(value: 'yearly', label: 'Tahunan'),
                          ],
                          onChanged: (v) => setLocal(() => cycle = v ?? 'monthly'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  UwitKuDropdownField<String>(
                    key: ValueKey('edit_rec_kind_$kind'),
                    value: kind,
                    labelText: 'Jenis',
                    options: const [
                      UwitKuDropdownOption(value: 'bill', label: 'Rutin'),
                      UwitKuDropdownOption(value: 'subscription', label: 'Langganan'),
                      UwitKuDropdownOption(value: 'installment', label: 'Cicilan'),
                    ],
                    onChanged: (v) => setLocal(() => kind = v ?? 'bill'),
                  ),
                  if (kind == 'installment') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: totCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Total Tenor'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: paidCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Terbayar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final amt = parseAmountInput(amtCtrl.text);
                  if (name.isEmpty || amt <= 0) return;
                  final tot = kind == 'installment' ? (int.tryParse(totCtrl.text) ?? 12).clamp(1, 600) : 0;
                  final paid = kind == 'installment' ? (int.tryParse(paidCtrl.text) ?? 0).clamp(0, tot) : 0;
                  await c.updateRecurring(
                    id: editing.id,
                    name: name,
                    type: editing.type,
                    kind: kind,
                    amount: amt,
                    categoryId: editing.categoryId,
                    dayOfMonth: day,
                    isActive: editing.isActive,
                    billingCycle: cycle,
                    totalInstallments: tot,
                    paidInstallments: paid,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openPaymentsDialog(BuildContext context, RecurringModel item) {
    final t = context.uwit;
    final c = widget.controller;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text('Riwayat Pembayaran: ${item.name}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: SizedBox(
          width: 400,
          height: 240,
          child: FutureBuilder<List<RecurringPaymentModel>>(
            future: c.getRecurringPayments(item.id),
            builder: (_, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final payments = snap.data!;
              if (payments.isEmpty) {
                return Center(child: Text('Belum ada catatan pembayaran.', style: TextStyle(color: t.textSecondary)));
              }
              return ListView.separated(
                itemCount: payments.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: t.borderSubtle),
                itemBuilder: (_, i) {
                  final p = payments[i];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatShortDate(p.paidDate), style: TextStyle(fontSize: 13, color: t.textSecondary)),
                    trailing: Text(
                      formatCurrency(p.amount, c.currency, hidden: c.hideAmounts),
                      style: tabularStyle(const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  );
                },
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

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;
    final cur = c.currency;
    final hide = c.hideAmounts;
    final items = c.recurring;

    final activeExpenses = items.where((r) => r.isActive && r.type == 'expense').toList();
    final estThisMonth = activeExpenses.fold<double>(0, (s, r) => s + r.amount);
    final estNextMonth = activeExpenses.where((r) => r.billingCycle == 'monthly').fold<double>(0, (s, r) => s + r.amount);
    final totalInstallmentRem = activeExpenses
        .where((r) => r.kind == 'installment' && r.totalInstallments > 0)
        .fold<double>(0, (s, r) => s + r.amount * (r.totalInstallments - r.paidInstallments).clamp(0, r.totalInstallments));

    final cats = c.categories.where((cat) => cat.type == _type).toList();
    if (cats.isNotEmpty && !cats.any((cat) => cat.id == _categoryId)) {
      _categoryId = cats.first.id;
    }

    final filtered = _kindFilter == 'all' ? items : items.where((r) => r.kind == _kindFilter).toList();

    final byDay = <int, List<RecurringModel>>{};
    for (final r in items.where((x) => x.isActive)) {
      byDay.putIfAbsent(r.dayOfMonth, () => []).add(r);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              SummaryCardWidget(
                tone: SummaryCardTone.expense,
                title: 'Estimasi Rutin Bulan Ini',
                amount: estThisMonth,
                currency: cur,
                hidden: hide,
                icon: Icons.receipt_long_outlined,
                hint: '${activeExpenses.length} jadwal pengeluaran aktif',
              ),
              SummaryCardWidget(
                tone: SummaryCardTone.cream,
                title: 'Estimasi Rutin Bulan Depan',
                amount: estNextMonth,
                currency: cur,
                hidden: hide,
                icon: Icons.calendar_month_outlined,
                hint: 'Proyeksi siklus bulanan',
              ),
              SummaryCardWidget(
                tone: SummaryCardTone.sakura,
                title: 'Total Sisa Kewajiban Cicilan',
                amount: totalInstallmentRem,
                currency: cur,
                hidden: hide,
                icon: Icons.credit_card_outlined,
                hint: 'Akumulasi tenor tersisa',
              ),
            ];
            if (constraints.maxWidth >= 680) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 10),
                    Expanded(child: cards[1]),
                    const SizedBox(width: 10),
                    Expanded(child: cards[2]),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cards[0],
                const SizedBox(height: 8),
                cards[1],
                const SizedBox(height: 8),
                cards[2],
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tambah Jadwal Rutin', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama (mis. Sedekah / Internet / KPR)'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: UwitKuDropdownField<String>(
                      key: ValueKey('add_rec_type_$_type'),
                      value: _type,
                      labelText: 'Tipe',
                      options: const [
                        UwitKuDropdownOption(value: 'expense', label: 'Pengeluaran'),
                        UwitKuDropdownOption(value: 'income', label: 'Pemasukan'),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _type = v;
                          _categoryId = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _amtCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter(cur)],
                      decoration: InputDecoration(labelText: 'Nominal ($cur)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: UwitKuDropdownField<String>(
                      key: ValueKey('add_rec_cat_${_type}_$_categoryId'),
                      value: _categoryId,
                      labelText: 'Kategori',
                      options: cats
                          .map(
                            (cat) => UwitKuDropdownOption(
                              value: cat.id,
                              label: cat.name,
                              dotColor: parseHexColor(cat.color),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: UwitKuDropdownField<int>(
                      key: ValueKey('add_rec_day_$_dayOfMonth'),
                      value: _dayOfMonth,
                      labelText: 'Tanggal',
                      options: List.generate(31, (i) => UwitKuDropdownOption(value: i + 1, label: 'Tgl ${i + 1}')),
                      onChanged: (v) => setState(() => _dayOfMonth = v ?? 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: UwitKuDropdownField<String>(
                      key: ValueKey('add_rec_kind_$_kind'),
                      value: _kind,
                      labelText: 'Jenis',
                      options: const [
                        UwitKuDropdownOption(value: 'bill', label: 'Rutin (Sedekah, Tagihan, dll.)'),
                        UwitKuDropdownOption(value: 'subscription', label: 'Langganan'),
                        UwitKuDropdownOption(value: 'installment', label: 'Cicilan'),
                      ],
                      onChanged: (v) => setState(() => _kind = v ?? 'bill'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: UwitKuDropdownField<String>(
                      key: ValueKey('add_rec_cycle_$_billingCycle'),
                      value: _billingCycle,
                      labelText: 'Siklus',
                      options: const [
                        UwitKuDropdownOption(value: 'monthly', label: 'Bulanan'),
                        UwitKuDropdownOption(value: 'yearly', label: 'Tahunan'),
                      ],
                      onChanged: (v) => setState(() => _billingCycle = v ?? 'monthly'),
                    ),
                  ),
                ],
              ),
              if (_kind == 'installment') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _tenorCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Total Tenor (bulan)'),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saving ? null : _submitInline,
                icon: const Icon(Icons.add, size: 18),
                label: Text(_saving ? 'Menyimpan...' : 'Simpan'),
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
              Row(
                children: [
                  Icon(Icons.calendar_month_outlined, size: 18, color: t.accentPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Kalender Rutin Bulanan',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 31,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (_, idx) {
                  final day = idx + 1;
                  final dayItems = byDay[day] ?? const [];
                  return Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: dayItems.isNotEmpty ? t.expenseSoft : t.bgCanvas,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$day',
                          style: tabularStyle(TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: t.textPrimary)),
                        ),
                        for (final it in dayItems.take(2))
                          Flexible(
                            child: Text(
                              it.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 8.5, color: t.textPrimary),
                            ),
                          ),
                        if (dayItems.length > 2)
                          Text('+${dayItems.length - 2}', style: TextStyle(fontSize: 8.5, color: t.textSecondary)),
                      ],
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
              Text('Daftar Transaksi Rutin', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 10),
              SegmentedPillBar<String>(
                selectedValue: _kindFilter,
                options: const [
                  SegmentedPillOption(value: 'all', label: 'Semua'),
                  SegmentedPillOption(value: 'bill', label: 'Rutin'),
                  SegmentedPillOption(value: 'subscription', label: 'Langganan'),
                  SegmentedPillOption(value: 'installment', label: 'Cicilan'),
                ],
                onChanged: (v) => setState(() => _kindFilter = v),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      Icon(Icons.event_repeat_outlined, size: 36, color: t.textSecondary),
                      const SizedBox(height: 8),
                      Text('Belum ada jadwal transaksi berulang pada kategori ini.', textAlign: TextAlign.center, style: TextStyle(color: t.textSecondary)),
                    ],
                  ),
                )
              else
                for (final r in filtered) ...[
                  Builder(
                    builder: (context) {
                      final status = _dueStatus(r, t);
                      final isInst = r.kind == 'installment' && r.totalInstallments > 0;
                      return Opacity(
                        opacity: r.isActive ? 1.0 : 0.65,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: t.bgCanvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: t.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis),
                                        Text(
                                          '${r.categoryName} · ${_kindLabel(r.kind)} (${r.billingCycle == 'yearly' ? 'Tahunan' : 'Bulanan'})',
                                          style: TextStyle(color: t.textSecondary, fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${r.type == 'income' ? '+' : '−'}${formatCurrency(r.amount, cur, hidden: hide)}',
                                    style: tabularStyle(
                                      TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        color: r.type == 'income' ? t.incomeText : t.expenseText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: status.bg, borderRadius: BorderRadius.circular(999)),
                                    child: Text(status.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: status.fg)),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: t.bgElevated,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: t.borderSubtle),
                                    ),
                                    child: Text('Tgl ${r.dayOfMonth}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: t.textPrimary)),
                                  ),
                                ],
                              ),
                              Divider(height: 16, color: t.borderSubtle),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 40,
                                        height: 26,
                                        child: FittedBox(
                                          fit: BoxFit.contain,
                                          alignment: Alignment.centerLeft,
                                          child: Switch.adaptive(
                                            value: r.isActive,
                                            onChanged: (val) => c.toggleRecurring(r.id, val),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        r.isActive ? 'Aktif' : 'Nonaktif',
                                        style: TextStyle(fontSize: 11.5, color: t.textSecondary, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: (!r.isActive || _recordingId == r.id)
                                            ? null
                                            : () async {
                                                setState(() => _recordingId = r.id);
                                                try {
                                                  await c.recordRecurringNow(r);
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text('${r.name} dicatat ke transaksi hari ini.')),
                                                    );
                                                  }
                                                } finally {
                                                  if (mounted) setState(() => _recordingId = null);
                                                }
                                              },
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 32),
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 10),
                                        ),
                                        icon: const Icon(Icons.play_arrow, size: 14),
                                        label: Text(_recordingId == r.id ? 'Mencatat...' : 'Catat', style: const TextStyle(fontSize: 11.5)),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: 'Edit',
                                        icon: Icon(Icons.edit_outlined, size: 16, color: t.textSecondary),
                                        visualDensity: VisualDensity.compact,
                                        style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _openEditDialog(context, r),
                                      ),
                                      IconButton(
                                        tooltip: 'Riwayat',
                                        icon: Icon(Icons.history, size: 16, color: t.textSecondary),
                                        visualDensity: VisualDensity.compact,
                                        style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _openPaymentsDialog(context, r),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus',
                                        icon: Icon(Icons.delete_outline, size: 16, color: t.expenseText),
                                        visualDensity: VisualDensity.compact,
                                        style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => c.deleteRecurring(r.id),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (isInst) ...[
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: (r.paidInstallments / r.totalInstallments).clamp(0.0, 1.0),
                                    minHeight: 6,
                                    backgroundColor: t.progressTrack,
                                    color: t.accentPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Cicilan ${r.paidInstallments}/${r.totalInstallments} bulan · Sisa kewajiban ${formatCurrency(r.amount * (r.totalInstallments - r.paidInstallments).clamp(0, r.totalInstallments), cur, hidden: hide)}',
                                  style: tabularStyle(TextStyle(fontSize: 11, color: t.textSecondary)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}
