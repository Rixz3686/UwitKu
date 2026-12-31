import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';
import '../widgets/grouped_transactions.dart';
import '../widgets/quick_add_bar.dart';
import '../widgets/wagara_widgets.dart';

class OverviewScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback onAddTransaction;
  final void Function(TransactionModel tx) onEditTransaction;
  final VoidCallback onViewTransactions;

  const OverviewScreen({
    super.key,
    required this.controller,
    required this.onAddTransaction,
    required this.onEditTransaction,
    required this.onViewTransactions,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final s = controller.summary;
    final cur = controller.currency;
    final hide = controller.hideAmounts;
    final daysLeft = controller.daysLeft;
    final safeDaily = daysLeft > 0 ? (s.balance > 0 ? s.balance / daysLeft : 0.0) : 0.0;
    final expensePct = s.totalIncome > 0 ? ((s.totalExpense / s.totalIncome) * 100).toStringAsFixed(1) : '0';
    final incomeCatsCount = s.incomeByCategory.where((c) => c.total > 0).length;
    final budgeted = s.expenseByCategory.where((c) => c.monthlyBudget > 0).take(4).toList();
    final recentTx = controller.transactions.take(10).toList();
    final topGoal = controller.goals.firstOrNull;
    final topGoalPct = (topGoal != null && topGoal.targetAmount > 0)
        ? (topGoal.currentAmount / topGoal.targetAmount).clamp(0.0, 1.0)
        : 0.0;
    final topExpenses = s.expenseByCategory.where((c) => c.total > 0).take(4).toList();

    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          SummaryCardWidget(
            featured: true,
            highlight: true,
            tone: SummaryCardTone.sakura,
            title: 'Saldo Aktif',
            badge: s.balance >= 0 ? 'Saldo Utama' : 'Defisit',
            amount: s.balance,
            currency: cur,
            hidden: hide,
            icon: Icons.account_balance_wallet_outlined,
            headerAction: InkWell(
              onTap: controller.toggleHideAmounts,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: t.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: t.borderSubtle),
                ),
                child: Icon(
                  hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 16,
                  color: hide ? t.expenseText : t.textSecondary,
                ),
              ),
            ),
            hint: controller.carryOver
                ? 'Saldo awal ${formatCurrency(s.openingBalance, cur, hidden: hide)} · Sisa $daysLeft hari'
                : 'Sisa dana periode ini · $daysLeft hari',
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = [
                SummaryCardWidget(
                  tone: SummaryCardTone.cream,
                  title: 'Aman Dibelanjakan Hari Ini',
                  amount: safeDaily,
                  currency: cur,
                  hidden: hide,
                  suffix: '/hari',
                  icon: Icons.speed_outlined,
                  hint: daysLeft > 0 ? 'Sisa saldo / $daysLeft hari periode ini' : 'Periode ini telah berakhir',
                ),
                SummaryCardWidget(
                  tone: SummaryCardTone.income,
                  title: 'Pemasukan Periode',
                  amount: s.totalIncome,
                  currency: cur,
                  hidden: hide,
                  icon: Icons.south_west,
                  hint: '$incomeCatsCount kategori masuk',
                ),
                SummaryCardWidget(
                  tone: SummaryCardTone.expense,
                  title: 'Pengeluaran Periode',
                  amount: s.totalExpense,
                  currency: cur,
                  hidden: hide,
                  icon: Icons.north_east,
                  hint: '$expensePct% dari pemasukan',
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
          QuickAddBar(
            categories: controller.categories,
            currency: cur,
            onSubmit: controller.addTransaction,
          ),
          const SizedBox(height: 16),
          _PeriodControlCard(controller: controller),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final leftCard = SeigaihaCard(
                pinkMotif: true,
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
                              Icon(Icons.calendar_today_outlined, size: 16, color: t.accentPrimary),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Transaksi Terbaru',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: onViewTransactions,
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Semua (${controller.transactions.length})', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward, size: 15),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (recentTx.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.inbox_outlined, size: 36, color: t.textSecondary),
                              const SizedBox(height: 8),
                              Text('Belum ada transaksi di periode ini.', textAlign: TextAlign.center, style: TextStyle(color: t.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                      )
                    else
                      GroupedTransactions(
                        transactions: recentTx,
                        currency: cur,
                        hideAmounts: hide,
                        onEdit: onEditTransaction,
                        onDelete: controller.deleteTransaction,
                      ),
                  ],
                ),
              );

              final budgetCard = SeigaihaCard(
                pinkMotif: true,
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
                              Icon(Icons.pie_chart_outline, size: 18, color: t.accentPrimary),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Budget Kategori',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => controller.setActiveTab(2),
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Atur', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (budgeted.isEmpty)
                      Text(
                        'Belum ada limit anggaran. Klik Atur untuk menetapkan budget per kategori.',
                        style: TextStyle(color: t.textSecondary, fontSize: 13),
                      )
                    else
                      for (final b in budgeted) ...[
                        _BudgetMiniRow(item: b, currency: cur, hideAmounts: hide),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              );

              final goalCard = SeigaihaCard(
                pinkMotif: false,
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
                              Icon(Icons.emoji_events_outlined, size: 18, color: t.income),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Wishlist & Tabungan',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (topGoal != null)
                          Text(
                            '${(topGoalPct * 100).round()}%',
                            style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.incomeText)),
                          )
                        else
                          TextButton(
                            onPressed: () => controller.setActiveTab(3),
                            style: TextButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Buat', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (topGoal == null)
                      Text('Belum ada tujuan tabungan aktif.', style: TextStyle(color: t.textSecondary, fontSize: 13))
                    else ...[
                      Text(topGoal.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      const SizedBox(height: 2),
                      Text(
                        '${formatCurrency(topGoal.currentAmount, cur, hidden: hide)} / ${formatCurrency(topGoal.targetAmount, cur, hidden: hide)}',
                        style: tabularStyle(TextStyle(fontSize: 12, color: t.textSecondary)),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: topGoalPct,
                          minHeight: 8,
                          backgroundColor: t.progressTrack,
                          color: t.income,
                        ),
                      ),
                    ],
                  ],
                ),
              );

              if (constraints.maxWidth >= 900) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 7, child: leftCard),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: budgetCard),
                            const SizedBox(height: 14),
                            Expanded(child: goalCard),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              if (constraints.maxWidth >= 640) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    leftCard,
                    const SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: budgetCard),
                          const SizedBox(width: 14),
                          Expanded(child: goalCard),
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  leftCard,
                  const SizedBox(height: 14),
                  budgetCard,
                  const SizedBox(height: 14),
                  goalCard,
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          SeigaihaCard(
            showMotif: false,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.insights_outlined, size: 18, color: t.accentPrimary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Insight & Prediksi Keuangan',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (controller.insights.anomalies.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final a in controller.insights.anomalies.take(3))
                        Chip(
                          avatar: Icon(Icons.warning_amber_rounded, size: 16, color: t.expenseText),
                          label: Text(
                            'Anomali ${a.name}: +${a.deltaPercent}% vs 3 bln',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: t.expenseText),
                          ),
                          backgroundColor: t.expenseSoft,
                          side: BorderSide.none,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final ins = controller.insights;
                    final tiles = [
                      _InsightTile(
                        label: 'Prediksi Saldo Akhir Periode',
                        value: formatCurrency(ins.predictedEndBalance, cur, hidden: hide),
                        valueColor: ins.predictedEndBalance >= 0 ? t.incomeText : t.expenseText,
                        sub: 'Rata-rata ${formatCurrency(ins.avgDailyExpense, cur, hidden: hide)}/hari · Sisa $daysLeft hari',
                      ),
                      _InsightTile(
                        label: 'Vs Periode Sebelumnya (Net Cash Flow)',
                        value: '${ins.prevNetDelta >= 0 ? '+' : ''}${formatCurrency(ins.prevNetDelta, cur, hidden: hide)}',
                        valueColor: ins.prevNetDelta >= 0 ? t.incomeText : t.expenseText,
                        sub: 'Pengeluaran ${ins.prevExpenseDelta >= 0 ? '+' : ''}${formatCurrency(ins.prevExpenseDelta, cur, hidden: hide)}',
                      ),
                      _InsightTile(
                        label: 'Proyeksi Pengeluaran & Pemasukan Rutin',
                        value: '+${formatCurrency(ins.upcomingRecurringIncome, cur, hidden: hide)} / -${formatCurrency(ins.upcomingRecurringExpense, cur, hidden: hide)}',
                        valueColor: t.textPrimary,
                        sub: 'Jadwal aktif tersisa bulan ini',
                      ),
                    ];
                    if (constraints.maxWidth >= 640) {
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
                if (controller.insights.recommendations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final rec in controller.insights.recommendations)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: rec.severity == 'critical'
                            ? t.expenseSoft
                            : rec.severity == 'warning'
                                ? t.warningSoft
                                : t.incomeSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rec.title,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: rec.severity == 'critical'
                                  ? t.expenseText
                                  : rec.severity == 'warning'
                                      ? t.warning
                                      : t.incomeText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(rec.detail, style: TextStyle(fontSize: 11.5, color: t.textPrimary)),
                        ],
                      ),
                    ),
                ],
                if (topExpenses.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: t.bgCanvas,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kategori Pengeluaran Terbesar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.textPrimary)),
                        const SizedBox(height: 8),
                        for (final tc in topExpenses)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${tc.name} (${s.totalExpense > 0 ? (tc.total / s.totalExpense * 100).round() : 0}%)',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: t.textSecondary),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  formatCurrency(tc.total, cur, hidden: hide),
                                  style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.textPrimary)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodControlCard extends StatelessWidget {
  final AppController controller;
  const _PeriodControlCard({required this.controller});

  Future<void> _pickDate(BuildContext context, bool isStart) async {
    final current = isStart ? controller.customStart : controller.customEnd;
    final initial = DateTime.tryParse(current) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2018),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final iso = toIsoDate(picked);
    if (isStart) {
      await controller.setCustomRange(iso, iso.compareTo(controller.customEnd) > 0 ? iso : controller.customEnd);
    } else {
      await controller.setCustomRange(iso.compareTo(controller.customStart) < 0 ? iso : controller.customStart, iso);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final anchorLabel = formatMonthShort(
      '${controller.anchorDate.year.toString().padLeft(4, '0')}-${controller.anchorDate.month.toString().padLeft(2, '0')}',
    );

    final modeDropdown = UwitKuDropdownField<String>(
      key: ValueKey('mode_${controller.periodMode}'),
      value: controller.periodMode,
      labelText: 'Mode',
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      options: const [
        UwitKuDropdownOption(value: 'salary', label: 'Siklus gajian'),
        UwitKuDropdownOption(value: 'custom', label: 'Rentang kustom'),
      ],
      onChanged: (v) {
        if (v != null) controller.setPeriodMode(v);
      },
    );

    final salaryDayDropdown = UwitKuDropdownField<int>(
      key: ValueKey('sday_${controller.salaryDay}'),
      value: controller.salaryDay,
      labelText: 'Tgl gajian',
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      options: List.generate(
        31,
        (i) => UwitKuDropdownOption(value: i + 1, label: 'Tgl ${i + 1}'),
      ),
      onChanged: (v) {
        if (v != null) controller.setSalaryDay(v);
      },
    );

    final startPicker = InkWell(
      onTap: () => _pickDate(context, true),
      borderRadius: BorderRadius.circular(9),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Mulai',
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Text(formatShortDate(controller.customStart), style: const TextStyle(fontSize: 12.5), overflow: TextOverflow.ellipsis),
      ),
    );

    final endPicker = InkWell(
      onTap: () => _pickDate(context, false),
      borderRadius: BorderRadius.circular(9),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Akhir',
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Text(formatShortDate(controller.customEnd), style: const TextStyle(fontSize: 12.5), overflow: TextOverflow.ellipsis),
      ),
    );

    final carryOverBox = Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: t.bgInput,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Bawa sisa saldo',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textSecondary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Transform.scale(
            scale: 0.82,
            alignment: Alignment.centerRight,
            child: Switch.adaptive(
              value: controller.carryOver,
              onChanged: controller.setCarryOver,
            ),
          ),
        ],
      ),
    );

    Widget navBtn(IconData icon, String tooltip, VoidCallback? onTap) {
      return Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.bgInput,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: t.borderSubtle),
            ),
            child: Icon(icon, size: 18, color: onTap == null ? t.textSecondary.withValues(alpha: 0.4) : t.textPrimary),
          ),
        ),
      );
    }

    final navBar = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        navBtn(Icons.chevron_left, 'Periode sebelumnya', controller.periodMode == 'custom' ? null : controller.prevPeriod),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              controller.periodMode == 'custom' ? 'Kustom' : anchorLabel,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.textPrimary),
            ),
          ),
        ),
        navBtn(Icons.chevron_right, 'Periode berikutnya', controller.periodMode == 'custom' ? null : controller.nextPeriod),
      ],
    );

    return SeigaihaCard(
      showMotif: false,
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final resetBtn = OutlinedButton.icon(
            onPressed: () => _openResetCycleDialog(context),
            icon: const Icon(Icons.restart_alt, size: 17),
            label: const Text('Reset Siklus'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          );

          final overrideBanner = (controller.periodMode == 'salary' && controller.cycleOverride != null)
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: t.borderSubtle)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Siklus aktif direset: ${formatShortDate(controller.cycleOverride!.start)} - ${formatShortDate(controller.cycleOverride!.end)}',
                            style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                          ),
                        ),
                        TextButton(
                          onPressed: controller.clearSalaryCycleOverride,
                          child: const Text('Kembalikan Normal', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink();

          if (constraints.maxWidth >= 880) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(width: 155, child: modeDropdown),
                    const SizedBox(width: 10),
                    if (controller.periodMode == 'salary') ...[
                      SizedBox(width: 116, child: salaryDayDropdown),
                      const SizedBox(width: 10),
                      resetBtn,
                    ] else ...[
                      SizedBox(width: 135, child: startPicker),
                      const SizedBox(width: 10),
                      SizedBox(width: 135, child: endPicker),
                    ],
                    const SizedBox(width: 10),
                    SizedBox(width: 170, child: carryOverBox),
                    const Spacer(),
                    Container(width: 1, height: 28, color: t.borderSubtle, margin: const EdgeInsets.symmetric(horizontal: 12)),
                    SizedBox(width: 180, child: navBar),
                  ],
                ),
                overrideBanner,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (controller.periodMode == 'salary') ...[
                Row(
                  children: [
                    Expanded(child: modeDropdown),
                    const SizedBox(width: 10),
                    Expanded(child: salaryDayDropdown),
                  ],
                ),
                const SizedBox(height: 10),
                resetBtn,
              ] else ...[
                modeDropdown,
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: startPicker),
                    const SizedBox(width: 10),
                    Expanded(child: endPicker),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              carryOverBox,
              const SizedBox(height: 10),
              navBar,
              overrideBanner,
            ],
          );
        },
      ),
    );
  }

  void _openResetCycleDialog(BuildContext context) {
    final t = context.uwit;
    final (curStart, curEnd) = controller.currentPeriodRange;
    final initial = computeNextSalaryCycle(controller.salaryDay, todayIso());
    var draftStart = initial.$1;
    var draftEnd = initial.$2;
    String? err;

    showDialog<void>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (dlgCtx, setDlgState) => AlertDialog(
          backgroundColor: t.bgSurface,
          title: const Text('Reset Siklus Gaji', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mulai siklus baru lebih cepat atau lebih lambat sesuai tanggal gajian aktual.',
                style: TextStyle(fontSize: 12, color: t.textSecondary),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.bgCanvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: t.borderSubtle),
                ),
                child: Text(
                  'Siklus saat ini: ${formatShortDate(curStart)} - ${formatShortDate(curEnd)}',
                  style: TextStyle(fontSize: 12, color: t.textSecondary),
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: TextStyle(fontSize: 12, color: t.expenseText)),
              ],
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: dlgCtx,
                    initialDate: DateTime.tryParse(draftStart) ?? DateTime.now(),
                    firstDate: DateTime(2018),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    final next = computeNextSalaryCycle(controller.salaryDay, toIsoDate(picked));
                    setDlgState(() {
                      draftStart = next.$1;
                      draftEnd = next.$2;
                      err = null;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Mulai Siklus Baru'),
                  child: Text(formatShortDate(draftStart)),
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: dlgCtx,
                    initialDate: DateTime.tryParse(draftEnd) ?? DateTime.now(),
                    firstDate: DateTime(2018),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setDlgState(() {
                      draftEnd = toIsoDate(picked);
                      err = null;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Sampai Tanggal'),
                  child: Text(formatShortDate(draftEnd)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dlgCtx).pop(), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (draftStart.compareTo(draftEnd) > 0) {
                  setDlgState(() => err = 'Tanggal mulai tidak boleh melebihi tanggal akhir siklus.');
                  return;
                }
                await controller.resetSalaryCycle(SalaryCycleOverride(start: draftStart, end: draftEnd));
                if (dlgCtx.mounted) Navigator.of(dlgCtx).pop();
              },
              child: const Text('Mulai Siklus Baru'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetMiniRow extends StatelessWidget {
  final CategorySummaryModel item;
  final String currency;
  final bool hideAmounts;

  const _BudgetMiniRow({
    required this.item,
    required this.currency,
    required this.hideAmounts,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final pct = item.monthlyBudget > 0 ? (item.total / item.monthlyBudget * 100).round() : 0;
    final barColor = pct >= 100 ? t.expense : (pct >= 80 ? t.warning : t.income);
    final textColor = pct >= 100 ? t.expenseText : (pct >= 80 ? t.warning : t.incomeText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(item.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textPrimary)),
            Text(
              pct >= 100 ? '$pct% Melebihi' : '$pct%',
              style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textColor)),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (pct / 100).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: t.progressTrack,
            color: barColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${formatCurrency(item.total, currency, hidden: hideAmounts)} / ${formatCurrency(item.monthlyBudget, currency, hidden: hideAmounts)}',
          style: tabularStyle(TextStyle(fontSize: 11.5, color: t.textSecondary)),
        ),
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final String sub;

  const _InsightTile({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.bgCanvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
          const SizedBox(height: 6),
          Text(
            value,
            style: tabularStyle(TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: valueColor)),
          ),
          const SizedBox(height: 4),
          Text(sub, style: tabularStyle(TextStyle(fontSize: 11.5, color: t.textSecondary))),
        ],
      ),
    );
  }
}
