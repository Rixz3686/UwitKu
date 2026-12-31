import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';
import '../widgets/wagara_widgets.dart';

class BudgetsScreen extends StatelessWidget {
  final AppController controller;
  const BudgetsScreen({super.key, required this.controller});

  static const _colorPresets = [
    '#F4A6B8',
    '#78A890',
    '#B8D2C1',
    '#E07A93',
    '#C98A4B',
    '#8FA8B8',
  ];

  void _openAuditDialog(BuildContext context) {
    final t = context.uwit;
    final cur = controller.currency;
    final hide = controller.hideAmounts;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('Riwayat Perubahan Anggaran', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: SizedBox(
          width: 420,
          height: 280,
          child: FutureBuilder<List<BudgetAuditLogModel>>(
            future: controller.getBudgetAuditLogs(),
            builder: (_, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final logs = snap.data!;
              if (logs.isEmpty) {
                return Center(child: Text('Belum ada perubahan nominal anggaran.', style: TextStyle(color: t.textSecondary)));
              }
              return ListView.separated(
                itemCount: logs.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: t.borderSubtle),
                itemBuilder: (_, i) {
                  final l = logs[i];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.categoryName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    subtitle: Text(
                      '${formatCurrency(l.oldBudget, cur, hidden: hide)} -> ${formatCurrency(l.newBudget, cur, hidden: hide)}',
                      style: tabularStyle(TextStyle(fontSize: 11.5, color: t.textSecondary)),
                    ),
                    trailing: Text(
                      l.changedAt.length >= 10 ? formatShortDate(l.changedAt.substring(0, 10)) : l.changedAt,
                      style: TextStyle(fontSize: 11, color: t.textSecondary),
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

  void _openCategoryDialog(BuildContext context, {CategoryModel? editing}) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final budgetCtrl = TextEditingController(
      text: editing != null && editing.monthlyBudget > 0 ? formatAmountInput(editing.monthlyBudget, controller.currency) : '',
    );
    var type = editing?.type ?? 'expense';
    var color = editing?.color ?? _colorPresets.first;
    var parentId = editing?.parentId ?? '';
    var period = editing?.budgetPeriod ?? 'monthly';
    var start = editing?.budgetStart ?? controller.currentPeriodRange.$1;
    var end = editing?.budgetEnd ?? controller.currentPeriodRange.$2;
    var rollover = editing?.rolloverEnabled ?? false;

    final parentCandidates = controller.categories
        .where((c) => c.type == 'expense' && (c.parentId == null || c.parentId!.isEmpty) && c.id != editing?.id)
        .toList();
    if (parentId.isNotEmpty && !parentCandidates.any((p) => p.id == parentId)) {
      parentId = '';
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final t = ctx.uwit;
          return AlertDialog(
            backgroundColor: t.bgSurface,
            title: Text(editing == null ? 'Tambah Kategori' : 'Edit Kategori', style: const TextStyle(fontWeight: FontWeight.w800)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Kategori'),
                  ),
                  const SizedBox(height: 12),
                  SegmentedPillBar<String>(
                    selectedValue: type,
                    enabled: editing == null,
                    options: [
                      SegmentedPillOption(value: 'expense', label: 'Pengeluaran', activeColor: t.expenseSoft, activeTextColor: t.expenseText),
                      SegmentedPillOption(value: 'income', label: 'Pemasukan', activeColor: t.incomeSoft, activeTextColor: t.incomeText),
                    ],
                    onChanged: (v) => setLocal(() => type = v),
                  ),
                  if (type == 'expense') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: budgetCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter(controller.currency)],
                      decoration: InputDecoration(
                        labelText: 'Limit (${controller.currency})',
                        hintText: '0 (tanpa batas)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    UwitKuDropdownField<String>(
                      key: ValueKey('cat_parent_$parentId'),
                      value: parentId,
                      labelText: 'Induk (Subkategori)',
                      options: [
                        const UwitKuDropdownOption(value: '', label: 'Kategori Utama'),
                        ...parentCandidates.map(
                          (p) => UwitKuDropdownOption(
                            value: p.id,
                            label: p.name,
                            dotColor: parseHexColor(p.color),
                          ),
                        ),
                      ],
                      onChanged: (v) => setLocal(() => parentId = v ?? ''),
                    ),
                    const SizedBox(height: 10),
                    UwitKuDropdownField<String>(
                      key: ValueKey('cat_period_$period'),
                      value: period,
                      labelText: 'Periode Anggaran',
                      options: const [
                        UwitKuDropdownOption(value: 'monthly', label: 'Bulanan'),
                        UwitKuDropdownOption(value: 'weekly', label: 'Mingguan'),
                        UwitKuDropdownOption(value: 'yearly', label: 'Tahunan'),
                        UwitKuDropdownOption(value: 'custom', label: 'Kustom'),
                      ],
                      onChanged: (v) => setLocal(() => period = v ?? 'monthly'),
                    ),
                    if (period == 'custom') ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final d = await showDatePicker(
                                  context: ctx,
                                  initialDate: DateTime.tryParse(start) ?? DateTime.now(),
                                  firstDate: DateTime(2018),
                                  lastDate: DateTime(2100),
                                );
                                if (d != null) setLocal(() => start = toIsoDate(d));
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Mulai'),
                                child: Text(formatShortDate(start), style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final d = await showDatePicker(
                                  context: ctx,
                                  initialDate: DateTime.tryParse(end) ?? DateTime.now(),
                                  firstDate: DateTime(2018),
                                  lastDate: DateTime(2100),
                                );
                                if (d != null) setLocal(() => end = toIsoDate(d));
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Akhir'),
                                child: Text(formatShortDate(end), style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Rollover Sisa Anggaran', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: t.textSecondary)),
                        Switch.adaptive(value: rollover, onChanged: (v) => setLocal(() => rollover = v)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text('Warna', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final hex in _colorPresets)
                        InkWell(
                          onTap: () => setLocal(() => color = hex),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: parseHexColor(hex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color == hex ? t.textPrimary : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final budget = type == 'expense'
                      ? parseAmountInput(budgetCtrl.text)
                      : 0.0;
                  try {
                    if (editing == null) {
                      await controller.createCategory(
                        name: name,
                        type: type,
                        color: color,
                        monthlyBudget: budget,
                        parentId: type == 'expense' && parentId.isNotEmpty ? parentId : null,
                        budgetPeriod: type == 'expense' ? period : 'monthly',
                        budgetStart: type == 'expense' && period == 'custom' ? start : null,
                        budgetEnd: type == 'expense' && period == 'custom' ? end : null,
                        rolloverEnabled: type == 'expense' ? rollover : false,
                      );
                    } else {
                      await controller.updateCategory(
                        id: editing.id,
                        name: name,
                        type: type,
                        color: color,
                        monthlyBudget: budget,
                        parentId: type == 'expense' && parentId.isNotEmpty ? parentId : null,
                        budgetPeriod: type == 'expense' ? period : 'monthly',
                        budgetStart: type == 'expense' && period == 'custom' ? start : null,
                        budgetEnd: type == 'expense' && period == 'custom' ? end : null,
                        rolloverEnabled: type == 'expense' ? rollover : false,
                      );
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final cur = controller.currency;
    final hide = controller.hideAmounts;
    final expenses = controller.summary.expenseByCategory;
    final incomes = controller.summary.incomeByCategory;
    final catMap = {for (final c in controller.categories) c.id: c};

    final totalBudget = expenses.fold<double>(0, (s, e) => s + e.monthlyBudget);
    final totalBudgetedSpent = expenses.where((e) => e.monthlyBudget > 0).fold<double>(0, (s, e) => s + e.total);
    final remaining = totalBudget - totalBudgetedSpent;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              SummaryCardWidget(
                tone: SummaryCardTone.cream,
                title: 'Total Anggaran',
                amount: totalBudget,
                currency: cur,
                hidden: hide,
                icon: Icons.pie_chart_outline,
                hint: '${expenses.where((e) => e.monthlyBudget > 0).length} kategori dibatasi',
              ),
              SummaryCardWidget(
                tone: SummaryCardTone.expense,
                title: 'Terpakai (Berbatas)',
                amount: totalBudgetedSpent,
                currency: cur,
                hidden: hide,
                icon: Icons.shopping_bag_outlined,
                hint: totalBudget > 0 ? '${(totalBudgetedSpent / totalBudget * 100).round()}% terpakai' : 'Belum ada batas',
              ),
              SummaryCardWidget(
                tone: remaining >= 0 ? SummaryCardTone.income : SummaryCardTone.sakura,
                title: 'Sisa Anggaran',
                amount: remaining,
                currency: cur,
                hidden: hide,
                icon: Icons.savings_outlined,
                hint: remaining >= 0 ? 'Masih aman' : 'Melebihi anggaran',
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
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Anggaran Pengeluaran',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            OutlinedButton.icon(
              onPressed: () => _openAuditDialog(context),
              icon: const Icon(Icons.history, size: 16),
              label: const Text('Riwayat', style: TextStyle(fontSize: 12)),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 10)),
            ),
            const SizedBox(width: 6),
            FilledButton.icon(
              onPressed: () => _openCategoryDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Kategori'),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 10)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final item in expenses) ...[
          Builder(
            builder: (context) {
              final hasBudget = item.monthlyBudget > 0;
              final pct = hasBudget ? (item.total / item.monthlyBudget * 100).round() : 0;
              final barColor = !hasBudget
                  ? parseHexColor(item.color)
                  : (pct >= 100 ? t.expense : (pct >= 80 ? t.warning : t.income));
              final catModel = catMap[item.id];
              final isSub = catModel?.parentId != null && catModel!.parentId!.isNotEmpty;
              final periodLabel = switch (catModel?.budgetPeriod ?? 'monthly') {
                'weekly' => 'Mingguan',
                'yearly' => 'Tahunan',
                'custom' => 'Kustom',
                _ => 'Bulanan',
              };
              return Padding(
                padding: EdgeInsets.only(bottom: 10, left: isSub ? 16 : 0),
                child: SeigaihaCard(
                  pinkMotif: pct >= 100,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: parseHexColor(item.color), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  isSub ? '↳ ${item.name}' : item.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: t.bgElevated,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: t.borderSubtle),
                                  ),
                                  child: Text(periodLabel, style: TextStyle(fontSize: 10, color: t.textSecondary, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (catModel != null) ...[
                            IconButton(
                              icon: Icon(Icons.edit_outlined, size: 17, color: t.textSecondary),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _openCategoryDialog(context, editing: catModel),
                            ),
                            if (controller.categories.length > 2)
                              IconButton(
                                icon: Icon(Icons.delete_outline, size: 17, color: t.textSecondary),
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  try {
                                    await controller.deleteCategory(catModel.id);
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                    }
                                  }
                                },
                              ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              hasBudget
                                  ? '${formatCurrency(item.total, cur, hidden: hide)} / ${formatCurrency(item.monthlyBudget, cur, hidden: hide)}'
                                  : formatCurrency(item.total, cur, hidden: hide),
                              style: tabularStyle(
                                TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: (hasBudget && pct >= 100) ? t.expenseText : t.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          if (catModel != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Rollover', style: TextStyle(fontSize: 11, color: t.textSecondary)),
                                const SizedBox(width: 4),
                                Transform.scale(
                                  scale: 0.78,
                                  child: Switch.adaptive(
                                    value: catModel.rolloverEnabled,
                                    onChanged: (v) => controller.updateCategory(
                                      id: catModel.id,
                                      name: catModel.name,
                                      type: catModel.type,
                                      color: catModel.color,
                                      monthlyBudget: catModel.monthlyBudget,
                                      parentId: catModel.parentId,
                                      budgetPeriod: catModel.budgetPeriod,
                                      budgetStart: catModel.budgetStart,
                                      budgetEnd: catModel.budgetEnd,
                                      rolloverEnabled: v,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: hasBudget ? (item.total / item.monthlyBudget).clamp(0.0, 1.0) : (item.total > 0 ? 1.0 : 0.0),
                          minHeight: 8,
                          backgroundColor: t.progressTrack,
                          color: barColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasBudget
                            ? (pct >= 100 ? '$pct% Melebihi batas ($periodLabel)' : '$pct% dari batas ($periodLabel)')
                            : 'Belum ada batas budget',
                        style: TextStyle(
                          color: (hasBudget && pct >= 100) ? t.expenseText : t.textSecondary,
                          fontSize: 11.5,
                          fontWeight: (hasBudget && pct >= 100) ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
        if (incomes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Kategori Pemasukan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary)),
          const SizedBox(height: 8),
          SeigaihaCard(
            showMotif: false,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                for (final inc in incomes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: parseHexColor(inc.color), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(inc.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                        Text(
                          formatCurrency(inc.total, cur, hidden: hide),
                          style: tabularStyle(TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: t.incomeText)),
                        ),
                        if (catMap[inc.id] != null)
                          IconButton(
                            icon: Icon(Icons.edit_outlined, size: 17, color: t.textSecondary),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _openCategoryDialog(context, editing: catMap[inc.id]),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
