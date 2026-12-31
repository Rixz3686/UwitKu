import 'package:flutter/material.dart';

import '../theme/uwitku_theme.dart';
import '../utils/formatters.dart';

class CalculatorDialog extends StatefulWidget {
  final String currency;
  final void Function(double amount) onUseAsTransaction;

  const CalculatorDialog({
    super.key,
    required this.currency,
    required this.onUseAsTransaction,
  });

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  String _expr = '';
  double? _result;

  void _append(String token) {
    setState(() {
      _expr += token;
      _result = _evaluate(_expr);
    });
  }

  void _clear() => setState(() {
        _expr = '';
        _result = null;
      });

  void _backspace() {
    if (_expr.isEmpty) return;
    setState(() {
      _expr = _expr.substring(0, _expr.length - 1);
      _result = _evaluate(_expr);
    });
  }

  double? _evaluate(String raw) {
    final s = raw.replaceAll(' ', '');
    if (s.isEmpty) return null;
    final parts = <String>[];
    var buf = '';
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if ('0123456789.'.contains(ch)) {
        buf += ch;
      } else if (ch == '-' && buf.isEmpty && parts.isEmpty) {
        buf = '-';
      } else if ('+-*/'.contains(ch)) {
        if (buf.isEmpty) return null;
        parts.add(buf);
        parts.add(ch);
        buf = '';
      } else {
        return null;
      }
    }
    if (buf.isNotEmpty) parts.add(buf);
    if (parts.isEmpty || parts.length.isEven) return null;

    final nums = <double>[];
    final ops = <String>[];
    for (var i = 0; i < parts.length; i++) {
      if (i.isEven) {
        final v = double.tryParse(parts[i]);
        if (v == null) return null;
        nums.add(v);
      } else {
        ops.add(parts[i]);
      }
    }

    for (var i = 0; i < ops.length;) {
      if (ops[i] == '*' || ops[i] == '/') {
        if (ops[i] == '/' && nums[i + 1] == 0) return null;
        final res = ops[i] == '*' ? nums[i] * nums[i + 1] : nums[i] / nums[i + 1];
        nums[i] = res;
        nums.removeAt(i + 1);
        ops.removeAt(i);
      } else {
        i++;
      }
    }

    var total = nums[0];
    for (var i = 0; i < ops.length; i++) {
      total = ops[i] == '+' ? total + nums[i + 1] : total - nums[i + 1];
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final keys = [
      'C', '⌫', '÷', '×',
      '7', '8', '9', '−',
      '4', '5', '6', '+',
      '1', '2', '3', '=',
      '000', '0', '.', '',
    ];

    return AlertDialog(
      backgroundColor: t.bgSurface,
      title: const Text('Kalkulator', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 300,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.bgCanvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: t.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_expr.isEmpty ? '0' : _expr, style: TextStyle(color: t.textSecondary, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(
                    _result != null ? formatCurrency(_result!, widget.currency) : '-',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.35,
              children: [
                for (final k in keys)
                  if (k.isEmpty)
                    const SizedBox.shrink()
                  else
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: k == '=' ? t.accentPrimary : t.bgElevated,
                        foregroundColor: k == '=' ? t.accentPrimaryText : t.textPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                      ),
                      onPressed: () {
                        if (k == 'C') {
                          _clear();
                        } else if (k == '⌫') {
                          _backspace();
                        } else if (k == '=') {
                          if (_result != null) {
                            setState(() => _expr = _result!.round().toString());
                          }
                        } else if (k == '÷') {
                          _append('/');
                        } else if (k == '×') {
                          _append('*');
                        } else if (k == '−') {
                          _append('-');
                        } else {
                          _append(k);
                        }
                      },
                      child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
              ],
            ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup')),
        FilledButton(
          onPressed: (_result != null && _result! > 0)
              ? () {
                  final amt = _result!;
                  Navigator.of(context).pop();
                  widget.onUseAsTransaction(amt);
                }
              : null,
          child: const Text('Jadikan Transaksi'),
        ),
      ],
    );
  }
}
