import '../models/finance_models.dart';

const List<(String, String, String, String, String)> defaultCategorySeeds = [
  ('inc-salary', 'Gaji', 'income', 'Wallet', '#10B981'),
  ('inc-freelance', 'Freelance', 'income', 'Laptop', '#3B82F6'),
  ('inc-investment', 'Investasi', 'income', 'TrendingUp', '#8B5CF6'),
  ('inc-business', 'Usaha', 'income', 'Business', '#F59E0B'),
  ('inc-gift', 'Hadiah', 'income', 'Cake', '#EC4899'),
  ('inc-other', 'Lainnya', 'income', 'MoreHoriz', '#6B7280'),
  ('exp-food', 'Makanan & Minuman', 'expense', 'Fastfood', '#EF4444'),
  ('exp-transport', 'Transportasi', 'expense', 'DirectionsCar', '#F97316'),
  ('exp-bills', 'Tagihan & Langganan', 'expense', 'Receipt', '#EAB308'),
  ('exp-shopping', 'Belanja', 'expense', 'ShoppingBag', '#EC4899'),
  ('exp-health', 'Kesehatan', 'expense', 'Favorite', '#10B981'),
  ('exp-entertainment', 'Hiburan', 'expense', 'SportsEsports', '#8B5CF6'),
  ('exp-education', 'Pendidikan', 'expense', 'MenuBook', '#06B6D4'),
  ('exp-savings', 'Tabungan', 'expense', 'Savings', '#10B981'),
  ('exp-other', 'Lainnya', 'expense', 'MoreHoriz', '#6B7280'),
];

abstract class FinanceStorage {
  static const String defaultAccountId = 'acc_default';

  String get activeAccountId;
  Future<void> init([String? initialAccountId]);
  Future<List<AccountModel>> listAccounts();
  Future<AccountModel?> getAccountById(String id);
  Future<String> getDefaultAccountId();
  Future<AccountModel> switchAccount(String accountId);
  Future<AccountModel> createAccount(String name, String currency);
  Future<AccountModel> updateAccount(String id, {String? name, String? currency});
  Future<String> deleteAccount(String id);
  Future<List<CategoryModel>> getCategories();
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
  });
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
  });
  Future<void> deleteCategory(String id);
  Future<List<BudgetAuditLogModel>> getBudgetAuditLogs();
  Future<List<TransactionModel>> getTransactions(String startDate, String endDate);
  Future<List<TransactionModel>> getAllTransactions();
  Future<void> addTransaction({
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  });
  Future<void> updateTransaction({
    required String id,
    required String type,
    required double amount,
    required String categoryId,
    required String date,
    String? note,
  });
  Future<void> deleteTransaction(String id);
  Future<MonthlySummaryModel> getMonthlySummary(String startDate, String endDate, {bool carryOver = false});
  Future<List<MonthlyHistoryPoint>> getHistoricalSummary(int months);
  Future<List<GoalModel>> getGoals();
  Future<void> createGoal({
    required String name,
    required double targetAmount,
    double currentAmount = 0,
    String? deadline,
    double autoAmount = 0,
    String autoInterval = 'none',
  });
  Future<void> updateGoal({
    required String id,
    required String name,
    required double targetAmount,
    double? currentAmount,
    String? deadline,
    double autoAmount = 0,
    String autoInterval = 'none',
  });
  Future<void> adjustGoalAmount(String id, double delta, {String? note, String? date});
  Future<List<GoalSavingModel>> getGoalSavings(String goalId);
  Future<void> deleteGoal(String id);
  Future<SavingsSummaryModel> getSavingsSummary();
  Future<void> addSavingsEntry({
    required String type,
    required double amount,
    String? note,
    required String date,
  });
  Future<void> deleteSavingsEntry(String id);
  Future<List<RecurringModel>> getRecurring();
  Future<void> createRecurring({
    required String name,
    required String type,
    required String kind,
    required double amount,
    required String categoryId,
    required int dayOfMonth,
    String billingCycle = 'monthly',
    int totalInstallments = 0,
  });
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
  });
  Future<void> toggleRecurring(String id, bool isActive);
  Future<void> recordRecurringPayment(RecurringModel r, String date);
  Future<List<RecurringPaymentModel>> getRecurringPayments(String recurringId);
  Future<void> deleteRecurring(String id);
  Future<List<ActivityLogModel>> getActivityLogs();
  Future<void> addActivityLog(String action, {String? detail});
  Future<String> exportAccountJson();
  Future<void> importAccountJson(String jsonStr);
}
