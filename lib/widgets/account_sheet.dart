import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../theme/uwitku_theme.dart';
import 'wagara_widgets.dart';

class AccountSheet extends StatefulWidget {
  final List<AccountModel> accounts;
  final String activeAccountId;
  final Future<void> Function(String id) onSelect;
  final Future<void> Function(String name, String currency) onCreate;
  final Future<void> Function(String id, {String? name, String? currency}) onUpdate;
  final Future<void> Function(String id) onDelete;

  const AccountSheet({
    super.key,
    required this.accounts,
    required this.activeAccountId,
    required this.onSelect,
    required this.onCreate,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final _nameCtrl = TextEditingController();
  final _editNameCtrl = TextEditingController();
  String _currency = 'IDR';
  String? _editingId;
  String _editCurrency = 'IDR';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _editNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nama akun wajib diisi');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onCreate(_nameCtrl.text.trim(), _currency);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startEdit(AccountModel acc) {
    setState(() {
      _editingId = acc.id;
      _editNameCtrl.text = acc.name;
      _editCurrency = acc.currency;
      _error = null;
    });
  }

  Future<void> _saveEdit() async {
    final id = _editingId;
    if (id == null) return;
    final clean = _editNameCtrl.text.trim();
    if (clean.isEmpty) {
      setState(() => _error = 'Nama akun wajib diisi');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onUpdate(id, name: clean, currency: _editCurrency);
      if (mounted) setState(() => _editingId = null);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Multi Akun', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                IconButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 8),
            for (final acc in widget.accounts)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: acc.id == widget.activeAccountId ? t.accentPrimarySoft : t.bgSurface,
                child: _editingId == acc.id
                    ? Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _editNameCtrl,
                              enabled: !_busy,
                              decoration: const InputDecoration(labelText: 'Nama Akun', isDense: true),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: SegmentedPillBar<String>(
                                    selectedValue: _editCurrency,
                                    enabled: !_busy,
                                    options: const [
                                      SegmentedPillOption(value: 'IDR', label: 'Rp IDR'),
                                      SegmentedPillOption(value: 'JPY', label: '¥ JPY'),
                                    ],
                                    onChanged: (v) => setState(() => _editCurrency = v),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  onPressed: _busy ? null : _saveEdit,
                                  icon: Icon(Icons.check, color: t.incomeText),
                                  tooltip: 'Simpan akun',
                                ),
                                IconButton(
                                  onPressed: _busy ? null : () => setState(() => _editingId = null),
                                  icon: const Icon(Icons.close),
                                  tooltip: 'Batal ubah',
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : ListTile(
                        onTap: _busy
                            ? null
                            : () async {
                                await widget.onSelect(acc.id);
                                if (context.mounted) Navigator.of(context).pop();
                              },
                        leading: CircleAvatar(
                          backgroundColor: t.accentPrimary,
                          foregroundColor: t.accentPrimaryText,
                          child: Text(acc.currency == 'JPY' ? '¥' : 'Rp', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                        title: Row(
                          children: [
                            Expanded(child: Text(acc.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                            if (acc.id == widget.activeAccountId)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: t.accentPrimary, borderRadius: BorderRadius.circular(6)),
                                child: Text('Aktif', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: t.accentPrimaryText)),
                              ),
                          ],
                        ),
                        subtitle: Text(acc.currency == 'JPY' ? '¥ JPY' : 'Rp IDR'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              tooltip: 'Ubah akun',
                              onPressed: _busy ? null : () => _startEdit(acc),
                            ),
                            if (widget.accounts.length > 1)
                              IconButton(
                                icon: Icon(Icons.delete_outline, size: 18, color: t.expenseText),
                                tooltip: 'Hapus akun',
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        await widget.onDelete(acc.id);
                                        if (context.mounted) Navigator.of(context).pop();
                                      },
                              ),
                          ],
                        ),
                      ),
              ),
            const Divider(height: 24),
            Text('Tambah Akun Baru', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Akun', hintText: 'Tabungan Jepang'),
            ),
            const SizedBox(height: 10),
            SegmentedPillBar<String>(
              selectedValue: _currency,
              enabled: !_busy,
              options: const [
                SegmentedPillOption(value: 'IDR', label: 'IDR (Rp)'),
                SegmentedPillOption(value: 'JPY', label: 'JPY (¥)'),
              ],
              onChanged: (v) => setState(() => _currency = v),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: t.expenseText, fontSize: 12)),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _create,
              child: Text(_busy ? 'Membuat...' : 'Buat Akun'),
            ),
          ],
        ),
      ),
    );
  }
}
