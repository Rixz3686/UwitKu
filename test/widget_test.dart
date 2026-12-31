import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uwitku_mobile/data/storage_web.dart';
import 'package:uwitku_mobile/main.dart';
import 'package:uwitku_mobile/screens/recurring_screen.dart';
import 'package:uwitku_mobile/screens/transactions_screen.dart';
import 'package:uwitku_mobile/state/app_controller.dart';
import 'package:uwitku_mobile/theme/uwitku_theme.dart';
import 'package:uwitku_mobile/utils/formatters.dart';
import 'package:uwitku_mobile/widgets/calculator_dialog.dart';
import 'package:uwitku_mobile/widgets/sakura_petals.dart';
import 'package:uwitku_mobile/widgets/wagara_widgets.dart';

class _TestAppController extends AppController {
  @override
  bool get loading => false;

  @override
  bool get sakuraEnabled => false;

  @override
  Future<void> init() async {}
}

void main() {
  test('formatCurrency, formatShortTick, and computeSalaryPeriod work accurately', () {
    expect(formatCurrency(1250000, 'IDR'), 'Rp 1.250.000');
    expect(formatCurrency(12500, 'JPY'), '¥12,500');
    expect(formatCurrency(50000, 'IDR', hidden: true), '••••••');

    expect(formatShortTick(1500000, 'IDR'), '1.5jt');
    expect(formatShortTick(500000, 'IDR'), '500rb');
    expect(formatShortTick(12000, 'JPY'), '¥12k');

    final (s1, e1, _) = computeSalaryPeriod(DateTime(2026, 4, 15), 1);
    expect(s1, '2026-04-01');
    expect(e1, '2026-04-30');

    final (s2, e2, _) = computeSalaryPeriod(DateTime(2026, 4, 10), 25);
    expect(s2, '2026-03-25');
    expect(e2, '2026-04-24');

    expect(formatAmountInput(4500000, 'IDR'), '4.500.000');
    expect(formatAmountInput(4500000, 'JPY'), '4,500,000');
    expect(parseAmountInput('4.500.000'), 4500000);
    expect(parseAmountInput('4,500,000'), 4500000);

    const idrFmt = ThousandsSeparatorInputFormatter('IDR');
    final resIdr = idrFmt.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '4500000', selection: TextSelection.collapsed(offset: 7)),
    );
    expect(resIdr.text, '4.500.000');

    const jpyFmt = ThousandsSeparatorInputFormatter('JPY');
    final resJpy = jpyFmt.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '4500000', selection: TextSelection.collapsed(offset: 7)),
    );
    expect(resJpy.text, '4,500,000');
  });

  test('WebFinanceStorage supports full CRUD and carry-over summary', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = WebFinanceStorage();
    await storage.init();

    await storage.addTransaction(
      type: 'income',
      amount: 1000000,
      categoryId: 'inc-salary',
      date: '2026-03-15',
      note: 'Gaji Maret',
    );
    await storage.addTransaction(
      type: 'expense',
      amount: 250000,
      categoryId: 'exp-food',
      date: '2026-04-05',
      note: 'Makan',
    );

    final noCarry = await storage.getMonthlySummary('2026-04-01', '2026-04-30', carryOver: false);
    expect(noCarry.openingBalance, 1000000);
    expect(noCarry.balance, -250000);

    final withCarry = await storage.getMonthlySummary('2026-04-01', '2026-04-30', carryOver: true);
    expect(withCarry.balance, 750000);

    final txs = await storage.getTransactions('2026-04-01', '2026-04-30');
    expect(txs.length, 1);
    await storage.updateTransaction(
      id: txs.first.id,
      type: 'expense',
      amount: 300000,
      categoryId: 'exp-food',
      date: '2026-04-05',
      note: 'Makan Updated',
    );
    final updatedTxs = await storage.getTransactions('2026-04-01', '2026-04-30');
    expect(updatedTxs.first.amount, 300000);

    await storage.createGoal(name: 'Laptop', targetAmount: 5000000, currentAmount: 1000000);
    final goals = await storage.getGoals();
    expect(goals.length, 1);
    await storage.adjustGoalAmount(goals.first.id, 500000);
    expect((await storage.getGoals()).first.currentAmount, 1500000);

    await storage.createRecurring(
      name: 'Cicilan Laptop',
      type: 'expense',
      kind: 'installment',
      amount: 350000,
      categoryId: 'exp-bills',
      dayOfMonth: 10,
      billingCycle: 'monthly',
      totalInstallments: 12,
    );
    final recs = await storage.getRecurring();
    expect(recs.length, 1);
    expect(recs.first.isActive, true);
    expect(recs.first.totalInstallments, 12);

    await storage.recordRecurringPayment(recs.first, '2026-04-10');
    final recsAfterPay = await storage.getRecurring();
    expect(recsAfterPay.first.paidInstallments, 1);
    expect(recsAfterPay.first.lastPaidDate, '2026-04-10');
    final payments = await storage.getRecurringPayments(recs.first.id);
    expect(payments.length, 1);

    await storage.toggleRecurring(recs.first.id, false);
    expect((await storage.getRecurring()).first.isActive, false);

    await storage.updateAccount('acc_default', name: 'Dompet Harian', currency: 'JPY');
    expect((await storage.getAccountById('acc_default'))?.name, 'Dompet Harian');
    expect((await storage.getAccountById('acc_default'))?.currency, 'JPY');

    await storage.updateCategory(
      id: 'exp-food',
      name: 'Makanan & Minuman',
      type: 'expense',
      color: '#EF4444',
      monthlyBudget: 1500000,
      rolloverEnabled: true,
    );
    final auditLogs = await storage.getBudgetAuditLogs();
    expect(auditLogs.length, 1);
    expect(auditLogs.first.newBudget, 1500000);

    final goalLogs = await storage.getGoalSavings(goals.first.id);
    expect(goalLogs.length, 1);

    final nextCycle = computeNextSalaryCycle(25, '2026-04-20');
    expect(nextCycle.$1, '2026-04-20');
    expect(nextCycle.$2, '2026-05-24');
  });

  test('AppController CSV import/export and encrypted backup work', () async {
    SharedPreferences.setMockInitialValues({});
    final ctrl = AppController(storage: WebFinanceStorage());
    await ctrl.init();

    final csvInput = '${todayIso()},expense,Belanja,Groceries,50000\n';
    expect(ctrl.countValidCsvRows(csvInput), 1);
    final imported = await ctrl.importTransactionsCsv(csvInput);
    expect(imported, 1);

    final csv = ctrl.exportTransactionsCsv();
    expect(csv.startsWith('\uFEFF'), true);
    expect(csv.contains('Groceries'), true);

    final tpl = ctrl.generateCsvTemplate();
    expect(tpl.startsWith('\uFEFF'), true);
    expect(ctrl.countValidCsvRows(tpl), 2);

    final reportCsv = ctrl.exportReportCsv();
    expect(reportCsv.startsWith('\uFEFF'), true);
    expect(reportCsv.contains('RINGKASAN PERIODE'), true);

    final enc = await ctrl.exportEncryptedBackup('secret123');
    expect(enc.contains('uwitku_enc_v1'), true);
    await ctrl.restoreEncryptedBackup(enc, 'secret123');
  });

  testWidgets('UwitKuApp renders web-parity shell and 6 tabs', (WidgetTester tester) async {
    await tester.pumpWidget(UwitKuApp(controller: _TestAppController()));
    await tester.pump();

    expect(find.text('Saldo Aktif'), findsOneWidget);
    expect(find.text('Pencatatan Cepat'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('Rutin'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.byIcon(Icons.calculate_outlined), findsOneWidget);
  });

  testWidgets('All 6 tabs render without overflow on 360x800 mobile viewport', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(UwitKuApp(controller: _TestAppController()));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pump();
    expect(tester.takeException(), isNull);

    for (final label in ['Riwayat', 'Budget', 'Goals', 'Rutin', 'Laporan', 'Beranda']) {
      await tester.tap(find.text(label));
      await tester.pump();
      final err = tester.takeException();
      expect(err, isNull, reason: 'Overflow on tab $label: ${err is FlutterError ? err.toStringDeep() : err}');
    }
  });

  testWidgets('UwitKuDropdownField opens compact menu and selects options including empty string', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? selected = 'cat_1';
    await tester.pumpWidget(
      MaterialApp(
        theme: buildUwitKuTheme(Brightness.dark),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) {
                return UwitKuDropdownField<String>(
                  value: selected,
                  labelText: 'Kategori',
                  options: const [
                    UwitKuDropdownOption(value: '', label: 'Kategori Utama'),
                    UwitKuDropdownOption(value: 'cat_1', label: 'Belanja', dotColor: Colors.pink),
                    UwitKuDropdownOption(value: 'cat_2', label: 'Makanan & Minuman', dotColor: Colors.red),
                  ],
                  onChanged: (v) => setState(() => selected = v),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Belanja'), findsOneWidget);
    await tester.tap(find.text('Belanja'));
    await tester.pumpAndSettle();

    expect(find.text('Kategori Utama'), findsOneWidget);
    expect(find.text('Makanan & Minuman'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Kategori Utama'));
    await tester.pumpAndSettle();

    expect(selected, '');
    expect(find.text('Kategori Utama'), findsOneWidget);
    expect(find.text('Makanan & Minuman'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('UwitKuApp applies initialThemeMode dark immediately on frame 0', (WidgetTester tester) async {
    final darkCtrl = AppController(
      storage: WebFinanceStorage(),
      initialThemeMode: ThemeMode.dark,
    );
    await tester.pumpWidget(UwitKuApp(controller: darkCtrl));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    final scaffoldCtx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldCtx).brightness, Brightness.dark);
  });

  testWidgets('AnimatedKpiCounter animates to target, updates smoothly, and respects hidden', (WidgetTester tester) async {
    double amount = 1500000;
    bool hidden = false;
    late StateSetter setLocalState;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUwitKuTheme(Brightness.light),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setLocalState = setState;
              return AnimatedKpiCounter(
                value: amount,
                currency: 'IDR',
                hidden: hidden,
              );
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Rp 1.500.000', findRichText: true), findsOneWidget);

    setLocalState(() => amount = 2000000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    expect(find.text('Rp 2.000.000', findRichText: true), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Rp 2.000.000', findRichText: true), findsOneWidget);

    setLocalState(() => hidden = true);
    await tester.pump();
    expect(find.text('••••••', findRichText: true), findsOneWidget);
  });

  testWidgets('All 6 tabs render dynamically on tablet portrait (768x1024) and landscape (1180x820)', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(768, 1024), const Size(1180, 820)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(UwitKuApp(controller: _TestAppController()));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Layout error at $size');

      for (final label in ['Riwayat', 'Budget', 'Goals', 'Rutin', 'Laporan', 'Beranda']) {
        await tester.tap(find.text(label));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Layout error on $label at $size');
      }
    }
  });

  test('WebFinanceStorage.deleteCategory moves transactions to same-type category and clears parent_id', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = WebFinanceStorage();
    await storage.init();

    await storage.createCategory(name: 'Jajan', type: 'expense', color: '#FF0000');
    final cats = await storage.getCategories();
    final jajan = cats.firstWhere((c) => c.name == 'Jajan');

    await storage.createCategory(name: 'Kopi', type: 'expense', color: '#00FF00', parentId: jajan.id);
    await storage.addTransaction(
      type: 'expense',
      amount: 25000,
      categoryId: jajan.id,
      date: todayIso(),
      note: 'Boba',
    );

    await storage.deleteCategory(jajan.id);

    final afterCats = await storage.getCategories();
    expect(afterCats.any((c) => c.id == jajan.id), false);
    final kopi = afterCats.firstWhere((c) => c.name == 'Kopi');
    expect(kopi.parentId, isNull);

    final txs = await storage.getAllTransactions();
    expect(txs.length, 1);
    final movedCat = afterCats.firstWhere((c) => c.id == txs.first.categoryId);
    expect(movedCat.type, 'expense');
  });

  test('WebFinanceStorage.deleteCategory throws StateError when only 1 category remains', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = WebFinanceStorage();
    await storage.init();

    var cats = await storage.getCategories();
    while (cats.length > 1) {
      await storage.deleteCategory(cats.first.id);
      cats = await storage.getCategories();
    }
    expect(cats.length, 1);
    await expectLater(storage.deleteCategory(cats.first.id), throwsStateError);
  });

  testWidgets('CalculatorDialog continues arithmetic from negative result', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUwitKuTheme(Brightness.light),
        home: Scaffold(
          body: CalculatorDialog(
            currency: 'IDR',
            onUseAsTransaction: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, '5'));
    await tester.tap(find.widgetWithText(ElevatedButton, '−'));
    await tester.tap(find.widgetWithText(ElevatedButton, '1'));
    await tester.tap(find.widgetWithText(ElevatedButton, '0'));
    await tester.tap(find.widgetWithText(ElevatedButton, '='));
    await tester.pump();
    expect(find.text('Rp -5'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, '+'));
    await tester.tap(find.widgetWithText(ElevatedButton, '1'));
    await tester.tap(find.widgetWithText(ElevatedButton, '0'));
    await tester.tap(find.widgetWithText(ElevatedButton, '='));
    await tester.pump();
    expect(find.text('Rp 5'), findsOneWidget);
  });

  testWidgets('TransactionsScreen search filter matches nominal amount', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final ctrl = AppController(storage: WebFinanceStorage());
    await ctrl.init();
    await ctrl.addTransaction(
      type: 'expense',
      amount: 123456,
      categoryId: 'exp-food',
      date: todayIso(),
      note: 'Makan siang',
    );
    await ctrl.addTransaction(
      type: 'expense',
      amount: 99000,
      categoryId: 'exp-food',
      date: todayIso(),
      note: 'Kopi',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUwitKuTheme(Brightness.light),
        home: Scaffold(
          body: TransactionsScreen(
            controller: ctrl,
            onAddTransaction: () {},
            onEditTransaction: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Kopi'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pump();

    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Kopi'), findsNothing);
  });

  testWidgets('SakuraPetals(enabled: false) renders SizedBox.shrink without active animation', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SakuraPetals(enabled: false),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.descendant(of: find.byType(SakuraPetals), matching: find.byType(CustomPaint)),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(SakuraPetals), matching: find.byType(SizedBox)),
      findsOneWidget,
    );
  });

  testWidgets('RecurringScreen action bar fits within narrow viewports without clipping', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final ctrl = AppController(storage: WebFinanceStorage());
    await ctrl.init();
    await ctrl.createRecurring(
      name: 'wifi',
      type: 'expense',
      kind: 'subscription',
      amount: 180000,
      categoryId: 'exp-bills',
      dayOfMonth: 21,
    );

    for (final size in [const Size(320, 700), const Size(360, 800)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildUwitKuTheme(Brightness.light),
          home: Scaffold(body: RecurringScreen(controller: ctrl)),
        ),
      );
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Aktif'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Overflow at $size');

      for (final finder in [
        find.text('Aktif'),
        find.text('Catat'),
        find.byIcon(Icons.edit_outlined),
        find.byIcon(Icons.history),
        find.byIcon(Icons.delete_outline),
      ]) {
        expect(finder, findsOneWidget);
        expect(tester.getRect(finder).right, lessThanOrEqualTo(size.width), reason: 'Clipped at $size');
      }
    }
  });

  testWidgets('UwitKuDropdownField with >7 options attaches Scrollbar cleanly on desktop/web platform', (WidgetTester tester) async {
    String? selected = 'opt_1';
    final options = [
      for (var i = 1; i <= 10; i++) UwitKuDropdownOption(value: 'opt_$i', label: 'Kategori $i'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: buildUwitKuTheme(Brightness.light).copyWith(platform: TargetPlatform.windows),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => UwitKuDropdownField<String>(
                value: selected,
                labelText: 'Kategori',
                options: options,
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Kategori 1'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Kategori 10'),
      50,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Kategori 10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori 10'));
    await tester.pumpAndSettle();
    expect(selected, 'opt_10');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'UwitKuApp renders all 6 tabs on desktop/web platform without Scrollbar assertion',
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(UwitKuApp(controller: _TestAppController()));
    await tester.pump();
    expect(tester.takeException(), isNull);

    for (final label in ['Riwayat', 'Budget', 'Goals', 'Rutin', 'Laporan', 'Beranda']) {
      await tester.tap(find.text(label));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Scrollbar/layout error on $label');
    }
  });
}
