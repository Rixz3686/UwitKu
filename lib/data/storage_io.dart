import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/finance_models.dart';
import '../utils/formatters.dart';
import 'storage_interface.dart';

FinanceStorage createFinanceStorage() => SqfliteStorage();

class SqfliteStorage implements FinanceStorage {
  static final RegExp _validAccountId = RegExp(r'^[a-zA-Z0-9_-]{1,64}$');
  static const _uuid = Uuid();

  Database? _rootDb;
  final Map<String, Database> _accountDbs = {};
  late Database _currentDb;
  String _activeAccountId = FinanceStorage.defaultAccountId;

  @override
  String get activeAccountId => _activeAccountId;

  @override
  Future<void> init([String? initialAccountId]) async {
    if (_rootDb == null) {
      final dir = await getApplicationDocumentsDirectory();
      final dbPath = p.join(dir.path, 'uwitku.db');
      _rootDb = await openDatabase(
        dbPath,
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
          await db.rawQuery('PRAGMA journal_mode = WAL;');
          await db.execute('PRAGMA synchronous = NORMAL;');
        },
        onOpen: (db) async {
          await _applyFinancialSchemaAndSeed(db);
          await _applyGlobalSchemaAndSeed(db);
        },
      );
      _currentDb = _rootDb!;
    }

    final targetId = (initialAccountId != null && initialAccountId.trim().isNotEmpty)
        ? initialAccountId.trim()
        : await getDefaultAccountId();
    final acc = await getAccountById(targetId);
    if (acc != null) {
      await switchAccount(acc.id);
    } else {
      await switchAccount(await getDefaultAccountId());
    }
  }

  Future<void> _applyGlobalSchemaAndSeed(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_security (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        pin_hash TEXT,
        pin_salt TEXT,
        pin_enabled INTEGER NOT NULL DEFAULT 0 CHECK (pin_enabled IN (0, 1)),
        biometric_enabled INTEGER NOT NULL DEFAULT 0 CHECK (biometric_enabled IN (0, 1)),
        webauthn_cred_id TEXT,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE CHECK (length(name) <= 60),
        currency TEXT NOT NULL DEFAULT 'IDR' CHECK (currency IN ('IDR', 'JPY')),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');
    await db.execute('INSERT OR IGNORE INTO app_security (id, pin_enabled, biometric_enabled) VALUES (1, 0, 0)');
    final countRow = await db.rawQuery('SELECT COUNT(*) as count FROM app_accounts');
    final count = (countRow.first['count'] as num?)?.toInt() ?? 0;
    if (count == 0) {
      await db.insert('app_accounts', {
        'id': FinanceStorage.defaultAccountId,
        'name': 'Akun Utama',
        'currency': 'IDR',
      });
    }
  }

  Future<void> _applyFinancialSchemaAndSeed(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        monthly_budget REAL NOT NULL DEFAULT 0 CHECK (monthly_budget >= 0 AND monthly_budget < 1e12),
        parent_id TEXT,
        budget_period TEXT NOT NULL DEFAULT 'monthly',
        budget_start TEXT,
        budget_end TEXT,
        rollover_enabled INTEGER NOT NULL DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(name, type)
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE CHECK (length(name) <= 80),
        type TEXT NOT NULL CHECK (type IN ('cash', 'bank', 'ewallet')),
        initial_balance REAL NOT NULL DEFAULT 0,
        color TEXT NOT NULL DEFAULT '#78A890',
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        amount REAL NOT NULL CHECK (amount > 0 AND amount < 1e12),
        category_id TEXT NOT NULL,
        wallet_id TEXT DEFAULT 'wallet_main',
        date TEXT NOT NULL CHECK (date(date) IS NOT NULL),
        note TEXT CHECK (length(note) <= 500),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS goals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE CHECK (length(name) <= 100),
        target_amount REAL NOT NULL CHECK (target_amount > 0 AND target_amount < 1e15),
        current_amount REAL DEFAULT 0,
        deadline TEXT,
        auto_amount REAL NOT NULL DEFAULT 0,
        auto_interval TEXT NOT NULL DEFAULT 'none',
        last_auto_date TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS goal_savings (
        id TEXT PRIMARY KEY,
        goal_id TEXT NOT NULL,
        amount REAL NOT NULL CHECK (amount > 0 AND amount < 1e12),
        date TEXT NOT NULL CHECK (date(date) IS NOT NULL),
        entry_type TEXT NOT NULL DEFAULT 'deposit',
        note TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (goal_id) REFERENCES goals (id) ON DELETE CASCADE
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_entries (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL CHECK (amount > 0 AND amount < 1e12),
        entry_type TEXT NOT NULL DEFAULT 'deposit' CHECK (entry_type IN ('deposit', 'withdrawal')),
        date TEXT NOT NULL CHECK (date(date) IS NOT NULL),
        note TEXT CHECK (length(note) <= 500),
        transaction_id TEXT UNIQUE,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_transactions (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL CHECK (length(name) <= 100),
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        amount REAL NOT NULL CHECK (amount > 0 AND amount < 1e12),
        category_id TEXT NOT NULL,
        day_of_month INTEGER NOT NULL CHECK (day_of_month >= 1 AND day_of_month <= 31),
        is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
        kind TEXT NOT NULL DEFAULT 'bill',
        billing_cycle TEXT NOT NULL DEFAULT 'monthly',
        total_installments INTEGER NOT NULL DEFAULT 0,
        paid_installments INTEGER NOT NULL DEFAULT 0,
        last_paid_date TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budget_audit_logs (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        old_budget REAL NOT NULL,
        new_budget REAL NOT NULL,
        changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_payments (
        id TEXT PRIMARY KEY,
        recurring_id TEXT NOT NULL,
        transaction_id TEXT,
        amount REAL NOT NULL,
        paid_date TEXT NOT NULL CHECK (date(paid_date) IS NOT NULL),
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (recurring_id) REFERENCES recurring_transactions (id) ON DELETE CASCADE,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE SET NULL
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_logs (
        id TEXT PRIMARY KEY,
        action TEXT NOT NULL,
        detail TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_transactions_period ON transactions(date, type, category_id);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_transactions_wallet ON transactions(wallet_id, date);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_savings_entries_date ON savings_entries(date DESC, created_at DESC);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_goal_savings_goal ON goal_savings(goal_id, date DESC);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_recurring_payments_rec ON recurring_payments(recurring_id, paid_date DESC);');

    final walletCount = (await db.rawQuery('SELECT COUNT(*) as count FROM wallets')).first['count'] as int? ?? 0;
    if (walletCount == 0) {
      await db.insert('wallets', {
        'id': 'wallet_main',
        'name': 'Dompet Utama',
        'type': 'cash',
        'initial_balance': 0,
        'color': '#78A890',
      });
    }

    final catCount = (await db.rawQuery('SELECT COUNT(*) as count FROM categories')).first['count'] as int? ?? 0;
    if (catCount == 0) {
      await db.transaction((txn) async {
        for (final c in defaultCategorySeeds) {
          await txn.insert('categories', {
            'id': c.$1,
            'name': c.$2,
            'type': c.$3,
            'icon': c.$4,
            'color': c.$5,
            'monthly_budget': 0,
          });
        }
      });
    }

    // Safe additive column migrations for existing Android SQLite DBs
    const migrationsByTable = <String, Map<String, String>>{
      'categories': {
        'parent_id': 'ALTER TABLE categories ADD COLUMN parent_id TEXT',
        'budget_period': "ALTER TABLE categories ADD COLUMN budget_period TEXT NOT NULL DEFAULT 'monthly'",
        'budget_start': 'ALTER TABLE categories ADD COLUMN budget_start TEXT',
        'budget_end': 'ALTER TABLE categories ADD COLUMN budget_end TEXT',
        'rollover_enabled': 'ALTER TABLE categories ADD COLUMN rollover_enabled INTEGER NOT NULL DEFAULT 0',
      },
      'goals': {
        'auto_amount': 'ALTER TABLE goals ADD COLUMN auto_amount REAL NOT NULL DEFAULT 0',
        'auto_interval': "ALTER TABLE goals ADD COLUMN auto_interval TEXT NOT NULL DEFAULT 'none'",
        'last_auto_date': 'ALTER TABLE goals ADD COLUMN last_auto_date TEXT',
      },
      'recurring_transactions': {
        'billing_cycle': "ALTER TABLE recurring_transactions ADD COLUMN billing_cycle TEXT NOT NULL DEFAULT 'monthly'",
        'total_installments': 'ALTER TABLE recurring_transactions ADD COLUMN total_installments INTEGER NOT NULL DEFAULT 0',
        'paid_installments': 'ALTER TABLE recurring_transactions ADD COLUMN paid_installments INTEGER NOT NULL DEFAULT 0',
        'last_paid_date': 'ALTER TABLE recurring_transactions ADD COLUMN last_paid_date TEXT',
      },
    };
    for (final entry in migrationsByTable.entries) {
      final info = await db.rawQuery('PRAGMA table_info(${entry.key})');
      final existingCols = info.map((r) => r['name'] as String?).whereType<String>().toSet();
      for (final col in entry.value.entries) {
        if (!existingCols.contains(col.key)) {
          await db.execute(col.value);
        }
      }
    }
  }

  Future<Database> _openAccountDb(String accountId) async {
    if (accountId == FinanceStorage.defaultAccountId) return _rootDb!;
    if (!_validAccountId.hasMatch(accountId)) {
      throw ArgumentError('ID akun tidak valid');
    }
    final cached = _accountDbs[accountId];
    if (cached != null) return cached;

    final dir = await getApplicationDocumentsDirectory();
    final accDir = Directory(p.join(dir.path, 'accounts'));
    if (!accDir.existsSync()) accDir.createSync(recursive: true);
    final accPath = p.join(accDir.path, '$accountId.db');
    final db = await openDatabase(
      accPath,
      version: 1,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON;');
        await d.rawQuery('PRAGMA journal_mode = WAL;');
        await d.execute('PRAGMA synchronous = NORMAL;');
      },
      onOpen: (d) async => _applyFinancialSchemaAndSeed(d),
    );
    _accountDbs[accountId] = db;
    return db;
  }

  @override
  Future<List<AccountModel>> listAccounts() async {
    final rows = await _rootDb!.rawQuery(
      'SELECT id, name, currency, created_at FROM app_accounts ORDER BY CASE WHEN id = ? THEN 0 ELSE 1 END, created_at ASC',
      [FinanceStorage.defaultAccountId],
    );
    return rows.map(AccountModel.fromMap).toList();
  }

  @override
  Future<AccountModel?> getAccountById(String id) async {
    final rows = await _rootDb!.rawQuery('SELECT id, name, currency, created_at FROM app_accounts WHERE id = ?', [id]);
    return rows.isEmpty ? null : AccountModel.fromMap(rows.first);
  }

  @override
  Future<String> getDefaultAccountId() async {
    final def = await getAccountById(FinanceStorage.defaultAccountId);
    if (def != null) return def.id;
    final rows = await _rootDb!.rawQuery('SELECT id FROM app_accounts ORDER BY created_at ASC LIMIT 1');
    return rows.isEmpty ? FinanceStorage.defaultAccountId : rows.first['id'] as String;
  }

  @override
  Future<AccountModel> switchAccount(String accountId) async {
    final acc = await getAccountById(accountId);
    if (acc == null) throw StateError('Akun tidak ditemukan');
    _currentDb = await _openAccountDb(accountId);
    _activeAccountId = accountId;
    return acc;
  }

  @override
  Future<AccountModel> createAccount(String name, String currency) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError('Nama akun wajib diisi');
    final dup = await _rootDb!.rawQuery('SELECT id FROM app_accounts WHERE LOWER(name) = LOWER(?)', [clean]);
    if (dup.isNotEmpty) throw ArgumentError('Nama akun sudah digunakan');

    final id = 'acc_${_uuid.v4()}';
    await _rootDb!.insert('app_accounts', {'id': id, 'name': clean, 'currency': currency});
    await _openAccountDb(id);
    return (await getAccountById(id))!;
  }

  @override
  Future<AccountModel> updateAccount(String id, {String? name, String? currency}) async {
    final existing = await getAccountById(id);
    if (existing == null) throw StateError('Akun tidak ditemukan');
    final cleanName = name != null ? name.trim() : existing.name;
    if (cleanName.isEmpty) throw ArgumentError('Nama akun wajib diisi');
    final dup = await _rootDb!.rawQuery(
      'SELECT id FROM app_accounts WHERE LOWER(name) = LOWER(?) AND id != ?',
      [cleanName, id],
    );
    if (dup.isNotEmpty) throw ArgumentError('Nama akun sudah digunakan');
    await _rootDb!.update(
      'app_accounts',
      {'name': cleanName, 'currency': currency ?? existing.currency},
      where: 'id = ?',
      whereArgs: [id],
    );
    return (await getAccountById(id))!;
  }

  @override
  Future<String> deleteAccount(String id) async {
    final accounts = await listAccounts();
    if (accounts.length <= 1) throw StateError('Minimal harus ada 1 akun aktif');
    await _rootDb!.delete('app_accounts', where: 'id = ?', whereArgs: [id]);
    if (id != FinanceStorage.defaultAccountId) {
      final openDb = _accountDbs.remove(id);
      if (openDb != null) await openDb.close();
      final dir = await getApplicationDocumentsDirectory();
      final f = File(p.join(dir.path, 'accounts', '$id.db'));
      if (f.existsSync()) f.deleteSync();
    }
    final nextId = await getDefaultAccountId();
    await switchAccount(nextId);
    return nextId;
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final rows = await _currentDb.rawQuery('SELECT * FROM categories ORDER BY type, name');
    return rows.map(CategoryModel.fromMap).toList();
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
    await _currentDb.insert('categories', {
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
      'created_at': DateTime.now().toIso8601String(),
    });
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
    final prev = await _currentDb.query('categories', columns: ['monthly_budget'], where: 'id = ?', whereArgs: [id]);
    final oldBudget = prev.isNotEmpty ? ((prev.first['monthly_budget'] as num?) ?? 0).toDouble() : 0.0;
    if (oldBudget != monthlyBudget) {
      await _currentDb.insert('budget_audit_logs', {
        'id': 'bal_${_uuid.v4()}',
        'category_id': id,
        'old_budget': oldBudget,
        'new_budget': monthlyBudget,
        'changed_at': DateTime.now().toIso8601String(),
      });
    }
    await _currentDb.update(
      'categories',
      {
        'name': name.trim(),
        'type': type,
        'color': color,
        'monthly_budget': monthlyBudget,
        'parent_id': (parentId != null && parentId.isNotEmpty) ? parentId : null,
        'budget_period': budgetPeriod,
        'budget_start': budgetStart,
        'budget_end': budgetEnd,
        'rollover_enabled': rolloverEnabled ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<List<BudgetAuditLogModel>> getBudgetAuditLogs() async {
    final rows = await _currentDb.rawQuery('''
      SELECT b.*, c.name AS categoryName
      FROM budget_audit_logs b
      LEFT JOIN categories c ON b.category_id = c.id
      ORDER BY b.changed_at DESC
      LIMIT 100
    ''');
    return rows.map(BudgetAuditLogModel.fromMap).toList();
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _currentDb.transaction((txn) async {
      final target = await txn.query('categories', columns: ['type'], where: 'id = ?', whereArgs: [id]);
      if (target.isEmpty) return;
      final targetType = target.first['type'] as String;
      var fallback = await txn.rawQuery(
        'SELECT id FROM categories WHERE id != ? AND type = ? LIMIT 1',
        [id, targetType],
      );
      if (fallback.isEmpty) {
        fallback = await txn.rawQuery(
          'SELECT id FROM categories WHERE id != ? LIMIT 1',
          [id],
        );
      }
      if (fallback.isEmpty) {
        throw StateError('Minimal harus ada 1 kategori tersisa');
      }
      final fbId = fallback.first['id'] as String;
      await txn.update('transactions', {'category_id': fbId}, where: 'category_id = ?', whereArgs: [id]);
      await txn.update('recurring_transactions', {'category_id': fbId}, where: 'category_id = ?', whereArgs: [id]);
      await txn.update('categories', {'parent_id': null}, where: 'parent_id = ?', whereArgs: [id]);
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<List<TransactionModel>> getTransactions(String startDate, String endDate) async {
    final rows = await _currentDb.rawQuery('''
      SELECT t.*, c.name AS categoryName, c.color AS categoryColor
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.date >= ? AND t.date <= ?
      ORDER BY t.date DESC, t.created_at DESC
    ''', [startDate, endDate]);
    return rows.map(TransactionModel.fromMap).toList();
  }

  @override
  Future<List<TransactionModel>> getAllTransactions() async {
    final rows = await _currentDb.rawQuery('''
      SELECT t.*, c.name AS categoryName, c.color AS categoryColor
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      ORDER BY t.date DESC, t.created_at DESC
    ''');
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<void> _syncAutoSavingsEntry(
    Transaction txn, {
    required String txId,
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
    required String createdAt,
  }) async {
    if (type != 'expense') return;
    final cat = await txn.rawQuery('SELECT id, name FROM categories WHERE id = ?', [categoryId]);
    if (cat.isNotEmpty && (cat.first['id'] == 'exp-savings' || (cat.first['name'] as String).toLowerCase() == 'tabungan')) {
      await txn.insert('savings_entries', {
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
    await _currentDb.transaction((txn) async {
      await txn.insert('transactions', {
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
        txn,
        txId: id,
        type: type,
        amount: amount,
        categoryId: categoryId,
        date: date,
        note: cleanNote,
        createdAt: now,
      );
    });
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
    await _currentDb.transaction((txn) async {
      await txn.update(
        'transactions',
        {
          'type': type,
          'amount': amount,
          'category_id': categoryId,
          'date': date,
          'note': cleanNote,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete('savings_entries', where: 'transaction_id = ?', whereArgs: [id]);
      await _syncAutoSavingsEntry(
        txn,
        txId: id,
        type: type,
        amount: amount,
        categoryId: categoryId,
        date: date,
        note: cleanNote,
        createdAt: DateTime.now().toIso8601String(),
      );
    });
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _currentDb.transaction((txn) async {
      await txn.delete('savings_entries', where: 'transaction_id = ?', whereArgs: [id]);
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<MonthlySummaryModel> getMonthlySummary(String startDate, String endDate, {bool carryOver = false}) async {
    final flowRows = await _currentDb.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS totalIncome,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS totalExpense
      FROM transactions
      WHERE date >= ? AND date <= ?
    ''', [startDate, endDate]);

    final openRows = await _currentDb.rawQuery('''
      SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE -amount END), 0) AS total
      FROM transactions
      WHERE date < ?
    ''', [startDate]);

    final totalIncome = ((flowRows.first['totalIncome'] as num?) ?? 0).toDouble();
    final totalExpense = ((flowRows.first['totalExpense'] as num?) ?? 0).toDouble();
    final openingBalance = ((openRows.first['total'] as num?) ?? 0).toDouble();
    final periodNet = totalIncome - totalExpense;
    final currentBalance = openingBalance + periodNet;
    final balance = carryOver ? currentBalance : periodNet;

    final catRows = await _currentDb.rawQuery('''
      SELECT c.id, c.name, c.type, c.color, c.monthly_budget, COALESCE(SUM(t.amount), 0) AS total
      FROM categories c
      LEFT JOIN transactions t ON t.category_id = c.id AND t.date >= ? AND t.date <= ?
      GROUP BY c.id
      ORDER BY total DESC, c.name ASC
    ''', [startDate, endDate]);

    final expenseByCat = <CategorySummaryModel>[];
    final incomeByCat = <CategorySummaryModel>[];
    for (final r in catRows) {
      final item = CategorySummaryModel(
        id: r['id'] as String,
        name: r['name'] as String,
        color: (r['color'] as String?) ?? '#F49BB2',
        total: ((r['total'] as num?) ?? 0).toDouble(),
        monthlyBudget: ((r['monthly_budget'] as num?) ?? 0).toDouble(),
      );
      if (r['type'] == 'expense') {
        expenseByCat.add(item);
      } else {
        incomeByCat.add(item);
      }
    }

    return MonthlySummaryModel(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      openingBalance: openingBalance,
      currentBalance: currentBalance,
      balance: balance,
      expenseByCategory: expenseByCat,
      incomeByCategory: incomeByCat,
    );
  }

  @override
  Future<List<MonthlyHistoryPoint>> getHistoricalSummary(int months) async {
    final now = DateTime.now();
    final startMonth = DateTime(now.year, now.month - months + 1, 1);
    final startStr = toIsoDate(startMonth);

    final openRows = await _currentDb.rawQuery('''
      SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE -amount END), 0) AS total
      FROM transactions WHERE date < ?
    ''', [startStr]);
    var running = ((openRows.first['total'] as num?) ?? 0).toDouble();

    final rows = await _currentDb.rawQuery('''
      SELECT substr(date, 1, 7) AS ym,
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expense
      FROM transactions
      WHERE date >= ?
      GROUP BY ym
    ''', [startStr]);

    final byYm = <String, (double, double)>{};
    for (final r in rows) {
      byYm[r['ym'] as String] = (
        ((r['income'] as num?) ?? 0).toDouble(),
        ((r['expense'] as num?) ?? 0).toDouble(),
      );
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
    final rows = await _currentDb.rawQuery('SELECT * FROM goals ORDER BY created_at DESC');
    return rows.map(GoalModel.fromMap).toList();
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
    await _currentDb.insert('goals', {
      'id': 'goal_${_uuid.v4()}',
      'name': name.trim(),
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'deadline': deadline?.trim().isEmpty == true ? null : deadline?.trim(),
      'auto_amount': autoAmount,
      'auto_interval': autoInterval,
      'created_at': DateTime.now().toIso8601String(),
    });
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
    final values = <String, Object?>{
      'name': name.trim(),
      'target_amount': targetAmount,
      'deadline': deadline?.trim().isEmpty == true ? null : deadline?.trim(),
      'auto_amount': autoAmount,
      'auto_interval': autoInterval,
    };
    if (currentAmount != null) values['current_amount'] = currentAmount;
    await _currentDb.update('goals', values, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> adjustGoalAmount(String id, double delta, {String? note, String? date}) async {
    await _currentDb.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE goals SET current_amount = MAX(0, current_amount + ?) WHERE id = ?',
        [delta, id],
      );
      if (delta != 0) {
        await txn.insert('goal_savings', {
          'id': 'gsav_${_uuid.v4()}',
          'goal_id': id,
          'amount': delta.abs(),
          'date': date ?? todayIso(),
          'entry_type': delta < 0 ? 'withdrawal' : 'deposit',
          'note': note?.trim().isEmpty == true ? null : note?.trim(),
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  @override
  Future<List<GoalSavingModel>> getGoalSavings(String goalId) async {
    final rows = await _currentDb.rawQuery(
      'SELECT * FROM goal_savings WHERE goal_id = ? ORDER BY date DESC, created_at DESC',
      [goalId],
    );
    return rows.map(GoalSavingModel.fromMap).toList();
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _currentDb.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<SavingsSummaryModel> getSavingsSummary() async {
    final rows = await _currentDb.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN entry_type = 'deposit' THEN amount ELSE 0 END), 0) AS deposited,
        COALESCE(SUM(CASE WHEN entry_type = 'withdrawal' THEN amount ELSE 0 END), 0) AS withdrawn
      FROM savings_entries
    ''');
    final entryRows = await _currentDb.rawQuery('SELECT * FROM savings_entries ORDER BY date DESC, created_at DESC LIMIT 30');
    final dep = ((rows.first['deposited'] as num?) ?? 0).toDouble();
    final wd = ((rows.first['withdrawn'] as num?) ?? 0).toDouble();
    return SavingsSummaryModel(
      balance: dep - wd,
      totalDeposited: dep,
      totalWithdrawn: wd,
      entries: entryRows.map(SavingsEntryModel.fromMap).toList(),
    );
  }

  @override
  Future<void> addSavingsEntry({
    required String type,
    required double amount,
    String? note,
    required String date,
  }) async {
    await _currentDb.insert('savings_entries', {
      'id': 'sav_${_uuid.v4()}',
      'amount': amount,
      'entry_type': type == 'withdrawal' ? 'withdrawal' : 'deposit',
      'date': date,
      'note': note?.trim().isEmpty == true ? null : note?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> deleteSavingsEntry(String id) async {
    await _currentDb.delete('savings_entries', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<RecurringModel>> getRecurring() async {
    final rows = await _currentDb.rawQuery('''
      SELECT r.*, c.name AS categoryName
      FROM recurring_transactions r
      JOIN categories c ON r.category_id = c.id
      ORDER BY r.day_of_month ASC, r.name ASC
    ''');
    return rows.map(RecurringModel.fromMap).toList();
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
    await _currentDb.insert('recurring_transactions', {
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
      'created_at': DateTime.now().toIso8601String(),
    });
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
    final values = <String, Object?>{
      'name': name.trim(),
      'type': type,
      'kind': kind,
      'amount': amount,
      'category_id': categoryId,
      'day_of_month': dayOfMonth.clamp(1, 31),
      'is_active': isActive ? 1 : 0,
      'billing_cycle': billingCycle,
      'total_installments': kind == 'installment' ? totalInstallments : 0,
    };
    if (paidInstallments != null) values['paid_installments'] = paidInstallments;
    await _currentDb.update('recurring_transactions', values, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> toggleRecurring(String id, bool isActive) async {
    await _currentDb.update(
      'recurring_transactions',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> recordRecurringPayment(RecurringModel r, String date) async {
    final txId = 'tx_${_uuid.v4()}';
    final now = DateTime.now().toIso8601String();
    await _currentDb.transaction((txn) async {
      await txn.insert('transactions', {
        'id': txId,
        'type': r.type,
        'amount': r.amount,
        'category_id': r.categoryId,
        'wallet_id': 'wallet_main',
        'date': date,
        'note': r.name,
        'created_at': now,
      });
      await txn.insert('recurring_payments', {
        'id': 'rpay_${_uuid.v4()}',
        'recurring_id': r.id,
        'transaction_id': txId,
        'amount': r.amount,
        'paid_date': date,
        'created_at': now,
      });
      await txn.rawUpdate('''
        UPDATE recurring_transactions
        SET last_paid_date = ?,
            paid_installments = CASE
              WHEN kind = 'installment' AND (total_installments = 0 OR paid_installments < total_installments)
              THEN paid_installments + 1
              ELSE paid_installments
            END
        WHERE id = ?
      ''', [date, r.id]);
    });
  }

  @override
  Future<List<RecurringPaymentModel>> getRecurringPayments(String recurringId) async {
    final rows = await _currentDb.rawQuery(
      'SELECT * FROM recurring_payments WHERE recurring_id = ? ORDER BY paid_date DESC, created_at DESC',
      [recurringId],
    );
    return rows.map(RecurringPaymentModel.fromMap).toList();
  }

  @override
  Future<void> deleteRecurring(String id) async {
    await _currentDb.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<ActivityLogModel>> getActivityLogs() async {
    final rows = await _currentDb.rawQuery('SELECT * FROM activity_logs ORDER BY created_at DESC LIMIT 100');
    return rows.map(ActivityLogModel.fromMap).toList();
  }

  @override
  Future<void> addActivityLog(String action, {String? detail}) async {
    await _currentDb.insert('activity_logs', {
      'id': 'act_${_uuid.v4()}',
      'action': action,
      'detail': detail,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<String> exportAccountJson() async {
    final payload = {
      'version': 1,
      'accountId': _activeAccountId,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': await _currentDb.query('categories'),
      'transactions': await _currentDb.query('transactions'),
      'goals': await _currentDb.query('goals'),
      'savings_entries': await _currentDb.query('savings_entries'),
      'recurring': await _currentDb.query('recurring_transactions'),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  @override
  Future<void> importAccountJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    final cats = (decoded['categories'] as List<dynamic>?) ?? [];
    final txs = (decoded['transactions'] as List<dynamic>?) ?? [];
    final goals = (decoded['goals'] as List<dynamic>?) ?? [];
    final savings = (decoded['savings_entries'] as List<dynamic>?) ?? [];
    final rec = (decoded['recurring'] as List<dynamic>?) ?? [];

    await _currentDb.transaction((txn) async {
      await txn.delete('savings_entries');
      await txn.delete('transactions');
      await txn.delete('recurring_transactions');
      await txn.delete('goals');
      await txn.delete('categories');

      for (final c in cats) {
        await txn.insert('categories', Map<String, Object?>.from(c as Map), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final t in txs) {
        await txn.insert('transactions', Map<String, Object?>.from(t as Map), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final g in goals) {
        await txn.insert('goals', Map<String, Object?>.from(g as Map), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final s in savings) {
        await txn.insert('savings_entries', Map<String, Object?>.from(s as Map), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final r in rec) {
        await txn.insert('recurring_transactions', Map<String, Object?>.from(r as Map), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
