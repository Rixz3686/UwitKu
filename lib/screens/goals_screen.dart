import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';
import '../widgets/wagara_widgets.dart';

class GoalsScreen extends StatefulWidget {
  final AppController controller;
  const GoalsScreen({super.key, required this.controller});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final TextEditingController _simTargetCtrl = TextEditingController(text: '10.000.000');
  final TextEditingController _simCurrentCtrl = TextEditingController(text: '0');
  final TextEditingController _simMonthlyCtrl = TextEditingController(text: '500.000');
  String _simFreq = 'monthly';

  @override
  void dispose() {
    _simTargetCtrl.dispose();
    _simCurrentCtrl.dispose();
    _simMonthlyCtrl.dispose();
    super.dispose();
  }

  void _openSavingsDialog(BuildContext context, String type) {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var date = todayIso();
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.uwit.bgSurface,
          title: Text(type == 'withdrawal' ? 'Tarik Saldo Tabungan' : 'Setor ke Tabungan', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter(widget.controller.currency)],
                autofocus: true,
                decoration: InputDecoration(labelText: 'Nominal (${widget.controller.currency})'),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.tryParse(date) ?? DateTime.now(),
                    firstDate: DateTime(2018),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setLocal(() => date = toIsoDate(picked));
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Tanggal'),
                  child: Text(formatShortDate(date)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final amt = parseAmountInput(amtCtrl.text);
                if (amt <= 0) return;
                await widget.controller.addSavingsEntry(
                  type: type,
                  amount: amt,
                  note: noteCtrl.text,
                  date: date,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(type == 'withdrawal' ? 'Tarik Dana' : 'Simpan Setoran'),
            ),
          ],
        ),
      ),
    );
  }

  void _openSavingsHistoryDialog(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;
    final entries = c.savings.entries;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Riwayat Tabungan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: SizedBox(
          width: 420,
          height: 280,
          child: entries.isEmpty
              ? Center(
                  child: Text(
                    'Belum ada mutasi tabungan. Tambah transaksi dengan kategori Tabungan atau setor manual.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.textSecondary, fontSize: 13),
                  ),
                )
              : ListView.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: t.borderSubtle),
                  itemBuilder: (_, i) {
                    final e = entries[i];
                    final isWd = e.entryType == 'withdrawal';
                    final isAuto = e.transactionId != null && e.transactionId!.isNotEmpty;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Row(
                        children: [
                          Text(formatShortDate(e.date), style: TextStyle(fontSize: 12.5, color: t.textSecondary)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(color: t.bgElevated, borderRadius: BorderRadius.circular(6)),
                            child: Text(isAuto ? 'Otomatis' : 'Manual', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      subtitle: e.note != null ? Text(e.note!, overflow: TextOverflow.ellipsis) : null,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${isWd ? '−' : '+'}${formatCurrency(e.amount, c.currency, hidden: c.hideAmounts)}',
                            style: tabularStyle(TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: isWd ? t.expenseText : t.incomeText)),
                          ),
                          if (!isAuto)
                            IconButton(
                              icon: Icon(Icons.delete_outline, size: 17, color: t.expenseText),
                              onPressed: () async {
                                await c.deleteSavingsEntry(e.id);
                                if (ctx.mounted) Navigator.of(ctx).pop();
                              },
                            ),
                        ],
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

  void _openGoalDialog(BuildContext context, {GoalModel? editing}) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final targetCtrl = TextEditingController(text: editing != null ? formatAmountInput(editing.targetAmount, widget.controller.currency) : '');
    final currentCtrl = TextEditingController(text: editing != null ? formatAmountInput(editing.currentAmount, widget.controller.currency) : '0');
    final deadlineCtrl = TextEditingController(text: editing?.deadline ?? '');
    final autoAmtCtrl = TextEditingController(text: editing != null && editing.autoAmount > 0 ? formatAmountInput(editing.autoAmount, widget.controller.currency) : '');
    var autoInterval = editing?.autoInterval ?? 'none';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: ctx.uwit.bgSurface,
          title: Text(editing == null ? 'Buat Tujuan' : 'Edit Tujuan', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama tujuan')),
                const SizedBox(height: 10),
                TextField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter(widget.controller.currency)],
                  decoration: InputDecoration(labelText: 'Target dana (${widget.controller.currency})'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: currentCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter(widget.controller.currency)],
                  decoration: InputDecoration(labelText: 'Terkumpul saat ini (${widget.controller.currency})'),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.tryParse(deadlineCtrl.text) ?? DateTime.now(),
                      firstDate: DateTime(2018),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setLocal(() => deadlineCtrl.text = toIsoDate(picked));
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Tenggat waktu (opsional)'),
                    child: Text(deadlineCtrl.text.isEmpty ? 'Pilih tanggal' : formatShortDate(deadlineCtrl.text)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: autoAmtCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsSeparatorInputFormatter(widget.controller.currency)],
                        decoration: InputDecoration(labelText: 'Setoran rutin (${widget.controller.currency})'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: UwitKuDropdownField<String>(
                        key: ValueKey('goal_auto_$autoInterval'),
                        value: autoInterval,
                        labelText: 'Jadwal rutin',
                        options: const [
                          UwitKuDropdownOption(value: 'none', label: 'Tidak ada'),
                          UwitKuDropdownOption(value: 'weekly', label: 'Mingguan'),
                          UwitKuDropdownOption(value: 'monthly', label: 'Bulanan'),
                        ],
                        onChanged: (v) => setLocal(() => autoInterval = v ?? 'none'),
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
                final target = parseAmountInput(targetCtrl.text);
                final cur = parseAmountInput(currentCtrl.text);
                final autoAmt = parseAmountInput(autoAmtCtrl.text);
                if (name.isEmpty || target <= 0) return;
                try {
                  if (editing == null) {
                    await widget.controller.createGoal(
                      name: name,
                      targetAmount: target,
                      currentAmount: cur,
                      deadline: deadlineCtrl.text.trim(),
                      autoAmount: autoAmt,
                      autoInterval: autoInterval,
                    );
                  } else {
                    await widget.controller.updateGoal(
                      id: editing.id,
                      name: name,
                      targetAmount: target,
                      currentAmount: cur,
                      deadline: deadlineCtrl.text.trim(),
                      autoAmount: autoAmt,
                      autoInterval: autoInterval,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: Text(editing == null ? 'Buat' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _openGoalAdjustDialog(BuildContext context, GoalModel goal, bool isDeposit) {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.uwit.bgSurface,
        title: Text('${isDeposit ? 'Tambah Tabungan' : 'Tarik Tabungan'}: ${goal.name}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter(widget.controller.currency)],
              autofocus: true,
              decoration: InputDecoration(labelText: '${isDeposit ? 'Jumlah tabungan' : 'Jumlah penarikan'} (${widget.controller.currency})'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final amt = parseAmountInput(amtCtrl.text);
              if (amt <= 0) return;
              await widget.controller.adjustGoalAmount(
                goal.id,
                isDeposit ? amt : -amt,
                note: noteCtrl.text,
                date: todayIso(),
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(isDeposit ? 'Simpan' : 'Tarik Dana'),
          ),
        ],
      ),
    );
  }

  void _openGoalHistoryDialog(BuildContext context, GoalModel goal) {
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
              child: Text('Riwayat Dana: ${goal.name}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: SizedBox(
          width: 420,
          height: 260,
          child: FutureBuilder<List<GoalSavingModel>>(
            future: c.getGoalSavings(goal.id),
            builder: (_, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final rows = snap.data!;
              if (rows.isEmpty) {
                return Center(child: Text('Belum ada mutasi dana untuk tujuan ini.', style: TextStyle(color: t.textSecondary)));
              }
              return ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: t.borderSubtle),
                itemBuilder: (_, i) {
                  final s = rows[i];
                  final isWd = s.entryType == 'withdrawal';
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatShortDate(s.date), style: TextStyle(fontSize: 12.5, color: t.textSecondary)),
                    subtitle: s.note != null ? Text(s.note!, overflow: TextOverflow.ellipsis) : null,
                    trailing: Text(
                      '${isWd ? '−' : '+'}${formatCurrency(s.amount, c.currency, hidden: c.hideAmounts)}',
                      style: tabularStyle(TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: isWd ? t.expenseText : t.incomeText)),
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
    final sav = c.savings;
    final goals = c.goals;

    final simTarget = parseAmountInput(_simTargetCtrl.text);
    final simCurrent = parseAmountInput(_simCurrentCtrl.text);
    final simContrib = parseAmountInput(_simMonthlyCtrl.text);
    final simRem = (simTarget - simCurrent).clamp(0.0, double.infinity);
    final simSteps = simContrib > 0 ? (simRem / simContrib).ceil() : 0;
    final simMonths = _simFreq == 'weekly' ? (simSteps / 4.33).ceil() : simSteps;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        SummaryCardWidget(
          featured: true,
          highlight: true,
          tone: SummaryCardTone.income,
          title: 'Tabungan',
          badge: 'Auto',
          amount: sav.balance,
          currency: cur,
          hidden: hide,
          icon: Icons.savings_outlined,
          hint: 'Masuk: ${formatCurrency(sav.totalDeposited, cur, hidden: hide)} · Tarik: ${formatCurrency(sav.totalWithdrawn, cur, hidden: hide)} · Mutasi: ${sav.entries.length}',
          headerAction: IconButton(
            onPressed: () => _openSavingsHistoryDialog(context),
            icon: const Icon(Icons.history, size: 18),
            tooltip: 'Riwayat Tabungan',
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => _openSavingsDialog(context, 'deposit'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 6)),
                icon: const Icon(Icons.add, size: 15),
                label: const Text('Setor', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: OutlinedButton(
                onPressed: sav.balance <= 0 ? null : () => _openSavingsDialog(context, 'withdrawal'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 6)),
                child: const Text('Tarik', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openSavingsHistoryDialog(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 6)),
                icon: const Icon(Icons.history, size: 14),
                label: const Text('Riwayat', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Target & Wishlist',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => _openGoalDialog(context),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 10)),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Buat Tujuan Baru', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (goals.isEmpty)
          SeigaihaCard(
            showMotif: false,
            padding: const EdgeInsets.all(24),
            child: Center(child: Text('Belum ada tujuan keuangan.', style: TextStyle(color: t.textSecondary))),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              Widget buildGoalCard(GoalModel g) {
                final pct = g.targetAmount > 0 ? (g.currentAmount / g.targetAmount).clamp(0.0, 1.0) : 0.0;
                final rem = (g.targetAmount - g.currentAmount).clamp(0.0, double.infinity);
                final monthlyRate = g.autoAmount > 0
                    ? (g.autoInterval == 'weekly' ? g.autoAmount * 4.33 : g.autoAmount)
                    : 0.0;
                final estMonths = (monthlyRate > 0 && rem > 0) ? (rem / monthlyRate).ceil() : null;
                return SeigaihaCard(
                  pinkMotif: false,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                    Text(
                                      g.deadline != null && g.deadline!.isNotEmpty
                                          ? 'Tenggat ${formatShortDate(g.deadline!)}'
                                          : 'Target tabungan',
                                      style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${(pct * 100).round()}%',
                                style: tabularStyle(TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: t.incomeText)),
                              ),
                              IconButton(
                                icon: Icon(Icons.edit_outlined, size: 17, color: t.textSecondary),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _openGoalDialog(context, editing: g),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, size: 17, color: t.textSecondary),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => c.deleteGoal(g.id),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 8,
                              backgroundColor: t.progressTrack,
                              color: pct >= 1.0 ? t.income : t.accentPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Terkumpul: ${formatCurrency(g.currentAmount, cur, hidden: hide)}',
                                style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.textSecondary)),
                              ),
                              Text(
                                'Target: ${formatCurrency(g.targetAmount, cur, hidden: hide)}',
                                style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.textPrimary)),
                              ),
                            ],
                          ),
                          if (g.autoAmount > 0) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: t.bgCanvas,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: t.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Rutin: ${formatCurrency(g.autoAmount, cur, hidden: hide)}/${g.autoInterval == 'weekly' ? 'mgg' : 'bln'}${estMonths != null ? ' · Est. $estMonths bln' : ''}',
                                      style: tabularStyle(TextStyle(fontSize: 11.5, color: t.textSecondary)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: rem <= 0 ? null : () => c.runScheduledGoal(g),
                                    icon: const Icon(Icons.play_arrow, size: 15),
                                    label: const Text('Setor', style: TextStyle(fontSize: 11.5)),
                                    style: TextButton.styleFrom(minimumSize: const Size(0, 28), padding: const EdgeInsets.symmetric(horizontal: 8)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: g.currentAmount >= g.targetAmount ? null : () => _openGoalAdjustDialog(context, g, true),
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
                              child: Text(g.currentAmount >= g.targetAmount ? 'Tercapai' : 'Tambah', style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: g.currentAmount <= 0 ? null : () => _openGoalAdjustDialog(context, g, false),
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10)),
                            child: const Text('Tarik', style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            onPressed: () => _openGoalHistoryDialog(context, g),
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 10)),
                            icon: const Icon(Icons.history, size: 14),
                            label: const Text('Riwayat', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              if (constraints.maxWidth >= 680) {
                return Column(
                  children: [
                    for (var i = 0; i < goals.length; i += 2)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: buildGoalCard(goals[i])),
                              const SizedBox(width: 10),
                              Expanded(
                                child: i + 1 < goals.length ? buildGoalCard(goals[i + 1]) : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              }

              return Column(
                children: [
                  for (final g in goals)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: buildGoalCard(g),
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: 10),
        SeigaihaCard(
          showMotif: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calculate_outlined, size: 18, color: t.accentPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Simulasi Pencapaian Target',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: t.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _simTargetCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter(cur)],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: 'Target ($cur)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _simCurrentCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter(cur)],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: 'Dana Awal ($cur)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _simMonthlyCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter(cur)],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(labelText: 'Setoran Rutin ($cur)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: UwitKuDropdownField<String>(
                      key: ValueKey('sim_freq_$_simFreq'),
                      value: _simFreq,
                      labelText: 'Frekuensi',
                      options: const [
                        UwitKuDropdownOption(value: 'weekly', label: 'Mingguan'),
                        UwitKuDropdownOption(value: 'monthly', label: 'Bulanan'),
                      ],
                      onChanged: (v) => setState(() => _simFreq = v ?? 'monthly'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: t.bgCanvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: t.borderSubtle),
                ),
                child: Text(
                  simRem == 0
                      ? 'Target sudah tercapai dengan dana saat ini.'
                      : (simSteps > 0
                          ? 'Sisa ${formatCurrency(simRem, cur, hidden: hide)} akan tercapai dalam $simSteps ${_simFreq == 'weekly' ? 'minggu' : 'bulan'} (~$simMonths bulan).'
                          : 'Masukkan nominal setoran rutin > 0 untuk melihat simulasi.'),
                  style: tabularStyle(TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: t.textSecondary)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
