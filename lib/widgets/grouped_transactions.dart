import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';

class GroupedTransactions extends StatelessWidget {
  final List<TransactionModel> transactions;
  final String currency;
  final bool hideAmounts;
  final void Function(TransactionModel tx) onEdit;
  final void Function(String id) onDelete;

  const GroupedTransactions({
    super.key,
    required this.transactions,
    required this.currency,
    required this.hideAmounts,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final Map<String, List<TransactionModel>> grouped = {};
    for (final tx in transactions) {
      grouped.putIfAbsent(tx.date, () => []).add(tx);
    }
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var gi = 0; gi < dates.length; gi++) ...[
          if (gi > 0) const SizedBox(height: 16),
          _DateGroupSection(
            date: dates[gi],
            items: grouped[dates[gi]]!,
            currency: currency,
            hideAmounts: hideAmounts,
            t: t,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
        ],
      ],
    );
  }
}

class _DateGroupSection extends StatelessWidget {
  final String date;
  final List<TransactionModel> items;
  final String currency;
  final bool hideAmounts;
  final UwitKuColors t;
  final void Function(TransactionModel tx) onEdit;
  final void Function(String id) onDelete;

  const _DateGroupSection({
    required this.date,
    required this.items,
    required this.currency,
    required this.hideAmounts,
    required this.t,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    double net = 0;
    for (final item in items) {
      net += item.type == 'income' ? item.amount : -item.amount;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: t.borderSubtle)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDateGroupLabel(date),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.textPrimary),
              ),
              Text(
                'Subtotal: ${net >= 0 ? '+' : '-'}${formatCurrency(net.abs(), currency, hidden: hideAmounts)}',
                style: tabularStyle(
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: net >= 0 ? t.incomeText : t.expenseText,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final tx in items)
          InkWell(
            onTap: () => onEdit(tx),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: parseHexColor(tx.categoryColor).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: parseHexColor(tx.categoryColor).withValues(alpha: 0.32)),
                    ),
                    child: Icon(
                      tx.type == 'income' ? Icons.south_west : Icons.north_east,
                      size: 16,
                      color: tx.type == 'income' ? t.incomeText : t.expenseText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.categoryName,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (tx.note != null && tx.note!.isNotEmpty)
                          Text(
                            tx.note!,
                            style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${tx.type == 'income' ? '+' : '-'}${formatCurrency(tx.amount, currency, hidden: hideAmounts)}',
                    style: tabularStyle(
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: tx.type == 'income' ? t.incomeText : t.expenseText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    icon: Icon(Icons.edit_outlined, size: 17, color: t.textSecondary),
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onEdit(tx),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, size: 17, color: t.textSecondary),
                    tooltip: 'Hapus',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onDelete(tx.id),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
