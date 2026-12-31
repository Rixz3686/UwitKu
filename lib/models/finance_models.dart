class AccountModel {
  final String id;
  final String name;
  final String currency;
  final String createdAt;

  const AccountModel({
    required this.id,
    required this.name,
    required this.currency,
    required this.createdAt,
  });

  factory AccountModel.fromMap(Map<String, Object?> map) => AccountModel(
        id: map['id'] as String,
        name: map['name'] as String,
        currency: (map['currency'] as String?) ?? 'IDR',
        createdAt: (map['created_at'] as String?) ?? '',
      );
}

class CategoryModel {
  final String id;
  final String name;
  final String type;
  final String icon;
  final String color;
  final double monthlyBudget;
  final String? parentId;
  final String budgetPeriod;
  final String? budgetStart;
  final String? budgetEnd;
  final bool rolloverEnabled;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.monthlyBudget,
    this.parentId,
    this.budgetPeriod = 'monthly',
    this.budgetStart,
    this.budgetEnd,
    this.rolloverEnabled = false,
  });

  factory CategoryModel.fromMap(Map<String, Object?> map) => CategoryModel(
        id: map['id'] as String,
        name: map['name'] as String,
        type: map['type'] as String,
        icon: (map['icon'] as String?) ?? 'MoreHoriz',
        color: (map['color'] as String?) ?? '#F49BB2',
        monthlyBudget: ((map['monthly_budget'] as num?) ?? 0).toDouble(),
        parentId: map['parent_id'] as String?,
        budgetPeriod: (map['budget_period'] as String?) ?? 'monthly',
        budgetStart: map['budget_start'] as String?,
        budgetEnd: map['budget_end'] as String?,
        rolloverEnabled: ((map['rollover_enabled'] as num?) ?? 0).toInt() == 1 ||
            map['rollover_enabled'] == true,
      );
}

class TransactionModel {
  final String id;
  final String type;
  final double amount;
  final String categoryId;
  final String categoryName;
  final String categoryColor;
  final String walletId;
  final String date;
  final String? note;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.categoryName,
    required this.categoryColor,
    required this.walletId,
    required this.date,
    this.note,
  });

  factory TransactionModel.fromMap(Map<String, Object?> map) => TransactionModel(
        id: map['id'] as String,
        type: map['type'] as String,
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        categoryId: map['category_id'] as String,
        categoryName: (map['categoryName'] as String?) ?? 'Lainnya',
        categoryColor: (map['categoryColor'] as String?) ?? '#F49BB2',
        walletId: (map['wallet_id'] as String?) ?? 'wallet_main',
        date: map['date'] as String,
        note: map['note'] as String?,
      );
}

class CategorySummaryModel {
  final String id;
  final String name;
  final String color;
  final double total;
  final double monthlyBudget;

  const CategorySummaryModel({
    required this.id,
    required this.name,
    required this.color,
    required this.total,
    required this.monthlyBudget,
  });
}

class MonthlySummaryModel {
  final double totalIncome;
  final double totalExpense;
  final double openingBalance;
  final double currentBalance;
  final double balance;
  final List<CategorySummaryModel> expenseByCategory;
  final List<CategorySummaryModel> incomeByCategory;

  const MonthlySummaryModel({
    required this.totalIncome,
    required this.totalExpense,
    required this.openingBalance,
    required this.currentBalance,
    required this.balance,
    required this.expenseByCategory,
    required this.incomeByCategory,
  });

  static const empty = MonthlySummaryModel(
    totalIncome: 0,
    totalExpense: 0,
    openingBalance: 0,
    currentBalance: 0,
    balance: 0,
    expenseByCategory: [],
    incomeByCategory: [],
  );
}

class GoalModel {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final String? deadline;
  final double autoAmount;
  final String autoInterval;
  final String? lastAutoDate;

  const GoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    this.deadline,
    this.autoAmount = 0,
    this.autoInterval = 'none',
    this.lastAutoDate,
  });

  factory GoalModel.fromMap(Map<String, Object?> map) => GoalModel(
        id: map['id'] as String,
        name: map['name'] as String,
        targetAmount: ((map['target_amount'] as num?) ?? 0).toDouble(),
        currentAmount: ((map['current_amount'] as num?) ?? 0).toDouble(),
        deadline: map['deadline'] as String?,
        autoAmount: ((map['auto_amount'] as num?) ?? 0).toDouble(),
        autoInterval: (map['auto_interval'] as String?) ?? 'none',
        lastAutoDate: map['last_auto_date'] as String?,
      );
}

class SavingsEntryModel {
  final String id;
  final double amount;
  final String entryType;
  final String date;
  final String? note;
  final String? transactionId;

  const SavingsEntryModel({
    required this.id,
    required this.amount,
    required this.entryType,
    required this.date,
    this.note,
    this.transactionId,
  });

  factory SavingsEntryModel.fromMap(Map<String, Object?> map) => SavingsEntryModel(
        id: map['id'] as String,
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        entryType: (map['entry_type'] as String?) ?? 'deposit',
        date: (map['date'] as String?) ?? '',
        note: map['note'] as String?,
        transactionId: map['transaction_id'] as String?,
      );
}

class SavingsSummaryModel {
  final double balance;
  final double totalDeposited;
  final double totalWithdrawn;
  final List<SavingsEntryModel> entries;

  const SavingsSummaryModel({
    required this.balance,
    required this.totalDeposited,
    required this.totalWithdrawn,
    this.entries = const [],
  });

  static const empty = SavingsSummaryModel(
    balance: 0,
    totalDeposited: 0,
    totalWithdrawn: 0,
    entries: [],
  );
}

class RecurringModel {
  final String id;
  final String name;
  final String type;
  final double amount;
  final String categoryId;
  final String categoryName;
  final int dayOfMonth;
  final bool isActive;
  final String kind;
  final String billingCycle;
  final int totalInstallments;
  final int paidInstallments;
  final String? lastPaidDate;

  const RecurringModel({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.categoryName,
    required this.dayOfMonth,
    required this.isActive,
    required this.kind,
    this.billingCycle = 'monthly',
    this.totalInstallments = 0,
    this.paidInstallments = 0,
    this.lastPaidDate,
  });

  factory RecurringModel.fromMap(Map<String, Object?> map) => RecurringModel(
        id: map['id'] as String,
        name: map['name'] as String,
        type: map['type'] as String,
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        categoryId: map['category_id'] as String,
        categoryName: (map['categoryName'] as String?) ?? 'Lainnya',
        dayOfMonth: ((map['day_of_month'] as num?) ?? 1).toInt(),
        isActive: ((map['is_active'] as num?) ?? 1).toInt() == 1,
        kind: (map['kind'] as String?) ?? 'bill',
        billingCycle: (map['billing_cycle'] as String?) ?? 'monthly',
        totalInstallments: ((map['total_installments'] as num?) ?? 0).toInt(),
        paidInstallments: ((map['paid_installments'] as num?) ?? 0).toInt(),
        lastPaidDate: map['last_paid_date'] as String?,
      );
}

class MonthlyHistoryPoint {
  final String ym;
  final String label;
  final double income;
  final double expense;
  final double net;
  final double endingBalance;

  const MonthlyHistoryPoint({
    required this.ym,
    required this.label,
    required this.income,
    required this.expense,
    required this.net,
    required this.endingBalance,
  });
}

class BudgetAuditLogModel {
  final String id;
  final String categoryId;
  final String categoryName;
  final double oldBudget;
  final double newBudget;
  final String changedAt;

  const BudgetAuditLogModel({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.oldBudget,
    required this.newBudget,
    required this.changedAt,
  });

  factory BudgetAuditLogModel.fromMap(Map<String, Object?> map) => BudgetAuditLogModel(
        id: map['id'] as String,
        categoryId: map['category_id'] as String,
        categoryName: (map['categoryName'] as String?) ?? 'Kategori',
        oldBudget: ((map['old_budget'] as num?) ?? 0).toDouble(),
        newBudget: ((map['new_budget'] as num?) ?? 0).toDouble(),
        changedAt: (map['changed_at'] as String?) ?? '',
      );
}

class GoalSavingModel {
  final String id;
  final String goalId;
  final double amount;
  final String date;
  final String entryType;
  final String? note;
  final String createdAt;

  const GoalSavingModel({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.date,
    required this.entryType,
    this.note,
    required this.createdAt,
  });

  factory GoalSavingModel.fromMap(Map<String, Object?> map) => GoalSavingModel(
        id: map['id'] as String,
        goalId: map['goal_id'] as String,
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        date: (map['date'] as String?) ?? '',
        entryType: (map['entry_type'] as String?) ?? 'deposit',
        note: map['note'] as String?,
        createdAt: (map['created_at'] as String?) ?? '',
      );
}

class RecurringPaymentModel {
  final String id;
  final String recurringId;
  final String? transactionId;
  final double amount;
  final String paidDate;
  final String createdAt;

  const RecurringPaymentModel({
    required this.id,
    required this.recurringId,
    this.transactionId,
    required this.amount,
    required this.paidDate,
    required this.createdAt,
  });

  factory RecurringPaymentModel.fromMap(Map<String, Object?> map) => RecurringPaymentModel(
        id: map['id'] as String,
        recurringId: map['recurring_id'] as String,
        transactionId: map['transaction_id'] as String?,
        amount: ((map['amount'] as num?) ?? 0).toDouble(),
        paidDate: (map['paid_date'] as String?) ?? '',
        createdAt: (map['created_at'] as String?) ?? '',
      );
}

class ActivityLogModel {
  final String id;
  final String action;
  final String? detail;
  final String createdAt;

  const ActivityLogModel({
    required this.id,
    required this.action,
    this.detail,
    required this.createdAt,
  });

  factory ActivityLogModel.fromMap(Map<String, Object?> map) => ActivityLogModel(
        id: map['id'] as String,
        action: (map['action'] as String?) ?? '',
        detail: map['detail'] as String?,
        createdAt: (map['created_at'] as String?) ?? '',
      );
}

class SalaryCycleOverride {
  final String start;
  final String end;

  const SalaryCycleOverride({required this.start, required this.end});
}

class AnomalyItem {
  final String id;
  final String name;
  final double current;
  final double avg3m;
  final int deltaPercent;

  const AnomalyItem({
    required this.id,
    required this.name,
    required this.current,
    required this.avg3m,
    required this.deltaPercent,
  });
}

class RecommendationItem {
  final String severity;
  final String title;
  final String detail;

  const RecommendationItem({
    required this.severity,
    required this.title,
    required this.detail,
  });
}

class TopCategoryItem {
  final String id;
  final String name;
  final double total;
  final int sharePercent;

  const TopCategoryItem({
    required this.id,
    required this.name,
    required this.total,
    required this.sharePercent,
  });
}

class InsightsModel {
  final List<AnomalyItem> anomalies;
  final double prevNetDelta;
  final double prevExpenseDelta;
  final double predictedEndBalance;
  final double avgDailyExpense;
  final int remainingDays;
  final double upcomingRecurringIncome;
  final double upcomingRecurringExpense;
  final List<RecommendationItem> recommendations;
  final List<TopCategoryItem> topCategories;

  const InsightsModel({
    required this.anomalies,
    required this.prevNetDelta,
    required this.prevExpenseDelta,
    required this.predictedEndBalance,
    required this.avgDailyExpense,
    required this.remainingDays,
    required this.upcomingRecurringIncome,
    required this.upcomingRecurringExpense,
    required this.recommendations,
    required this.topCategories,
  });

  static const empty = InsightsModel(
    anomalies: [],
    prevNetDelta: 0,
    prevExpenseDelta: 0,
    predictedEndBalance: 0,
    avgDailyExpense: 0,
    remainingDays: 0,
    upcomingRecurringIncome: 0,
    upcomingRecurringExpense: 0,
    recommendations: [],
    topCategories: [],
  );
}
