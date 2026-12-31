import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../state/app_controller.dart';
import '../theme/uwitku_theme.dart';
import '../utils/file_transfer.dart';
import '../utils/formatters.dart';

class SecurityDialog extends StatefulWidget {
  final AppController controller;
  const SecurityDialog({super.key, required this.controller});

  @override
  State<SecurityDialog> createState() => _SecurityDialogState();
}

class _SecurityDialogState extends State<SecurityDialog> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _restorePassCtrl = TextEditingController();
  final TextEditingController _importCtrl = TextEditingController();
  List<ActivityLogModel> _logs = [];
  String? _status;
  bool _isError = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final items = await widget.controller.getActivityLogs();
    if (mounted) setState(() => _logs = items);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _pinCtrl.dispose();
    _passCtrl.dispose();
    _restorePassCtrl.dispose();
    _importCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePin() async {
    final pin = _pinCtrl.text.trim();
    if (pin.length < 4 || pin.length > 8 || !RegExp(r'^\d+$').hasMatch(pin)) {
      setState(() {
        _status = 'PIN harus 4 sampai 8 digit angka.';
        _isError = true;
      });
      return;
    }
    await widget.controller.setPin(pin);
    _pinCtrl.clear();
    await _loadLogs();
    if (mounted) {
      setState(() {
        _status = 'Kunci PIN diaktifkan.';
        _isError = false;
      });
    }
  }

  Future<void> _disablePin() async {
    await widget.controller.disablePin();
    await _loadLogs();
    if (mounted) {
      setState(() {
        _status = 'Kunci PIN dinonaktifkan.';
        _isError = false;
      });
    }
  }

  Future<bool> _confirmAction(String title, String message, String confirmLabel) async {
    final t = context.uwit;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.bgSurface,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Text(message, style: TextStyle(fontSize: 13, color: t.textPrimary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(confirmLabel)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _downloadJsonBackup() async {
    final filename = 'uwitku-backup-${todayIso()}.json';
    if (!await _confirmAction('Konfirmasi Ekspor Backup', 'Unduh backup JSON akun aktif ke $filename?', 'Ya, Unduh')) return;
    final json = await widget.controller.exportAccountJson();
    final saved = await downloadTextFile(filename: filename, content: json, mimeType: 'application/json;charset=utf-8');
    await _loadLogs();
    if (mounted) {
      setState(() {
        _status = saved == null ? 'Penyimpanan dibatalkan.' : 'File $saved berhasil disimpan.';
        _isError = false;
      });
    }
  }

  Future<void> _downloadEncryptedBackup() async {
    final pass = _passCtrl.text;
    if (pass.length < 6) {
      setState(() {
        _status = 'Passphrase enkripsi minimal 6 karakter.';
        _isError = true;
      });
      return;
    }
    final filename = 'uwitku-encrypted-${todayIso()}.uwitku.enc';
    if (!await _confirmAction('Konfirmasi Backup Terenkripsi', 'Unduh backup terenkripsi ke $filename?', 'Ya, Unduh')) return;
    setState(() => _busy = true);
    try {
      final enc = await widget.controller.exportEncryptedBackup(pass);
      final saved = await downloadTextFile(filename: filename, content: enc, mimeType: 'application/json;charset=utf-8');
      _passCtrl.clear();
      await _loadLogs();
      if (mounted) {
        setState(() {
          _status = saved == null ? 'Penyimpanan dibatalkan.' : 'File $saved berhasil disimpan.';
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = e.toString();
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickAndRestoreBackup() async {
    final picked = await pickTextFile(accept: '.enc,.json,application/json');
    if (picked == null) {
      if (mounted) {
        setState(() {
          _status = 'File tidak dipilih. Tempel payload backup di bawah jika perlu.';
          _isError = false;
        });
      }
      return;
    }
    await _restorePayload(picked.name, picked.content);
  }

  Future<void> _restoreBackup() async {
    final raw = _importCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _status = 'Pilih file atau tempel payload backup terlebih dahulu.';
        _isError = true;
      });
      return;
    }
    await _restorePayload('Payload Backup', raw);
  }

  Future<void> _restorePayload(String sourceName, String raw) async {
    final ok = await _confirmAction(
      'Konfirmasi Pulihkan Data',
      'Restore dari "$sourceName" akan mengganti seluruh data akun aktif saat ini. Lanjutkan?',
      'Ya, Pulihkan',
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await widget.controller.restoreEncryptedBackup(raw, _restorePassCtrl.text);
      _importCtrl.clear();
      _restorePassCtrl.clear();
      await _loadLogs();
      if (mounted) {
        setState(() {
          _status = 'Data akun berhasil dipulihkan dari $sourceName.';
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = 'Gagal memulihkan backup: $e';
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    final c = widget.controller;

    return AlertDialog(
      backgroundColor: t.bgSurface,
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      title: Row(
        children: [
          Icon(Icons.security_outlined, size: 20, color: t.accentPrimary),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Keamanan & Pengelolaan Data', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 18)),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabBar(
              controller: _tabCtrl,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: const [
                Tab(text: 'Kunci & Biometrik'),
                Tab(text: 'Backup & Restore'),
                Tab(text: 'Log Aktivitas'),
              ],
            ),
            const SizedBox(height: 12),
            if (_status != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: _isError ? t.expenseSoft : t.incomeSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _status!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _isError ? t.expenseText : t.incomeText,
                  ),
                ),
              ),
            ],
            SizedBox(
              height: 290,
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Status Kunci PIN', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: t.textPrimary)),
                                  Text('Proteksi aplikasi dengan PIN 4-8 digit saat dibuka.', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(c.pinEnabled ? 'Aktif' : 'Nonaktif', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                              backgroundColor: c.pinEnabled ? t.incomeSoft : t.bgElevated,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _pinCtrl,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          maxLength: 8,
                          decoration: InputDecoration(
                            labelText: c.pinEnabled ? 'PIN Baru (4-8 digit)' : 'Buat PIN (4-8 digit)',
                            counterText: '',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(onPressed: _savePin, child: Text(c.pinEnabled ? 'Ubah PIN' : 'Aktifkan PIN')),
                            if (c.pinEnabled) ...[
                              OutlinedButton(onPressed: _disablePin, child: const Text('Nonaktifkan PIN')),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  c.lockNow();
                                },
                                icon: const Icon(Icons.lock_outline, size: 16),
                                label: const Text('Kunci Sekarang'),
                              ),
                            ],
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          children: [
                            Icon(Icons.fingerprint, color: t.accentPrimary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Biometrik Perangkat', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: t.textPrimary)),
                                  Text('Aktifkan jika PIN sudah menyala.', style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
                                ],
                              ),
                            ),
                            Switch(
                              value: c.biometricEnabled,
                              onChanged: c.pinEnabled
                                  ? (v) async {
                                      await c.setBiometricEnabled(v);
                                      await _loadLogs();
                                      if (mounted) setState(() {});
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Ekspor Backup Terenkripsi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: t.textPrimary)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _passCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Passphrase Enkripsi (min. 6 karakter)'),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: _busy ? null : _downloadEncryptedBackup,
                              icon: const Icon(Icons.download_outlined, size: 17),
                              label: const Text('Unduh Backup Terenkripsi'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _downloadJsonBackup,
                              icon: const Icon(Icons.download_outlined, size: 17),
                              label: const Text('Unduh JSON Biasa'),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Text('Pulihkan Data (Restore)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: t.textPrimary)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _restorePassCtrl,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Passphrase (kosongkan jika JSON biasa)'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _pickAndRestoreBackup,
                          icon: const Icon(Icons.upload_file_outlined, size: 17),
                          label: const Text('Pilih File .uwitku.enc / .json'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _importCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(labelText: 'Atau tempel Payload Backup'),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _busy ? null : _restoreBackup,
                          icon: const Icon(Icons.restore, size: 17),
                          label: const Text('Pulihkan Data Akun'),
                        ),
                      ],
                    ),
                  ),
                  _logs.isEmpty
                      ? Center(child: Text('Belum ada catatan aktivitas keamanan.', style: TextStyle(color: t.textSecondary, fontSize: 13)))
                      : ListView.separated(
                          itemCount: _logs.length,
                          separatorBuilder: (_, _) => Divider(height: 1, color: t.borderSubtle),
                          itemBuilder: (_, i) {
                            final l = _logs[i];
                            final datePart = l.createdAt.length >= 10 ? formatShortDate(l.createdAt.substring(0, 10)) : l.createdAt;
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(l.action, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              subtitle: l.detail != null ? Text(l.detail!, style: TextStyle(fontSize: 11.5, color: t.textSecondary)) : null,
                              trailing: Text(datePart, style: TextStyle(fontSize: 11, color: t.textSecondary)),
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PinLockOverlay extends StatefulWidget {
  final AppController controller;
  const PinLockOverlay({super.key, required this.controller});

  @override
  State<PinLockOverlay> createState() => _PinLockOverlayState();
}

class _PinLockOverlayState extends State<PinLockOverlay> {
  final TextEditingController _pinCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  void _tryUnlock() {
    final ok = widget.controller.unlockWithPin(_pinCtrl.text.trim());
    if (!ok) {
      setState(() => _error = 'PIN salah. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.uwit;
    return Material(
      color: t.bgCanvas.withValues(alpha: 0.96),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: t.bgSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: t.borderStrong),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: t.accentPrimarySoft,
                child: Icon(Icons.lock_outline, color: t.accentPrimary, size: 28),
              ),
              const SizedBox(height: 12),
              Text('UwitKu Terkunci', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: t.textPrimary)),
              const SizedBox(height: 4),
              Text('Masukkan PIN untuk membuka aplikasi.', style: TextStyle(fontSize: 12.5, color: t.textSecondary)),
              const SizedBox(height: 16),
              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                autofocus: true,
                onSubmitted: (_) => _tryUnlock(),
                decoration: InputDecoration(
                  labelText: 'PIN',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _tryUnlock, child: const Text('Buka')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
