import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

const List<String> _idMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

const List<String> _idWeekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

final NumberFormat _idrFmt = NumberFormat.decimalPattern('id_ID');
final NumberFormat _jpyFmt = NumberFormat.decimalPattern('en_US');
final RegExp _nonDigitRe = RegExp(r'[^0-9]');
final RegExp _digitRe = RegExp(r'[0-9]');
final RegExp _leadingZeroRe = RegExp(r'^0+');

String formatCurrency(double amount, String currency, {bool hidden = false}) {
  if (hidden) return '••••••';
  final rounded = amount.round();
  if (currency == 'JPY') {
    return '¥${_jpyFmt.format(rounded)}';
  }
  return 'Rp ${_idrFmt.format(rounded)}';
}

String toIsoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String todayIso() => toIsoDate(DateTime.now());

String formatShortDate(String isoDate) {
  final parts = isoDate.split('-');
  if (parts.length != 3) return isoDate;
  final m = int.tryParse(parts[1]) ?? 1;
  final label = (m >= 1 && m <= 12) ? _idMonths[m - 1] : parts[1];
  return '${parts[2]} $label ${parts[0]}';
}

String formatPeriodRange(String startIso, String endIso) {
  final s = DateTime.tryParse(startIso);
  final e = DateTime.tryParse(endIso);
  if (s == null || e == null) return '$startIso - $endIso';
  return '${s.day} ${_idMonths[s.month - 1]} - ${e.day} ${_idMonths[e.month - 1]} ${e.year}';
}

String formatDateGroupLabel(String isoDate) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime.tryParse(isoDate);
  if (d == null) return isoDate;
  final target = DateTime(d.year, d.month, d.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  final wd = _idWeekdays[(target.weekday - 1).clamp(0, 6)];
  return '$wd, ${target.day} ${_idMonths[target.month - 1]} ${target.year}';
}

(String start, String end, int daysLeft) computeSalaryPeriod(DateTime anchor, int salaryDay) {
  final clampedDay = salaryDay.clamp(1, 31);
  DateTime clampedDate(int year, int month, int day) {
    final maxDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day.clamp(1, maxDay));
  }

  late DateTime start;
  late DateTime end;
  if (clampedDay == 1) {
    start = DateTime(anchor.year, anchor.month, 1);
    end = DateTime(anchor.year, anchor.month + 1, 0);
  } else {
    final thisMonthSalary = clampedDate(anchor.year, anchor.month, clampedDay);
    if (!anchor.isBefore(thisMonthSalary)) {
      start = thisMonthSalary;
      final nextSalary = clampedDate(anchor.year, anchor.month + 1, clampedDay);
      end = nextSalary.subtract(const Duration(days: 1));
    } else {
      start = clampedDate(anchor.year, anchor.month - 1, clampedDay);
      end = thisMonthSalary.subtract(const Duration(days: 1));
    }
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final endDay = DateTime(end.year, end.month, end.day);
  final daysLeft = today.isAfter(endDay) ? 0 : endDay.difference(today).inDays + 1;
  return (toIsoDate(start), toIsoDate(end), daysLeft);
}

String formatShortTick(double value, String currency) {
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';
  if (currency == 'JPY') {
    if (abs >= 1000000) return '$sign¥${(abs / 1000000).toStringAsFixed(1)}M';
    if (abs >= 1000) return '$sign¥${(abs / 1000).round()}k';
    return '$sign¥${abs.round()}';
  }
  if (abs >= 1000000000) return '$sign${(abs / 1000000000).toStringAsFixed(1)}M';
  if (abs >= 1000000) return '$sign${(abs / 1000000).toStringAsFixed(abs % 1000000 == 0 ? 0 : 1)}jt';
  if (abs >= 1000) return '$sign${(abs / 1000).round()}rb';
  return '$sign${abs.round()}';
}

String formatMonthShort(String ym) {
  final parts = ym.split('-');
  if (parts.length != 2) return ym;
  final m = int.tryParse(parts[1]) ?? 1;
  final label = (m >= 1 && m <= 12) ? _idMonths[m - 1] : parts[1];
  return '$label ${parts[0].substring(2)}';
}

Color parseHexColor(String hex, {Color fallback = const Color(0xFFF49BB2)}) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

(String start, String end) computeNextSalaryCycle(int salaryDay, String baseIsoDate) {
  final parsed = DateTime.tryParse(baseIsoDate) ?? DateTime.now();
  final clampedDay = salaryDay.clamp(1, 31);
  final nextMonth = DateTime(parsed.year, parsed.month + 1, 1);
  final maxDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
  final nextSalary = DateTime(nextMonth.year, nextMonth.month, clampedDay.clamp(1, maxDay));
  var end = nextSalary.subtract(const Duration(days: 1));
  if (end.isBefore(parsed)) {
    end = parsed;
  }
  return (toIsoDate(parsed), toIsoDate(end));
}

String formatAmountInput(num value, String currency) {
  final rounded = value.round();
  if (rounded <= 0) return '';
  final fmt = currency == 'JPY' ? _jpyFmt : _idrFmt;
  return fmt.format(rounded);
}

double parseAmountInput(String raw) {
  final digits = raw.replaceAll(_nonDigitRe, '');
  if (digits.isEmpty) return 0;
  return double.tryParse(digits) ?? 0;
}

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  final String currency;
  const ThousandsSeparatorInputFormatter(this.currency);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final rawDigits = newValue.text.replaceAll(_nonDigitRe, '');
    if (rawDigits.isEmpty) {
      return TextEditingValue.empty;
    }

    final digitsBeforeCursor = newValue.selection.end >= 0
        ? newValue.text
            .substring(0, newValue.selection.end.clamp(0, newValue.text.length))
            .replaceAll(_nonDigitRe, '')
            .length
        : rawDigits.length;

    final stripped = rawDigits.replaceFirst(_leadingZeroRe, '');
    if (stripped.isEmpty) {
      return const TextEditingValue(
        text: '0',
        selection: TextSelection.collapsed(offset: 1),
      );
    }

    final parsed = int.tryParse(stripped);
    final formatted = parsed != null ? (currency == 'JPY' ? _jpyFmt : _idrFmt).format(parsed) : stripped;

    final leadingZeros = rawDigits.length - stripped.length;
    final targetDigitPos = (digitsBeforeCursor - leadingZeros).clamp(0, stripped.length);
    var offset = 0;
    var seen = 0;
    while (offset < formatted.length && seen < targetDigitPos) {
      if (_digitRe.hasMatch(formatted[offset])) {
        seen++;
      }
      offset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
