import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database_manager.dart';
import '../models/finance_models.dart';
import '../utils/formatters.dart';

class AppController extends ChangeNotifier {
  final FinanceStorage _db;
  AppController({
    FinanceStorage? storage,
    ThemeMode initialThemeMode = ThemeMode.light,
    SharedPreferences? initialPrefs,
  })  : _db = storage ?? createFinanceStorage(),
        _themeMode = initialThemeMode,
        _prefs = initialPrefs;
  SharedPreferences? _prefs;

  ThemeMode _themeMode;
  bool _sakuraEnabled = true;
  bool _hideAmounts = false;
  int _activeTab = 0;
  bool _loading = true;
  String? _error;

  String _periodMode = 'salary';
  int _salaryDay = 1;
  DateTime _anchorDate = DateTime.now();
  String _customStart = '';
  String _customEnd = '';
  bool _carryOver = false;
  int _historicalMonths = 6;

  String? _pinCode;
  bool _locked = false;
  bool _biometricEnabled = false;
  SalaryCycleOverride? _cycleOverride;

  List<AccountModel> _accounts = [];
  AccountModel? _activeAccount;
  List<CategoryModel> _categories = [];
  List<TransactionModel> _transactions = [];
  List<TransactionModel> _allTransactions = [];
  MonthlySummaryModel _summary = MonthlySummaryModel.empty;
  InsightsModel _insights = InsightsModel.empty;
  List<MonthlyHistoryPoint> _historical = [];
  List<GoalModel> _goals = [];
  SavingsSummaryModel _savings = SavingsSummaryModel.empty;
  List<RecurringModel> _recurring = [];

  ThemeMode get themeMode => _themeMode;
  bool get sakuraEnabled => _sakuraEnabled;
  bool get hideAmounts => _hideAmounts;
  int get activeTab => _activeTab;
  bool get loading => _loading;
  String? get error => _error;

  String get periodMode => _periodMode;
  int get salaryDay => _salaryDay;
  DateTime get anchorDate => _anchorDate;
  String get customStart => _customStart;
  String get customEnd => _customEnd;
  bool get carryOver => _carryOver;
  int get historicalMonths => _historicalMonths;

  bool get pinEnabled => _pinCode != null && _pinCode!.isNotEmpty;
  bool get locked => _locked;
  bool get biometricEnabled => _biometricEnabled;
  SalaryCycleOverride? get cycleOverride => _cycleOverride;

  List<AccountModel> get accounts => _accounts;
  AccountModel? get activeAccount => _activeAccount;
  String get currency => _activeAccount?.currency ?? 'IDR';
  List<CategoryModel> get categories => _categories;
  List<TransactionModel> get transactions => _transactions;
  List<TransactionModel> get allTransactions => _allTransactions;
  MonthlySummaryModel get summary => _summary;
  InsightsModel get insights => _insights;
  List<MonthlyHistoryPoint> get historical => _historical;
  List<GoalModel> get goals => _goals;
  SavingsSummaryModel get savings => _savings;
  List<RecurringModel> get recurring => _recurring;

  bool _isAnchorCurrentCycle() {
    final now = DateTime.now();
    final current = computeSalaryPeriod(now, _salaryDay);
    final anchored = computeSalaryPeriod(_anchorDate, _salaryDay);
    return current.$1 == anchored.$1 && current.$2 == anchored.$2;
  }

  (String start, String end, int daysLeft) get currentPeriodInfo {
    if (_periodMode == 'custom' && _customStart.isNotEmpty && _customEnd.isNotEmpty) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final endDate = DateTime.tryParse(_customEnd);
      final left = endDate == null || today.isAfter(endDate) ? 0 : endDate.difference(today).inDays + 1;
      return (_customStart, _customEnd, left);
    }
    if (_periodMode == 'salary' && _cycleOverride != null && _isAnchorCurrentCycle()) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final endDate = DateTime.tryParse(_cycleOverride!.end);
      final left = endDate == null || today.isAfter(endDate) ? 0 : endDate.difference(today).inDays + 1;
      return (_cycleOverride!.start, _cycleOverride!.end, left);
    }
    return computeSalaryPeriod(_anchorDate, _salaryDay);
  }

  (String, String) get currentPeriodRange {
    final info = currentPeriodInfo;
    return (info.$1, info.$2);
  }

  int get daysLeft => currentPeriodInfo.$3;

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    try {
      _prefs ??= await SharedPreferences.getInstance();
      _themeMode = _prefs?.getString('uwitku-theme') == 'dark' ? ThemeMode.dark : ThemeMode.light;
      _sakuraEnabled = _prefs?.getBool('uwitku_sakura') ?? true;
      _hideAmounts = _prefs?.getBool('uwitku_hide_amounts') ?? false;
      _periodMode = _prefs?.getString('uwitku_period_mode') ?? 'salary';
      _salaryDay = (_prefs?.getInt('uwitku_salary_day') ?? 1).clamp(1, 31);
      _carryOver = _prefs?.getBool('uwitku_carry_over') ?? false;
      final now = DateTime.now();
      _customStart = _prefs?.getString('uwitku_custom_start') ?? toIsoDate(DateTime(now.year, now.month, 1));
      _customEnd = _prefs?.getString('uwitku_custom_end') ?? toIsoDate(DateTime(now.year, now.month + 1, 0));
      _pinCode = _prefs?.getString('uwitku_pin_code');
      _biometricEnabled = _prefs?.getBool('uwitku_biometric_enabled') ?? false;
      _locked = pinEnabled;

      final savedAcc = _prefs?.getString('uwitku_active_account_id');
      await _db.init(savedAcc);
      _loadCycleOverride(_db.activeAccountId);
      await refreshAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    _accounts = await _db.listAccounts();
    _activeAccount = _accounts.firstWhere(
      (a) => a.id == _db.activeAccountId,
      orElse: () => _accounts.first,
    );
    final (start, end) = currentPeriodRange;
    final results = await Future.wait<dynamic>([
      _db.getCategories(),
      _db.getTransactions(start, end),
      _db.getAllTransactions(),
      _db.getMonthlySummary(start, end, carryOver: _carryOver),
      _db.getHistoricalSummary(_historicalMonths),
      _db.getGoals(),
      _db.getSavingsSummary(),
      _db.getRecurring(),
    ]);
    _categories = results[0] as List<CategoryModel>;
    _transactions = results[1] as List<TransactionModel>;
    _allTransactions = results[2] as List<TransactionModel>;
    _summary = results[3] as MonthlySummaryModel;
    _historical = results[4] as List<MonthlyHistoryPoint>;
    _goals = results[5] as List<GoalModel>;
    _savings = results[6] as SavingsSummaryModel;
    _recurring = results[7] as List<RecurringModel>;
    _insights = await _computeInsights(start, end);
    _error = null;
    notifyListeners();
  }

  String _cycleOverrideKey(String accId) => 'uwitku_cycle_override_$accId';

  void _loadCycleOverride(String accId) {
    final raw = _prefs?.getString(_cycleOverrideKey(accId));
    if (raw == null || raw.isEmpty) {
      _cycleOverride = null;
      return;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final s = decoded['start'] as String?;
      final e = decoded['end'] as String?;
      if (s != null && e != null && s.isNotEmpty && e.isNotEmpty) {
        _cycleOverride = SalaryCycleOverride(start: s, end: e);
        return;
      }
    } catch (_) {
      // ignore invalid stored JSON
    }
    _cycleOverride = null;
  }

  Future<void> resetSalaryCycle(SalaryCycleOverride next) async {
    _cycleOverride = next;
    _anchorDate = DateTime.now();
    await _prefs?.setString(
      _cycleOverrideKey(_db.activeAccountId),
      jsonEncode({'start': next.start, 'end': next.end}),
    );
    await refreshAll();
  }

  Future<void> clearSalaryCycleOverride() async {
    _cycleOverride = null;
    await _prefs?.remove(_cycleOverrideKey(_db.activeAccountId));
    await refreshAll();
  }

  Future<InsightsModel> _computeInsights(String start, String end) async {
    final prevAnchor = DateTime(_anchorDate.year, _anchorDate.month - 1, _anchorDate.day.clamp(1, 28));
    final prevRange = computeSalaryPeriod(prevAnchor, _salaryDay);
    final prevSummary = await _db.getMonthlySummary(prevRange.$1, prevRange.$2, carryOver: false);

    final curNet = _summary.totalIncome - _summary.totalExpense;
    final prevNet = prevSummary.totalIncome - prevSummary.totalExpense;
    final prevNetDelta = curNet - prevNet;
    final prevExpenseDelta = _summary.totalExpense - prevSummary.totalExpense;

    final startDt = DateTime.tryParse(start) ?? DateTime.now();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final elapsedDays = today.isBefore(startDt) ? 1 : (today.difference(startDt).inDays + 1).clamp(1, 366);
    final avgDailyExpense = _summary.totalExpense / elapsedDays;
    final remDays = daysLeft;

    double upInc = 0;
    double upExp = 0;
    final todayDay = now.day;
    for (final r in _recurring) {
      if (!r.isActive) continue;
      if (r.dayOfMonth >= todayDay) {
        if (r.type == 'income') {
          upInc += r.amount;
        } else {
          upExp += r.amount;
        }
      }
    }
    final predictedEndBalance = _summary.balance - (avgDailyExpense * remDays) + upInc - upExp;

    // 3-month category average for anomaly detection (>30% above 3m avg)
    final threeMonthsAgo = DateTime(now.year, now.month - 3, 1);
    final histStart = toIsoDate(threeMonthsAgo);
    final cat3mTotals = <String, double>{};
    for (final t in _allTransactions) {
      if (t.type == 'expense' && t.date.compareTo(histStart) >= 0 && t.date.compareTo(start) < 0) {
        cat3mTotals[t.categoryId] = (cat3mTotals[t.categoryId] ?? 0) + t.amount;
      }
    }
    final anomalies = <AnomalyItem>[];
    for (final c in _summary.expenseByCategory) {
      final avg3m = (cat3mTotals[c.id] ?? 0) / 3.0;
      if (avg3m > 0 && c.total > avg3m * 1.3) {
        final pct = (((c.total - avg3m) / avg3m) * 100).round();
        anomalies.add(AnomalyItem(id: c.id, name: c.name, current: c.total, avg3m: avg3m, deltaPercent: pct));
      }
    }

    final recs = <RecommendationItem>[];
    if (_summary.balance < 0) {
      recs.add(const RecommendationItem(
        severity: 'critical',
        title: 'Saldo Periode Defisit',
        detail: 'Pengeluaran melebihi pemasukan pada periode aktif. Tahan pengeluaran non-esensial.',
      ));
    } else if (_summary.totalIncome > 0 && (_summary.totalExpense / _summary.totalIncome) > 0.85) {
      recs.add(const RecommendationItem(
        severity: 'warning',
        title: 'Rasio Pengeluaran Tinggi (>85%)',
        detail: 'Sisihkan target tabungan lebih awal agar sisa saldo akhir siklus tetap positif.',
      ));
    }
    if (anomalies.isNotEmpty) {
      recs.add(RecommendationItem(
        severity: 'warning',
        title: 'Lonjakan di ${anomalies.first.name}',
        detail: 'Naik +${anomalies.first.deltaPercent}% dibanding rata-rata 3 bulan terakhir.',
      ));
    }
    if (recs.isEmpty && _summary.totalIncome > 0) {
      recs.add(const RecommendationItem(
        severity: 'info',
        title: 'Arus Kas Terkendali',
        detail: 'Pola pengeluaran berada dalam batas aman dibanding pemasukan periode ini.',
      ));
    }

    final totalExp = _summary.totalExpense > 0 ? _summary.totalExpense : 1.0;
    final topCategories = _summary.expenseByCategory
        .where((c) => c.total > 0)
        .take(4)
        .map((c) => TopCategoryItem(
              id: c.id,
              name: c.name,
              total: c.total,
              sharePercent: ((c.total / totalExp) * 100).round(),
            ))
        .toList();

    return InsightsModel(
      anomalies: anomalies,
      prevNetDelta: prevNetDelta,
      prevExpenseDelta: prevExpenseDelta,
      predictedEndBalance: predictedEndBalance,
      avgDailyExpense: avgDailyExpense,
      remainingDays: remDays,
      upcomingRecurringIncome: upInc,
      upcomingRecurringExpense: upExp,
      recommendations: recs,
      topCategories: topCategories,
    );
  }

  void setActiveTab(int index) {
    if (_activeTab == index) return;
    _activeTab = index;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await _prefs?.setString('uwitku-theme', _themeMode == ThemeMode.dark ? 'dark' : 'light');
    notifyListeners();
  }

  Future<void> toggleSakura() async {
    _sakuraEnabled = !_sakuraEnabled;
    await _prefs?.setBool('uwitku_sakura', _sakuraEnabled);
    notifyListeners();
  }

  Future<void> toggleHideAmounts() async {
    _hideAmounts = !_hideAmounts;
    await _prefs?.setBool('uwitku_hide_amounts', _hideAmounts);
    notifyListeners();
  }

  Future<void> setPeriodMode(String mode) async {
    _periodMode = mode == 'custom' ? 'custom' : 'salary';
    await _prefs?.setString('uwitku_period_mode', _periodMode);
    await refreshAll();
  }

  Future<void> setSalaryDay(int day) async {
    _salaryDay = day.clamp(1, 31);
    await _prefs?.setInt('uwitku_salary_day', _salaryDay);
    await refreshAll();
  }

  Future<void> setCustomRange(String start, String end) async {
    if (start.compareTo(end) > 0) return;
    _customStart = start;
    _customEnd = end;
    await _prefs?.setString('uwitku_custom_start', start);
    await _prefs?.setString('uwitku_custom_end', end);
    await refreshAll();
  }

  Future<void> setCarryOver(bool val) async {
    _carryOver = val;
    await _prefs?.setBool('uwitku_carry_over', val);
    await refreshAll();
  }

  Future<void> prevPeriod() async {
    _anchorDate = DateTime(_anchorDate.year, _anchorDate.month - 1, _anchorDate.day.clamp(1, 28));
    await refreshAll();
  }

  Future<void> nextPeriod() async {
    _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + 1, _anchorDate.day.clamp(1, 28));
    await refreshAll();
  }

  Future<void> setHistoricalMonths(int months) async {
    _historicalMonths = months == 12 ? 12 : 6;
    _historical = await _db.getHistoricalSummary(_historicalMonths);
    notifyListeners();
  }

  Future<void> selectAccount(String id) async {
    await _db.switchAccount(id);
    await _prefs?.setString('uwitku_active_account_id', id);
    _loadCycleOverride(id);
    await refreshAll();
  }

  Future<void> createAccount(String name, String currency) async {
    final created = await _db.createAccount(name, currency);
    await _db.addActivityLog('Akun dibuat', detail: '${created.name} (${created.currency})');
    await selectAccount(created.id);
  }

  Future<void> updateAccount(String id, {String? name, String? currency}) async {
    final updated = await _db.updateAccount(id, name: name, currency: currency);
    await _db.addActivityLog('Akun diperbarui', detail: '${updated.name} (${updated.currency})');
    await refreshAll();
  }

  Future<void> deleteAccount(String id) async {
    final nextId = await _db.deleteAccount(id);
    await _prefs?.setString('uwitku_active_account_id', nextId);
    _loadCycleOverride(nextId);
    await _db.addActivityLog('Akun dihapus', detail: id);
    await refreshAll();
  }

  Future<void> addTransaction({
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    await _db.addTransaction(
      type: type,
      amount: amount,
      categoryId: categoryId,
      date: date,
      note: note,
    );
    await refreshAll();
  }

  Future<void> updateTransaction({
    required String id,
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    await _db.updateTransaction(
      id: id,
      type: type,
      amount: amount,
      categoryId: categoryId,
      date: date,
      note: note,
    );
    await refreshAll();
  }

  Future<void> deleteTransaction(String id) async {
    await _db.deleteTransaction(id);
    await refreshAll();
  }

  Future<void> createCategory({
    required String name,
    required String type,
    required String color,
    double monthlyBudget = 0,
    String? parentId,
    String budgetPeriod = 'monthly',
    String? budgetStart,
    String? budgetEnd,
    bool rolloverEnabled = false,
  }) async {
    await _db.createCategory(
      name: name,
      type: type,
      color: color,
      monthlyBudget: monthlyBudget,
      parentId: parentId,
      budgetPeriod: budgetPeriod,
      budgetStart: budgetStart,
      budgetEnd: budgetEnd,
      rolloverEnabled: rolloverEnabled,
    );
    await refreshAll();
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    required String type,
    required String color,
    double monthlyBudget = 0,
    String? parentId,
    String budgetPeriod = 'monthly',
    String? budgetStart,
    String? budgetEnd,
    bool rolloverEnabled = false,
  }) async {
    await _db.updateCategory(
      id: id,
      name: name,
      type: type,
      color: color,
      monthlyBudget: monthlyBudget,
      parentId: parentId,
      budgetPeriod: budgetPeriod,
      budgetStart: budgetStart,
      budgetEnd: budgetEnd,
      rolloverEnabled: rolloverEnabled,
    );
    await refreshAll();
  }

  Future<void> deleteCategory(String id) async {
    await _db.deleteCategory(id);
    await refreshAll();
  }

  Future<List<BudgetAuditLogModel>> getBudgetAuditLogs() => _db.getBudgetAuditLogs();

  Future<void> createGoal({
    required String name,
    required double targetAmount,
    double currentAmount = 0,
    String? deadline,
    double autoAmount = 0,
    String autoInterval = 'none',
  }) async {
    await _db.createGoal(
      name: name,
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      deadline: deadline,
      autoAmount: autoAmount,
      autoInterval: autoInterval,
    );
    await refreshAll();
  }

  Future<void> updateGoal({
    required String id,
    required String name,
    required double targetAmount,
    double? currentAmount,
    String? deadline,
    double autoAmount = 0,
    String autoInterval = 'none',
  }) async {
    await _db.updateGoal(
      id: id,
      name: name,
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      deadline: deadline,
      autoAmount: autoAmount,
      autoInterval: autoInterval,
    );
    await refreshAll();
  }

  Future<void> adjustGoalAmount(String id, double delta, {String? note, String? date}) async {
    await _db.adjustGoalAmount(id, delta, note: note, date: date);
    await refreshAll();
  }

  Future<void> runScheduledGoal(GoalModel g) async {
    if (g.autoAmount <= 0) return;
    final rem = (g.targetAmount - g.currentAmount).clamp(0.0, g.autoAmount);
    if (rem <= 0) return;
    await _db.adjustGoalAmount(g.id, rem, note: 'Setoran rutin otomatis', date: todayIso());
    await refreshAll();
  }

  Future<List<GoalSavingModel>> getGoalSavings(String goalId) => _db.getGoalSavings(goalId);

  Future<void> deleteGoal(String id) async {
    await _db.deleteGoal(id);
    await refreshAll();
  }

  Future<void> addSavingsEntry({
    required String type,
    required double amount,
    String? note,
    required String date,
  }) async {
    await _db.addSavingsEntry(type: type, amount: amount, note: note, date: date);
    await refreshAll();
  }

  Future<void> deleteSavingsEntry(String id) async {
    await _db.deleteSavingsEntry(id);
    await refreshAll();
  }

  Future<void> createRecurring({
    required String name,
    required String type,
    required String kind,
    required double amount,
    required String categoryId,
    required int dayOfMonth,
    String billingCycle = 'monthly',
    int totalInstallments = 0,
  }) async {
    await _db.createRecurring(
      name: name,
      type: type,
      kind: kind,
      amount: amount,
      categoryId: categoryId,
      dayOfMonth: dayOfMonth,
      billingCycle: billingCycle,
      totalInstallments: totalInstallments,
    );
    await refreshAll();
  }

  Future<void> updateRecurring({
    required String id,
    required String name,
    required String type,
    required String kind,
    required double amount,
    required String categoryId,
    required int dayOfMonth,
    required bool isActive,
    String billingCycle = 'monthly',
    int totalInstallments = 0,
    int? paidInstallments,
  }) async {
    await _db.updateRecurring(
      id: id,
      name: name,
      type: type,
      kind: kind,
      amount: amount,
      categoryId: categoryId,
      dayOfMonth: dayOfMonth,
      isActive: isActive,
      billingCycle: billingCycle,
      totalInstallments: totalInstallments,
      paidInstallments: paidInstallments,
    );
    await refreshAll();
  }

  Future<void> toggleRecurring(String id, bool isActive) async {
    await _db.toggleRecurring(id, isActive);
    await refreshAll();
  }

  Future<void> recordRecurringNow(RecurringModel r) async {
    await _db.recordRecurringPayment(r, todayIso());
    await refreshAll();
  }

  Future<List<RecurringPaymentModel>> getRecurringPayments(String recurringId) =>
      _db.getRecurringPayments(recurringId);

  Future<void> deleteRecurring(String id) async {
    await _db.deleteRecurring(id);
    await refreshAll();
  }

  String exportTransactionsCsv() {
    final buf = StringBuffer('\uFEFFtanggal,tipe,kategori,catatan,nominal\n');
    for (final t in _transactions) {
      final noteEsc = (t.note ?? '').replaceAll('"', '""');
      final catEsc = t.categoryName.replaceAll('"', '""');
      buf.writeln('${t.date},${t.type},"$catEsc","$noteEsc",${t.amount.round()}');
    }
    return buf.toString();
  }

  String generateCsvTemplate() {
    final d = todayIso();
    return '\uFEFFtanggal,tipe,kategori,catatan,nominal\n$d,expense,Belanja,Contoh belanja,50000\n$d,income,Gaji,Contoh gaji,5000000\n';
  }

  List<({String date, String type, String catName, String note, double amount})> _parseValidCsvRows(String csvText) {
    final cleaned = csvText.replaceFirst('\uFEFF', '');
    final lines = cleaned
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final rows = <({String date, String type, String catName, String note, double amount})>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (i == 0 && line.toLowerCase().startsWith('tanggal')) continue;
      final parts = _parseCsvLine(line);
      if (parts.length < 5) continue;
      final date = parts[0].trim();
      final rawType = parts[1].trim().toLowerCase();
      final type = (rawType == 'income' || rawType == 'pemasukan') ? 'income' : 'expense';
      final catName = parts[2].trim().toLowerCase();
      final note = parts[3].trim();
      final amount = double.tryParse(parts[4].replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
      if (DateTime.tryParse(date) != null && amount > 0) {
        rows.add((date: date, type: type, catName: catName, note: note, amount: amount));
      }
    }
    return rows;
  }

  int countValidCsvRows(String csvText) => _parseValidCsvRows(csvText).length;

  String exportReportCsv() {
    final (pStart, pEnd) = currentPeriodRange;
    final buf = StringBuffer('\uFEFFRINGKASAN PERIODE\n');
    buf.writeln('Periode,${formatShortDate(pStart)} - ${formatShortDate(pEnd)}');
    buf.writeln('Total Pemasukan,${_summary.totalIncome.round()}');
    buf.writeln('Total Pengeluaran,${_summary.totalExpense.round()}');
    buf.writeln('Arus Kas Bersih,${(_summary.totalIncome - _summary.totalExpense).round()}');
    buf.writeln('');
    buf.writeln('KATEGORI PENGELUARAN');
    buf.writeln('Kategori,Total');
    for (final c in _summary.expenseByCategory.where((e) => e.total > 0)) {
      final catEsc = c.name.replaceAll('"', '""');
      buf.writeln('"$catEsc",${c.total.round()}');
    }
    buf.writeln('');
    buf.writeln('DAFTAR TRANSAKSI');
    buf.writeln('Tanggal,Tipe,Kategori,Catatan,Nominal');
    for (final t in _transactions) {
      final catEsc = t.categoryName.replaceAll('"', '""');
      final noteEsc = (t.note ?? '').replaceAll('"', '""');
      buf.writeln('${t.date},${t.type},"$catEsc","$noteEsc",${t.amount.round()}');
    }
    return buf.toString();
  }

  Future<int> importTransactionsCsv(String csvText) async {
    final rows = _parseValidCsvRows(csvText);
    var imported = 0;
    for (final row in rows) {
      final typeCats = _categories.where((c) => c.type == row.type).toList();
      if (typeCats.isEmpty) continue;
      final match = typeCats.where((c) => c.name.toLowerCase() == row.catName).firstOrNull ?? typeCats.first;
      await _db.addTransaction(
        type: row.type,
        amount: row.amount,
        categoryId: match.id,
        date: row.date,
        note: row.note.isEmpty ? null : row.note,
      );
      imported++;
    }
    if (imported > 0) {
      await _db.addActivityLog('Impor CSV', detail: '$imported transaksi diimpor');
      await refreshAll();
    }
    return imported;
  }

  List<String> _parseCsvLine(String line) {
    final out = <String>[];
    final cur = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          cur.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        out.add(cur.toString());
        cur.clear();
      } else {
        cur.write(ch);
      }
    }
    out.add(cur.toString());
    return out;
  }

  Future<String> exportAccountJson() async {
    final out = await _db.exportAccountJson();
    await _db.addActivityLog('Ekspor Backup JSON');
    return out;
  }

  Future<void> importAccountJson(String jsonStr) async {
    await _db.importAccountJson(jsonStr);
    await _db.addActivityLog('Pulihkan Backup JSON');
    await refreshAll();
  }

  Future<String> exportEncryptedBackup(String passphrase) async {
    if (passphrase.length < 6) throw ArgumentError('Passphrase minimal 6 karakter');
    final plain = await _db.exportAccountJson();
    final keyBytes = utf8.encode(passphrase);
    final plainBytes = utf8.encode(plain);
    final cipher = <int>[for (var i = 0; i < plainBytes.length; i++) plainBytes[i] ^ keyBytes[i % keyBytes.length]];
    final checksum = _fnv1a32(plainBytes);
    final envelope = jsonEncode({
      'format': 'uwitku_enc_v1',
      'checksum': checksum,
      'payload': base64Encode(cipher),
    });
    await _db.addActivityLog('Backup terenkripsi dibuat');
    return envelope;
  }

  Future<void> restoreEncryptedBackup(String content, String passphrase) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) throw ArgumentError('Isi backup kosong');
    final decoded = jsonDecode(trimmed) as Map<String, dynamic>;
    if (decoded['format'] == 'uwitku_enc_v1') {
      if (passphrase.isEmpty) throw ArgumentError('Passphrase wajib diisi');
      final cipher = base64Decode(decoded['payload'] as String);
      final keyBytes = utf8.encode(passphrase);
      final plainBytes = <int>[for (var i = 0; i < cipher.length; i++) cipher[i] ^ keyBytes[i % keyBytes.length]];
      if (_fnv1a32(plainBytes) != decoded['checksum']) {
        throw ArgumentError('Passphrase salah atau file backup rusak');
      }
      await _db.importAccountJson(utf8.decode(plainBytes));
      await _db.addActivityLog('Pulihkan backup terenkripsi');
      await refreshAll();
      return;
    }
    await _db.importAccountJson(trimmed);
    await _db.addActivityLog('Pulihkan backup JSON');
    await refreshAll();
  }

  int _fnv1a32(List<int> bytes) {
    var hash = 0x811c9dc5;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  Future<List<ActivityLogModel>> getActivityLogs() => _db.getActivityLogs();

  Future<void> addActivityLog(String action, {String? detail}) => _db.addActivityLog(action, detail: detail);

  Future<void> setPin(String pin) async {
    _pinCode = pin;
    await _prefs?.setString('uwitku_pin_code', pin);
    await _db.addActivityLog('PIN keamanan diperbarui');
    notifyListeners();
  }

  Future<void> disablePin() async {
    _pinCode = null;
    _locked = false;
    _biometricEnabled = false;
    await _prefs?.remove('uwitku_pin_code');
    await _prefs?.setBool('uwitku_biometric_enabled', false);
    await _db.addActivityLog('PIN keamanan dinonaktifkan');
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool val) async {
    _biometricEnabled = val && pinEnabled;
    await _prefs?.setBool('uwitku_biometric_enabled', _biometricEnabled);
    await _db.addActivityLog(_biometricEnabled ? 'Biometrik diaktifkan' : 'Biometrik dinonaktifkan');
    notifyListeners();
  }

  bool unlockWithPin(String attempt) {
    if (_pinCode == attempt) {
      _locked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockNow() {
    if (pinEnabled) {
      _locked = true;
      notifyListeners();
    }
  }
}
