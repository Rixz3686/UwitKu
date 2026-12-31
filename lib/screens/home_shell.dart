import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/file_transfer.dart';
import '../utils/formatters.dart';
import '../widgets/account_sheet.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/calculator_dialog.dart';
import '../widgets/sakura_petals.dart';
import '../widgets/security_dialog.dart';
import '../widgets/wagara_widgets.dart';
import 'budgets_screen.dart';
import 'goals_screen.dart';
import 'overview_screen.dart';
import 'recurring_screen.dart';
import 'reports_screen.dart';
import 'transactions_screen.dart';

class HomeShell extends StatefulWidget {
  final AppController controller;
  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static const _navItems = [
    (label: 'Beranda', title: 'Overview', icon: Icons.dashboard_outlined),
    (label: 'Riwayat', title: 'Transaksi', icon: Icons.receipt_long_outlined),
    (label: 'Budget', title: 'Budgets', icon: Icons.pie_chart_outline),
    (label: 'Goals', title: 'Goals & Wishlist', icon: Icons.emoji_events_outlined),
    (label: 'Rutin', title: 'Transaksi Rutin', icon: Icons.repeat),
    (label: 'Laporan', title: 'Laporan', icon: Icons.bar_chart_outlined),
  ];

  void _openTransactionSheet(BuildContext context, {double? initialAmount, TransactionModel? editing}) {
    final c = widget.controller;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.uwit.bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => AddTransactionSheet(
        categories: c.categories,
        currency: c.currency,
        initialAmount: initialAmount,
        editing: editing,
        onSubmit: ({required type, required amount, required categoryId, required date, note}) {
          if (editing != null) {
            return c.updateTransaction(
              id: editing.id,
              type: type,
              amount: amount,
              categoryId: categoryId,
              date: date,
              note: note,
            );
          }
          return c.addTransaction(
            type: type,
            amount: amount,
            categoryId: categoryId,
            date: date,
            note: note,
          );
        },
      ),
    );
  }

  void _openAccountSheet(BuildContext context) {
    final c = widget.controller;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.uwit.bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => AccountSheet(
        accounts: c.accounts,
        activeAccountId: c.activeAccount?.id ?? 'acc_default',
        onSelect: c.selectAccount,
        onCreate: c.createAccount,
        onUpdate: c.updateAccount,
        onDelete: c.deleteAccount,
      ),
    );
  }

  void _openBackupDialog(BuildContext context) {
    final c = widget.controller;
    final t = context.uwit;
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Backup Data', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            IconButton(onPressed: () => Navigator.of(dlgCtx).pop(), icon: const Icon(Icons.close, size: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pilih cara mencadangkan data akun UwitKu:',
              style: TextStyle(fontSize: 13, color: t.textSecondary),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () async {
                final filename = 'uwitku-backup-${todayIso()}.json';
                final confirmed = await showDialog<bool>(
                  context: dlgCtx,
                  builder: (confirmCtx) => AlertDialog(
                    backgroundColor: t.bgSurface,
                    title: const Text('Konfirmasi Ekspor Backup', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    content: Text('Unduh snapshot backup akun aktif ($filename)?', style: TextStyle(fontSize: 13, color: t.textPrimary)),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(confirmCtx).pop(false), child: const Text('Batal')),
                      FilledButton(onPressed: () => Navigator.of(confirmCtx).pop(true), child: const Text('Ya, Unduh')),
                    ],
                  ),
                );
                if (confirmed != true) return;
                final json = await c.exportAccountJson();
                final saved = await downloadTextFile(
                  filename: filename,
                  content: json,
                  mimeType: 'application/json;charset=utf-8',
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
              icon: const Icon(Icons.download_outlined, size: 18),
              label: const Text('Unduh Snapshot (.json)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(dlgCtx).pop();
                _openSecurity(context);
              },
              icon: const Icon(Icons.lock_outline, size: 18),
              label: const Text('Backup Terenkripsi & Restore'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dlgCtx).pop(), child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _openCalculator(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => CalculatorDialog(
        currency: widget.controller.currency,
        onUseAsTransaction: (amt) => _openTransactionSheet(context, initialAmount: amt),
      ),
    );
  }

  void _openSecurity(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => SecurityDialog(controller: widget.controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;
    final idx = c.activeTab;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;
    final isSm = width >= 600;
    final isMd = width >= 900;
    final (periodStart, periodEnd) = c.currentPeriodRange;

    return Stack(
      children: [
        Scaffold(
          key: _scaffoldKey,
          backgroundColor: t.bgCanvas,
          drawer: _WebMatchedDrawer(
            controller: c,
            navItems: _navItems,
            isDark: isDark,
            onOpenAccounts: () => _openAccountSheet(context),
            onOpenSecurity: () => _openSecurity(context),
            onOpenBackup: () => _openBackupDialog(context),
          ),
          body: WagaraCanvasBackground(
            backgroundOverlay: SakuraPetals(enabled: c.sakuraEnabled),
            child: Stack(
              children: [
                Column(
                  children: [
                    _WebTopNav(
                      controller: c,
                      pageTitle: _navItems[idx].title,
                      periodLabel: formatPeriodRange(periodStart, periodEnd),
                      isSm: isSm,
                      isMd: isMd,
                      onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                      onAccountTap: (acc, isActive) {
                        if (isActive) {
                          _openAccountSheet(context);
                        } else {
                          c.selectAccount(acc.id);
                        }
                      },
                      onManageAccounts: () => _openAccountSheet(context),
                      onOpenCalculator: () => _openCalculator(context),
                      onAddTap: () => _openTransactionSheet(context),
                    ),
                    Expanded(
                      child: c.loading
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 76,
                                    height: 76,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: t.bgSurface,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: t.accentPrimary.withValues(alpha: 0.45)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: t.accentPrimary.withValues(alpha: 0.22),
                                          blurRadius: 20,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'UwitKu',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: t.textPrimary),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Catatan Keuangan',
                                    style: TextStyle(fontSize: 12, color: t.textSecondary),
                                  ),
                                  const SizedBox(height: 16),
                                  const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.2),
                                  ),
                                ],
                              ),
                            )
                          : Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 1180),
                                child: switch (idx) {
                                  1 => TransactionsScreen(
                                      controller: c,
                                      onAddTransaction: () => _openTransactionSheet(context),
                                      onEditTransaction: (tx) => _openTransactionSheet(context, editing: tx),
                                    ),
                                  2 => BudgetsScreen(controller: c),
                                  3 => GoalsScreen(controller: c),
                                  4 => RecurringScreen(controller: c),
                                  5 => ReportsScreen(controller: c),
                                  _ => OverviewScreen(
                                      controller: c,
                                      onAddTransaction: () => _openTransactionSheet(context),
                                      onEditTransaction: (tx) => _openTransactionSheet(context, editing: tx),
                                      onViewTransactions: () => c.setActiveTab(1),
                                    ),
                                },
                              ),
                            ),
                    ),
                  ],
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: MediaQuery.of(context).padding.bottom + 8,
                  child: Center(
                    child: _FloatingBottomDock(
                      items: _navItems,
                      activeIndex: idx,
                      onSelect: c.setActiveTab,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (c.locked) Positioned.fill(child: PinLockOverlay(controller: c)),
      ],
    );
  }
}

class _WebTopNav extends StatelessWidget {
  final AppController controller;
  final String pageTitle;
  final String periodLabel;
  final bool isSm;
  final bool isMd;
  final VoidCallback onMenuTap;
  final void Function(AccountModel acc, bool isActive) onAccountTap;
  final VoidCallback onManageAccounts;
  final VoidCallback onOpenCalculator;
  final VoidCallback onAddTap;

  const _WebTopNav({
    required this.controller,
    required this.pageTitle,
    required this.periodLabel,
    required this.isSm,
    required this.isMd,
    required this.onMenuTap,
    required this.onAccountTap,
    required this.onManageAccounts,
    required this.onOpenCalculator,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final topPad = MediaQuery.of(context).padding.top;
    const double controlSize = 34.0;
    const double outerRadius = 9.0;
    const double groupGap = 6.0;

    final accountPager = Container(
      height: controlSize,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: t.bgSurface,
        borderRadius: BorderRadius.circular(outerRadius),
        border: Border.all(color: t.borderStrong),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < controller.accounts.length; i++) ...[
              _AccountPagerSlot(
                index: i + 1,
                account: controller.accounts[i],
                isActive: controller.accounts[i].id == controller.activeAccount?.id,
                onTap: () => onAccountTap(
                  controller.accounts[i],
                  controller.accounts[i].id == controller.activeAccount?.id,
                ),
              ),
              const SizedBox(width: 2.5),
            ],
            InkWell(
              onTap: onManageAccounts,
              borderRadius: BorderRadius.circular(6.5),
              child: SizedBox(
                width: 27,
                height: 27,
                child: Icon(Icons.add, size: 15, color: t.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.only(top: topPad),
      decoration: BoxDecoration(
        color: t.bgTopbar,
        border: Border(bottom: BorderSide(color: t.borderSubtle)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: isMd ? 20 : (isSm ? 16 : 12)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _TopIconButton(
                    icon: Icons.menu,
                    tooltip: 'Buka menu navigasi',
                    size: controlSize,
                    onTap: onMenuTap,
                  ),
                  const SizedBox(width: groupGap),
                  Container(
                    width: controlSize,
                    height: controlSize,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(outerRadius),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
                  ),
                  if (isSm) ...[
                    const SizedBox(width: 8),
                    Text(
                      'UwitKu',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: t.textPrimary, letterSpacing: -0.2),
                    ),
                  ],
                  if (isMd) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '· $pageTitle',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: t.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  if (!isSm) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: accountPager,
                      ),
                    ),
                    const SizedBox(width: groupGap),
                  ] else ...[
                    const Spacer(),
                    if (isMd) ...[
                      Container(
                        height: controlSize,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: t.bgSurface,
                          borderRadius: BorderRadius.circular(outerRadius),
                          border: Border.all(color: t.borderSubtle),
                        ),
                        child: Text(
                          periodLabel,
                          style: tabularStyle(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: accountPager,
                    ),
                    const SizedBox(width: groupGap),
                    _TopIconButton(
                      icon: Icons.local_florist_outlined,
                      tooltip: controller.sakuraEnabled ? 'Matikan efek sakura' : 'Aktifkan efek sakura',
                      size: controlSize,
                      active: controller.sakuraEnabled,
                      onTap: controller.toggleSakura,
                    ),
                    const SizedBox(width: groupGap),
                  ],
                  _TopIconButton(
                    icon: controller.hideAmounts ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    tooltip: controller.hideAmounts ? 'Tampilkan nominal' : 'Sembunyikan nominal',
                    size: controlSize,
                    active: controller.hideAmounts,
                    onTap: controller.toggleHideAmounts,
                  ),
                  const SizedBox(width: groupGap),
                  _TopIconButton(
                    icon: Icons.calculate_outlined,
                    tooltip: 'Kalkulator',
                    size: controlSize,
                    onTap: onOpenCalculator,
                  ),
                  const SizedBox(width: groupGap),
                  SizedBox(
                    height: controlSize,
                    width: isSm ? null : controlSize,
                    child: FilledButton(
                      onPressed: onAddTap,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(controlSize, controlSize),
                        padding: EdgeInsets.symmetric(horizontal: isSm ? 11 : 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.standard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(outerRadius)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add, size: 17),
                          if (isSm) ...[
                            const SizedBox(width: 4),
                            const Text('Tambah', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final double size;
  final bool active;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.bgSurface,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: active ? t.accentPrimary : t.borderStrong),
          ),
          child: Icon(icon, size: 17, color: active ? t.accentPrimary : t.textPrimary),
        ),
      ),
    );
  }
}

class _AccountPagerSlot extends StatelessWidget {
  final int index;
  final AccountModel account;
  final bool isActive;
  final VoidCallback onTap;

  const _AccountPagerSlot({
    required this.index,
    required this.account,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Tooltip(
      message: '${account.name} (${account.currency})',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6.5),
        child: Container(
          height: 27,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? t.accentPrimary : t.bgElevated,
            borderRadius: BorderRadius.circular(6.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isActive) ...[
                Icon(Icons.check, size: 13, color: t.accentPrimaryText),
                const SizedBox(width: 2.5),
              ],
              Text(
                '$index',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isActive ? t.accentPrimaryText : t.textSecondary,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                account.currency == 'JPY' ? '¥' : 'Rp',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: (isActive ? t.accentPrimaryText : t.textSecondary).withValues(alpha: isActive ? 0.95 : 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebMatchedDrawer extends StatelessWidget {
  final AppController controller;
  final List<({String label, String title, IconData icon})> navItems;
  final bool isDark;
  final VoidCallback onOpenAccounts;
  final VoidCallback onOpenSecurity;
  final VoidCallback onOpenBackup;

  const _WebMatchedDrawer({
    required this.controller,
    required this.navItems,
    required this.isDark,
    required this.onOpenAccounts,
    required this.onOpenSecurity,
    required this.onOpenBackup,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final idx = controller.activeTab;

    return Drawer(
      width: 272,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.38, 0.58, 0.78, 1.0],
                  colors: t.railGradient,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: AsanohaPatternPainter(
                  strokeColor: isDark
                      ? const Color(0x2EF4A6B8)
                      : const Color(0x2E5B494E),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: t.railBorder)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.asset('assets/images/logo.png', width: 32, height: 32, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('UwitKu', style: TextStyle(color: t.railText, fontSize: 15, fontWeight: FontWeight.w800)),
                            Text('Dashboard Keuangan', style: TextStyle(color: t.railTextMuted, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close, size: 19, color: t.railText),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                      onOpenAccounts();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: t.railCardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: t.railBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: t.accentPrimary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              controller.currency == 'JPY' ? '¥' : 'Rp',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t.accentPrimaryText),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  controller.activeAccount?.name ?? 'Akun Utama',
                                  style: TextStyle(color: t.railText, fontSize: 12.5, fontWeight: FontWeight.w700),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${controller.currency == 'JPY' ? 'Jepang (JPY)' : 'Indonesia (IDR)'} · Ganti Akun',
                                  style: TextStyle(color: t.railTextMuted, fontSize: 10.5),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.swap_horiz, size: 18, color: t.railTextMuted),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                  child: Text(
                    'MENU UTAMA',
                    style: TextStyle(color: t.railLabel, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.9),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    itemCount: navItems.length,
                    itemBuilder: (context, i) {
                      final active = i == idx;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: InkWell(
                          onTap: () {
                            controller.setActiveTab(i);
                            Navigator.of(context).pop();
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: active ? t.railActiveBg : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: active ? t.railActiveBorder : Colors.transparent),
                            ),
                            child: Row(
                              children: [
                                Icon(navItems[i].icon, size: 18, color: active ? t.railActiveText : t.railTextMuted),
                                const SizedBox(width: 10),
                                Text(
                                  navItems[i].title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                    color: active ? t.railActiveText : t.railTextMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: t.railBorder)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RailPillAction(
                        icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                        label: isDark ? 'Mode Terang' : 'Mode Gelap',
                        switchState: isDark,
                        onTap: controller.toggleTheme,
                      ),
                      const SizedBox(height: 6),
                      _RailPillAction(
                        icon: Icons.local_florist_outlined,
                        label: 'Efek Sakura',
                        switchState: controller.sakuraEnabled,
                        onTap: controller.toggleSakura,
                      ),
                      const SizedBox(height: 6),
                      _RailPillAction(
                        icon: Icons.security_outlined,
                        label: 'Keamanan & Data',
                        onTap: () {
                          Navigator.of(context).pop();
                          onOpenSecurity();
                        },
                      ),
                      const SizedBox(height: 6),
                      _RailPillAction(
                        icon: Icons.backup_outlined,
                        label: 'Backup Data',
                        onTap: () {
                          Navigator.of(context).pop();
                          onOpenBackup();
                        },
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'UwitKu v1.4.1 Native',
                          style: TextStyle(fontSize: 10.5, color: t.railTextMuted, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RailPillAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool? switchState;
  final VoidCallback onTap;

  const _RailPillAction({
    required this.icon,
    required this.label,
    this.switchState,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: t.railCardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: t.railBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: t.railText),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.railText)),
            ),
            if (switchState != null)
              Container(
                width: 36,
                height: 20,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: t.bgElevated.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: t.railBorder),
                ),
                alignment: switchState! ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: t.accentPrimary, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingBottomDock extends StatelessWidget {
  final List<({String label, String title, IconData icon})> items;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  const _FloatingBottomDock({
    required this.items,
    required this.activeIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: t.bgTopbar,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: t.borderStrong),
          boxShadow: const [
            BoxShadow(color: Color(0x2E000000), blurRadius: 28, offset: Offset(0, 10)),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onSelect(i),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                    decoration: BoxDecoration(
                      color: i == activeIndex ? t.accentPrimary : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          items[i].icon,
                          size: 17,
                          color: i == activeIndex ? t.accentPrimaryText : t.textSecondary,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: i == activeIndex ? t.accentPrimaryText : t.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
