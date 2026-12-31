import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/finance_models.dart';
import '../utils/formatters.dart';
import 'storage_interface.dart';

FinanceStorage createFinanceStorage() => WebFinanceStorage();

class WebFinanceStorage implements FinanceStorage {
  static const _accountsKey = 'uwitku_web_accounts';
  static const _uuid = Uuid();

  late SharedPreferences _prefs;
  String _activeAccountId = FinanceStorage.defaultAccountId;
  List<AccountModel> _accounts = [];
  Map<String, dynamic> _data = {};

  @override
  String get activeAccountId => _activeAccountId;

  String _dataKey(String accountId) => 'uwitku_web_data_$accountId';

  Map<String, dynamic> _emptyAccountData() => {
        'categories': <Map<String, dynamic>>[
          for (final c in defaultCategorySeeds)
            <String, dynamic>{
              'id': c.$1,
              'name': c.$2,
              'type': c.$3,
              'icon': c.$4,
              'color': c.$5,
              'monthly_budget': 0.0,
            },
        ],
        'transactions': <Map<String, dynamic>>[],
        'goals': <Map<String, dynamic>>[],
        'goal_savings': <Map<String, dynamic>>[],
        'savings_entries': <Map<String, dynamic>>[],
        'recurring': <Map<String, dynamic>>[],
        'recurring_payments': <Map<String, dynamic>>[],
        'budget_audit_logs': <Map<String, dynamic>>[],
        'activity_logs': <Map<String, dynamic>>[],
      };

  Future<void> _saveAccounts() async {
    final encoded = jsonEncode([
      for (final a in _accounts)
        {'id': a.id, 'name': a.name, 'currency': a.currency, 'created_at': a.createdAt},
    ]);
    await _prefs.setString(_accountsKey, encoded);
  }

  Future<void> _saveData() async {
    await _prefs.setString(_dataKey(_activeAccountId), jsonEncode(_data));
  }

  void _loadAccountData(String accountId) {
    final raw = _prefs.getString(_dataKey(accountId));
    if (raw == null || raw.isEmpty) {
      _data = _emptyAccountData();
    } else {
      _data = jsonDecode(raw) as Map<String, dynamic>;
      _data['categories'] ??= _emptyAccountData()['categories'];
      _data['transactions'] ??= <dynamic>[];
      _data['goals'] ??= <dynamic>[];
      _data['goal_savings'] ??= <dynamic>[];
      _data['savings_entries'] ??= <dynamic>[];
      _data['recurring'] ??= <dynamic>[];
      _data['recurring_payments'] ??= <dynamic>[];
      _data['budget_audit_logs'] ??= <dynamic>[];
      _data['activity_logs'] ??= <dynamic>[];
    }
  }

  @override
  Future<void> init([String? initialAccountId]) async {
    _prefs = await SharedPreferences.getInstance();
    final rawAcc = _prefs.getString(_accountsKey);
    if (rawAcc == null || rawAcc.isEmpty) {
      _accounts = [
        AccountModel(
          id: FinanceStorage.defaultAccountId,
          name: 'Akun Utama',
          currency: 'IDR',
          createdAt: DateTime.now().toIso8601String(),
        ),
      ];
      await _saveAccounts();
    } else {
      final list = jsonDecode(rawAcc) as List<dynamic>;
      _accounts = list.map((e) => AccountModel.fromMap(Map<String, Object?>.from(e as Map))).toList();
    }

    final targetId = (initialAccountId != null && initialAccountId.trim().isNotEmpty)
        ? initialAccountId.trim()
        : await getDefaultAccountId();
    final exists = _accounts.any((a) => a.id == targetId);
    await switchAccount(exists ? targetId : await getDefaultAccountId());
  }

  @override
  Future<List<AccountModel>> listAccounts() async => List.unmodifiable(_accounts);

  @override
  Future<AccountModel?> getAccountById(String id) async {
    for (final a in _accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<String> getDefaultAccountId() async {
    final def = await getAccountById(FinanceStorage.defaultAccountId);
    if (def != null) return def.id;
    return _accounts.isNotEmpty ? _accounts.first.id : FinanceStorage.defaultAccountId;
  }

  @override
  Future<AccountModel> switchAccount(String accountId) async {
    final acc = await getAccountById(accountId);
    if (acc == null) throw StateError('Akun tidak ditemukan');
    _activeAccountId = accountId;
    _loadAccountData(accountId);
    await _saveData();
    return acc;
  }

  @override
  Future<AccountModel> createAccount(String name, String currency) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError('Nama akun wajib diisi');
    if (_accounts.any((a) => a.name.toLowerCase() == clean.toLowerCase())) {
      throw ArgumentError('Nama akun sudah digunakan');
    }
    final acc = AccountModel(
      id: 'acc_${_uuid.v4()}',
      name: clean,
      currency: currency,
      createdAt: DateTime.now().toIso8601String(),
    );
    _accounts = [..._accounts, acc];
    await _saveAccounts();
    await _prefs.setString(_dataKey(acc.id), jsonEncode(_emptyAccountData()));
    return acc;
  }

  @override
  Future<AccountModel> updateAccount(String id, {String? name, String? currency}) async {
    final idx = _accounts.indexWhere((a) => a.id == id);
    if (idx < 0) throw StateError('Akun tidak ditemukan');
    final cur = _accounts[idx];
    final cleanName = name != null ? name.trim() : cur.name;
    if (cleanName.isEmpty) throw ArgumentError('Nama akun wajib diisi');
    if (_accounts.any((a) => a.id != id && a.name.toLowerCase() == cleanName.toLowerCase())) {
      throw ArgumentError('Nama akun sudah digunakan');
    }
    final updated = AccountModel(
      id: cur.id,
      name: cleanName,
      currency: currency ?? cur.currency,
      createdAt: cur.createdAt,
    );
    _accounts = [..._accounts]..[idx] = updated;
    await _saveAccounts();
    return updated;
  }

  @override
  Future<String> deleteAccount(String id) async {
    if (_accounts.length <= 1) throw StateError('Minimal harus ada 1 akun aktif');
    _accounts = _accounts.where((a) => a.id != id).toList();
    await _saveAccounts();
    await _prefs.remove(_dataKey(id));
    final nextId = await getDefaultAccountId();
    await switchAccount(nextId);
    return nextId;
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final raw = (_data['categories'] as List<dynamic>?) ?? [];
    final list = raw.map((e) => CategoryModel.fromMap(Map<String, Object?>.from(e as Map))).toList();
    list.sort((a, b) {
      final t = a.type.compareTo(b.type);
      return t != 0 ? t : a.name.compareTo(b.name);
    });
    return list;
  }

  @override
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
    (_data['categories'] as List<dynamic>).add({
      'id': 'cat_${_uuid.v4()}',
      'name': name.trim(),
      'type': type,
      'icon': 'MoreHoriz',
      'color': color,
      'monthly_budget': monthlyBudget,
      'parent_id': (parentId != null && parentId.isNotEmpty) ? parentId : null,
      'budget_period': budgetPeriod,
      'budget_start': budgetStart,
      'budget_end': budgetEnd,
      'rollover_enabled': rolloverEnabled ? 1 : 0,
    });
    await _saveData();
  }

  @override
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
    final cats = (_data['categories'] as List<dynamic>);
    for (var i = 0; i < cats.length; i++) {
      final m = Map<String, dynamic>.from(cats[i] as Map);
      if (m['id'] == id) {
        final oldBudget = ((m['monthly_budget'] as num?) ?? 0).toDouble();
        if (oldBudget != monthlyBudget) {
          (_data['budget_audit_logs'] as List<dynamic>).insert(0, {
            'id': 'bal_${_uuid.v4()}',
            'category_id': id,
            'old_budget': oldBudget,
            'new_budget': monthlyBudget,
            'changed_at': DateTime.now().toIso8601String(),
          });
        }
        m['name'] = name.trim();
        m['type'] = type;
        m['color'] = color;
        m['monthly_budget'] = monthlyBudget;
        m['parent_id'] = (parentId != null && parentId.isNotEmpty) ? parentId : null;
        m['budget_period'] = budgetPeriod;
        m['budget_start'] = budgetStart;
        m['budget_end'] = budgetEnd;
        m['rollover_enabled'] = rolloverEnabled ? 1 : 0;
        cats[i] = m;
        break;
      }
    }
    await _saveData();
  }

  @override
  Future<List<BudgetAuditLogModel>> getBudgetAuditLogs() async {
    final cats = {for (final c in await getCategories()) c.id: c};
    final raw = (_data['budget_audit_logs'] as List<dynamic>?) ?? [];
    return raw.map((e) {
      final m = Map<String, Object?>.from(e as Map);
      m['categoryName'] = cats[m['category_id']]?.name ?? 'Kategori';
      return BudgetAuditLogModel.fromMap(m);
    }).toList();
  }

  @override
  Future<void> deleteCategory(String id) async {
    final cats = (_data['categories'] as List<dynamic>);
    final target = cats.cast<Map>().where((c) => c['id'] == id).firstOrNull;
    if (target == null) return;
    final targetType = target['type'];
    final fallback = cats.cast<Map>().where((c) => c['id'] != id && c['type'] == targetType).firstOrNull ??
        cats.cast<Map>().where((c) => c['id'] != id).firstOrNull;
    if (fallback == null) {
      throw StateError('Minimal harus ada 1 kategori tersisa');
    }
    final fbId = fallback['id'];
    for (final t in (_data['transactions'] as List<dynamic>)) {
      final m = t as Map;
      if (m['category_id'] == id) m['category_id'] = fbId;
    }
    for (final r in (_data['recurring'] as List<dynamic>)) {
      final m = r as Map;
      if (m['category_id'] == id) m['category_id'] = fbId;
    }
    for (final c in cats) {
      final m = c as Map;
      if (m['parent_id'] == id) m['parent_id'] = null;
    }
    cats.removeWhere((c) => (c as Map)['id'] == id);
    await _saveData();
  }

  @override
  Future<List<TransactionModel>> getTransactions(String startDate, String endDate) async {
    final cats = {for (final c in await getCategories()) c.id: c};
    final raw = (_data['transactions'] as List<dynamic>?) ?? [];
    final list = <TransactionModel>[];
    for (final item in raw) {
      final map = Map<String, Object?>.from(item as Map);
      final date = map['date'] as String;
      if (date.compareTo(startDate) < 0 || date.compareTo(endDate) > 0) continue;
      final cat = cats[map['category_id']];
      map['categoryName'] = cat?.name ?? 'Lainnya';
      map['categoryColor'] = cat?.color ?? '#F49BB2';
      list.add(TransactionModel.fromMap(map));
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<List<TransactionModel>> getAllTransactions() async {
    final cats = {for (final c in await getCategories()) c.id: c};
    final raw = (_data['transactions'] as List<dynamic>?) ?? [];
    final list = <TransactionModel>[];
    for (final item in raw) {
      final map = Map<String, Object?>.from(item as Map);
      final cat = cats[map['category_id']];
      map['categoryName'] = cat?.name ?? 'Lainnya';
      map['categoryColor'] = cat?.color ?? '#F49BB2';
      list.add(TransactionModel.fromMap(map));
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<void> _syncAutoSavingsEntry({
    required String txId,
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
    required String createdAt,
  }) async {
    if (type != 'expense') return;
    final cats = await getCategories();
    final match = cats.where((c) => c.id == categoryId).firstOrNull;
    if (match != null && (match.id == 'exp-savings' || match.name.toLowerCase() == 'tabungan')) {
      (_data['savings_entries'] as List<dynamic>).insert(0, {
        'id': 'sav_${_uuid.v4()}',
        'amount': amount,
        'entry_type': 'deposit',
        'date': date,
        'note': note,
        'transaction_id': txId,
        'created_at': createdAt,
      });
    }
  }

  @override
  Future<void> addTransaction({
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    final id = 'tx_${_uuid.v4()}';
    final now = DateTime.now().toIso8601String();
    final cleanNote = note?.trim().isEmpty == true ? null : note?.trim();
    final txList = (_data['transactions'] as List<dynamic>);
    txList.insert(0, {
      'id': id,
      'type': type,
      'amount': amount,
      'category_id': categoryId,
      'wallet_id': 'wallet_main',
      'date': date,
      'note': cleanNote,
      'created_at': now,
    });
    await _syncAutoSavingsEntry(
      txId: id,
      type: type,
      amount: amount,
      categoryId: categoryId,
      date: date,
      note: cleanNote,
      createdAt: now,
    );
    await _saveData();
  }

  @override
  Future<void> updateTransaction({
    required String id,
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    final cleanNote = note?.trim().isEmpty == true ? null : note?.trim();
    final txList = (_data['transactions'] as List<dynamic>);
    for (var i = 0; i < txList.length; i++) {
      final m = Map<String, Object?>.from(txList[i] as Map);
      if (m['id'] == id) {
        m['type'] = type;
        m['amount'] = amount;
        m['category_id'] = categoryId;
        m['date'] = date;
        m['note'] = cleanNote;
        txList[i] = m;
        break;
      }
    }
    (_data['savings_entries'] as List<dynamic>).removeWhere((e) => (e as Map)['transaction_id'] == id);
    await _syncAutoSavingsEntry(
      txId: id,
      type: type,
      amount: amount,
      categoryId: categoryId,
      date: date,
      note: cleanNote,
      createdAt: DateTime.now().toIso8601String(),
    );
    await _saveData();
  }

  @override
  Future<void> deleteTransaction(String id) async {
    (_data['transactions'] as List<dynamic>).removeWhere((e) => (e as Map)['id'] == id);
    (_data['savings_entries'] as List<dynamic>).removeWhere((e) => (e as Map)['transaction_id'] == id);
    await _saveData();
  }

  @override
  Future<MonthlySummaryModel> getMonthlySummary(String startDate, String endDate, {bool carryOver = false}) async {
    final rawTx = (_data['transactions'] as List<dynamic>?) ?? [];
    double totalIncome = 0;
    double totalExpense = 0;
    double openingBalance = 0;
    final catTotals = <String, double>{};

    for (final item in rawTx) {
      final m = item as Map;
      final date = m['date'] as String;
      final type = m['type'] as String;
      final amount = ((m['amount'] as num?) ?? 0).toDouble();
      final catId = m['category_id'] as String;
      if (date.compareTo(startDate) < 0) {
        openingBalance += type == 'income' ? amount : -amount;
      } else if (date.compareTo(endDate) <= 0) {
        if (type == 'income') {
          totalIncome += amount;
        } else {
          totalExpense += amount;
        }
        catTotals[catId] = (catTotals[catId] ?? 0) + amount;
      }
    }

    final cats = await getCategories();
    final expenseByCat = <CategorySummaryModel>[];
    final incomeByCat = <CategorySummaryModel>[];
    for (final c in cats) {
      final item = CategorySummaryModel(
        id: c.id,
        name: c.name,
        color: c.color,
        total: catTotals[c.id] ?? 0,
        monthlyBudget: c.monthlyBudget,
      );
      if (c.type == 'expense') {
        expenseByCat.add(item);
      } else {
        incomeByCat.add(item);
      }
    }
    expenseByCat.sort((a, b) => b.total.compareTo(a.total));
    incomeByCat.sort((a, b) => b.total.compareTo(a.total));

    final periodNet = totalIncome - totalExpense;
    final currentBalance = openingBalance + periodNet;
    return MonthlySummaryModel(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      openingBalance: openingBalance,
      currentBalance: currentBalance,
      balance: carryOver ? currentBalance : periodNet,
      expenseByCategory: expenseByCat,
      incomeByCategory: incomeByCat,
    );
  }

  @override
  Future<List<MonthlyHistoryPoint>> getHistoricalSummary(int months) async {
    final now = DateTime.now();
    final startMonth = DateTime(now.year, now.month - months + 1, 1);
    final startStr = toIsoDate(startMonth);
    final rawTx = (_data['transactions'] as List<dynamic>?) ?? [];
    var running = 0.0;
    final byYm = <String, (double, double)>{};

    for (final item in rawTx) {
      final m = item as Map;
      final date = (m['date'] as String?) ?? '';
      final type = m['type'] as String;
      final amt = ((m['amount'] as num?) ?? 0).toDouble();
      if (date.compareTo(startStr) < 0) {
        running += type == 'income' ? amt : -amt;
      } else if (date.length >= 7) {
        final ym = date.substring(0, 7);
        final prev = byYm[ym] ?? (0.0, 0.0);
        byYm[ym] = type == 'income' ? (prev.$1 + amt, prev.$2) : (prev.$1, prev.$2 + amt);
      }
    }

    final result = <MonthlyHistoryPoint>[];
    for (var i = 0; i < months; i++) {
      final d = DateTime(startMonth.year, startMonth.month + i, 1);
      final ym = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
      final pair = byYm[ym] ?? (0.0, 0.0);
      final net = pair.$1 - pair.$2;
      running += net;
      result.add(MonthlyHistoryPoint(
        ym: ym,
        label: formatMonthShort(ym),
        income: pair.$1,
        expense: pair.$2,
        net: net,
        endingBalance: running,
      ));
    }
    return result;
  }

  @override
  Future<List<GoalModel>> getGoals() async {
    final raw = (_data['goals'] as List<dynamic>?) ?? [];
    return raw.map((e) => GoalModel.fromMap(Map<String, Object?>.from(e as Map))).toList();
  }

  @override
  Future<void> createGoal({
    required String name,
    required double targetAmount,
    double currentAmount = 0,
    String? deadline,
    double autoAmount = 0,
    String autoInterval = 'none',
  }) async {
    (_data['goals'] as List<dynamic>).insert(0, {
      'id': 'goal_${_uuid.v4()}',
      'name': name.trim(),
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'deadline': deadline?.trim().isEmpty == true ? null : deadline?.trim(),
      'auto_amount': autoAmount,
      'auto_interval': autoInterval,
      'created_at': DateTime.now().toIso8601String(),
    });
    await _saveData();
  }

  @override
  Future<void> updateGoal({
    required String id,
    required String name,
    required double targetAmount,
    double? currentAmount,
    String? deadline,
    double autoAmount = 0,
    String autoInterval = 'none',
  }) async {
    final goals = (_data['goals'] as List<dynamic>);
    for (var i = 0; i < goals.length; i++) {
      final m = Map<String, Object?>.from(goals[i] as Map);
      if (m['id'] == id) {
        m['name'] = name.trim();
        m['target_amount'] = targetAmount;
        if (currentAmount != null) m['current_amount'] = currentAmount;
        m['deadline'] = deadline?.trim().isEmpty == true ? null : deadline?.trim();
        m['auto_amount'] = autoAmount;
        m['auto_interval'] = autoInterval;
        goals[i] = m;
        break;
      }
    }
    await _saveData();
  }

  @override
  Future<void> adjustGoalAmount(String id, double delta, {String? note, String? date}) async {
    final goals = (_data['goals'] as List<dynamic>);
    for (var i = 0; i < goals.length; i++) {
      final m = Map<String, Object?>.from(goals[i] as Map);
      if (m['id'] == id) {
        final cur = ((m['current_amount'] as num?) ?? 0).toDouble();
        m['current_amount'] = (cur + delta) < 0 ? 0.0 : cur + delta;
        goals[i] = m;
        break;
      }
    }
    if (delta != 0) {
      (_data['goal_savings'] as List<dynamic>).insert(0, {
        'id': 'gsav_${_uuid.v4()}',
        'goal_id': id,
        'amount': delta.abs(),
        'date': date ?? todayIso(),
        'entry_type': delta < 0 ? 'withdrawal' : 'deposit',
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
    }
    await _saveData();
  }

  @override
  Future<List<GoalSavingModel>> getGoalSavings(String goalId) async {
    final raw = (_data['goal_savings'] as List<dynamic>?) ?? [];
    return raw
        .where((e) => (e as Map)['goal_id'] == goalId)
        .map((e) => GoalSavingModel.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> deleteGoal(String id) async {
    (_data['goals'] as List<dynamic>).removeWhere((e) => (e as Map)['id'] == id);
    (_data['goal_savings'] as List<dynamic>).removeWhere((e) => (e as Map)['goal_id'] == id);
    await _saveData();
  }

  @override
  Future<SavingsSummaryModel> getSavingsSummary() async {
    final raw = (_data['savings_entries'] as List<dynamic>?) ?? [];
    double dep = 0;
    double wd = 0;
    final entries = <SavingsEntryModel>[];
    for (final item in raw) {
      final m = Map<String, Object?>.from(item as Map);
      final amt = ((m['amount'] as num?) ?? 0).toDouble();
      if (m['entry_type'] == 'withdrawal') {
        wd += amt;
      } else {
        dep += amt;
      }
      entries.add(SavingsEntryModel.fromMap(m));
    }
    return SavingsSummaryModel(
      balance: dep - wd,
      totalDeposited: dep,
      totalWithdrawn: wd,
      entries: entries.take(30).toList(),
    );
  }

  @override
  Future<void> addSavingsEntry({
    required String type,
    required double amount,
    String? note,
    required String date,
  }) async {
    (_data['savings_entries'] as List<dynamic>).insert(0, {
      'id': 'sav_${_uuid.v4()}',
      'amount': amount,
      'entry_type': type == 'withdrawal' ? 'withdrawal' : 'deposit',
      'date': date,
      'note': note?.trim().isEmpty == true ? null : note?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
    await _saveData();
  }

  @override
  Future<void> deleteSavingsEntry(String id) async {
    (_data['savings_entries'] as List<dynamic>).removeWhere((e) => (e as Map)['id'] == id);
    await _saveData();
  }

  @override
  Future<List<RecurringModel>> getRecurring() async {
    final cats = {for (final c in await getCategories()) c.id: c};
    final raw = (_data['recurring'] as List<dynamic>?) ?? [];
    final list = raw.map((e) {
      final m = Map<String, Object?>.from(e as Map);
      m['categoryName'] = cats[m['category_id']]?.name ?? 'Lainnya';
      return RecurringModel.fromMap(m);
    }).toList();
    list.sort((a, b) => a.dayOfMonth.compareTo(b.dayOfMonth));
    return list;
  }

  @override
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
    (_data['recurring'] as List<dynamic>).add({
      'id': 'rec_${_uuid.v4()}',
      'name': name.trim(),
      'type': type,
      'kind': kind,
      'amount': amount,
      'category_id': categoryId,
      'day_of_month': dayOfMonth.clamp(1, 31),
      'is_active': 1,
      'billing_cycle': billingCycle,
      'total_installments': kind == 'installment' ? totalInstallments : 0,
      'paid_installments': 0,
      'last_paid_date': null,
      'created_at': DateTime.now().toIso8601String(),
    });
    await _saveData();
  }

  @override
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
    final rec = (_data['recurring'] as List<dynamic>);
    for (var i = 0; i < rec.length; i++) {
      final m = Map<String, Object?>.from(rec[i] as Map);
      if (m['id'] == id) {
        m['name'] = name.trim();
        m['type'] = type;
        m['kind'] = kind;
        m['amount'] = amount;
        m['category_id'] = categoryId;
        m['day_of_month'] = dayOfMonth.clamp(1, 31);
        m['is_active'] = isActive ? 1 : 0;
        m['billing_cycle'] = billingCycle;
        m['total_installments'] = kind == 'installment' ? totalInstallments : 0;
        if (paidInstallments != null) m['paid_installments'] = paidInstallments;
        rec[i] = m;
        break;
      }
    }
    await _saveData();
  }

  @override
  Future<void> toggleRecurring(String id, bool isActive) async {
    final rec = (_data['recurring'] as List<dynamic>);
    for (var i = 0; i < rec.length; i++) {
      final m = Map<String, Object?>.from(rec[i] as Map);
      if (m['id'] == id) {
        m['is_active'] = isActive ? 1 : 0;
        rec[i] = m;
        break;
      }
    }
    await _saveData();
  }

  @override
  Future<void> recordRecurringPayment(RecurringModel r, String date) async {
    final txId = 'tx_${_uuid.v4()}';
    final now = DateTime.now().toIso8601String();
    (_data['transactions'] as List<dynamic>).insert(0, {
      'id': txId,
      'type': r.type,
      'amount': r.amount,
      'category_id': r.categoryId,
      'wallet_id': 'wallet_main',
      'date': date,
      'note': r.name,
      'created_at': now,
    });
    (_data['recurring_payments'] as List<dynamic>).insert(0, {
      'id': 'rpay_${_uuid.v4()}',
      'recurring_id': r.id,
      'transaction_id': txId,
      'amount': r.amount,
      'paid_date': date,
      'created_at': now,
    });
    final rec = (_data['recurring'] as List<dynamic>);
    for (var i = 0; i < rec.length; i++) {
      final m = Map<String, Object?>.from(rec[i] as Map);
      if (m['id'] == r.id) {
        m['last_paid_date'] = date;
        if (m['kind'] == 'installment') {
          final paid = ((m['paid_installments'] as num?) ?? 0).toInt();
          final tot = ((m['total_installments'] as num?) ?? 0).toInt();
          if (tot == 0 || paid < tot) {
            m['paid_installments'] = paid + 1;
          }
        }
        rec[i] = m;
        break;
      }
    }
    await _saveData();
  }

  @override
  Future<List<RecurringPaymentModel>> getRecurringPayments(String recurringId) async {
    final raw = (_data['recurring_payments'] as List<dynamic>?) ?? [];
    return raw
        .where((e) => (e as Map)['recurring_id'] == recurringId)
        .map((e) => RecurringPaymentModel.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> deleteRecurring(String id) async {
    (_data['recurring'] as List<dynamic>).removeWhere((e) => (e as Map)['id'] == id);
    (_data['recurring_payments'] as List<dynamic>).removeWhere((e) => (e as Map)['recurring_id'] == id);
    await _saveData();
  }

  @override
  Future<List<ActivityLogModel>> getActivityLogs() async {
    final raw = (_data['activity_logs'] as List<dynamic>?) ?? [];
    return raw
        .map((e) => ActivityLogModel.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> addActivityLog(String action, {String? detail}) async {
    (_data['activity_logs'] as List<dynamic>).insert(0, {
      'id': 'act_${_uuid.v4()}',
      'action': action,
      'detail': detail,
      'created_at': DateTime.now().toIso8601String(),
    });
    final logs = _data['activity_logs'] as List<dynamic>;
    if (logs.length > 100) {
      logs.removeRange(100, logs.length);
    }
    await _saveData();
  }

  @override
  Future<String> exportAccountJson() async {
    final payload = {
      'version': 1,
      'accountId': _activeAccountId,
      'exportedAt': DateTime.now().toIso8601String(),
      ..._data,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  @override
  Future<void> importAccountJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    _data = {
      'categories': List<dynamic>.from((decoded['categories'] as List<dynamic>?) ?? []),
      'transactions': List<dynamic>.from((decoded['transactions'] as List<dynamic>?) ?? []),
      'goals': List<dynamic>.from((decoded['goals'] as List<dynamic>?) ?? []),
      'goal_savings': List<dynamic>.from((decoded['goal_savings'] as List<dynamic>?) ?? []),
      'savings_entries': List<dynamic>.from((decoded['savings_entries'] as List<dynamic>?) ?? []),
      'recurring': List<dynamic>.from((decoded['recurring'] as List<dynamic>?) ?? []),
      'recurring_payments': List<dynamic>.from((decoded['recurring_payments'] as List<dynamic>?) ?? []),
      'budget_audit_logs': List<dynamic>.from((decoded['budget_audit_logs'] as List<dynamic>?) ?? []),
      'activity_logs': List<dynamic>.from((decoded['activity_logs'] as List<dynamic>?) ?? []),
    };
    await _saveData();
  }
}
