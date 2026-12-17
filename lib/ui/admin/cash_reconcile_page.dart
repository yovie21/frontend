import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../data/services/services.dart';

class CashReconcilePage extends StatefulWidget {
  const CashReconcilePage({super.key});

  @override
  State<CashReconcilePage> createState() => _CashReconcilePageState();
}

class _CashReconcilePageState extends State<CashReconcilePage> {
  final counted = TextEditingController();
  final floatCash = TextEditingController();
  final note = TextEditingController();
  Map<String, dynamic>? data;
  bool loading = true;
  bool saving = false;

  String get today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    counted.dispose();
    floatCash.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _load({bool background = false}) async {
    if (!background) {
      setState(() => loading = true);
    }
    try {
      final r = await CashService.getReconcile(today);
      if (!mounted) return;
      setState(() {
        data = r;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _save() async {
    final n =
        double.tryParse(counted.text.replaceAll('.', '').replaceAll(',', '.'));
    if (n == null) return;
    final floatVal = double.tryParse(
            floatCash.text.replaceAll('.', '').replaceAll(',', '.')) ??
        0.0;
    setState(() => saving = true);
    try {
      await CashService.saveReconcile(today, n,
          note: note.text.trim(),
          floatCash: floatVal,
          shiftStart: DateTime.now().toIso8601String(),
          shiftEnd: DateTime.now().toIso8601String());
      counted.clear();
      floatCash.clear();
      note.clear();
      await _load(background: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rekonsiliasi kas tersimpan')),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expected = (data?['expected'] as num?)?.toDouble() ?? 0;
    final rows = (data?['rows'] as List?) ?? [];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          title: const Text('Rekonsiliasi Kas',
              style: TextStyle(fontWeight: FontWeight.w800))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kas tunai sistem · $today'),
                        const SizedBox(height: 8),
                        Text('Rp ${AppUtils.formatCurrency(expected)}',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(
                          'Sistem menghitung total penjualan tunai hari ini sebagai acuan.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 24, color: AppColors.border),
                        const Text('Rekonsiliasi Sif',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppColors.primary)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: floatCash,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Modal kas awal (opsional)',
                              hintText: 'Rp 0'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                            controller: counted,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Uang fisik dihitung',
                                hintText: 'Jumlah uang tunai di laci')),
                        const SizedBox(height: 12),
                        TextField(
                            controller: note,
                            decoration: const InputDecoration(
                                labelText: 'Catatan (opsional)',
                                hintText: 'Misal: selisih karena kembalian')),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: saving ? null : _save,
                          icon: saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.lock_open, size: 18),
                          label: saving
                              ? const Text('Menyimpan...')
                              : const Text('Tutup Sif & Simpan',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 14)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Riwayat Rekonsiliasi Hari Ini',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                ...rows.map((raw) {
                  final r = raw as Map<String, dynamic>;
                  final diff = (r['diff'] as num?)?.toDouble() ?? 0;
                  final floatCashVal =
                      (r['floatCash'] as num?)?.toDouble() ?? 0;
                  final countedVal = (r['counted'] as num?)?.toDouble() ?? 0;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            diff == 0 ? AppColors.successBg : AppColors.alertBg,
                        child: Icon(
                            diff == 0 ? Icons.check_circle : Icons.error,
                            color: diff == 0
                                ? AppColors.successFg
                                : AppColors.alertFg,
                            size: 20),
                      ),
                      title: Text(
                          'Sif ditutup · Hitung Rp ${AppUtils.formatCurrency(countedVal)}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (floatCashVal > 0)
                            Text(
                                'Modal awal Rp ${AppUtils.formatCurrency(floatCashVal)}'),
                          Text(
                              '${r['user']?['username'] ?? '-'} · ${r['note'] ?? 'Tanpa catatan'}'),
                        ],
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: diff == 0
                              ? AppColors.successBg
                              : AppColors.alertBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                            diff == 0
                                ? 'PAS'
                                : (diff > 0
                                    ? '+${diff.round()}'
                                    : '${diff.round()}'),
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: diff == 0
                                    ? AppColors.successFg
                                    : AppColors.alertFg)),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
