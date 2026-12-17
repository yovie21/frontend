import 'dart:convert' as convert;
import 'dart:io' as io;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../core/http_client.dart';
import '../auth/login_page.dart';
import '../kasir/receipt_page.dart';
import 'uom_page.dart';
import 'user_page.dart';
import 'supplier_page.dart';
import 'po_page.dart';
import 'report_page.dart';
import 'promo_page.dart';
import 'analytics_page.dart';
import 'debt_page.dart';
import 'import_page.dart';
import 'cash_reconcile_page.dart';
import 'pdf_report_page.dart';
import 'audit_page.dart';
import 'barcode_label_page.dart';
import '../gudang/stock_mutation_page.dart';
import '../gudang/stock_opname_page.dart';
import '../gudang/kulakan_page.dart';
import '../gudang/supplier_returns_page.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final role = (auth.user?.role ?? 'kasir').trim().toLowerCase();
    final username = auth.user?.username ?? 'User';
    final initial = username.isNotEmpty ? username[0].toUpperCase() : 'U';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Menu & Pengaturan',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF242A25),
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // Executive User Profile Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5E1D6)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF244B38), Color(0xFF315C45)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x200F3826),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF242A25),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2E8),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCDD9C8)),
                        ),
                        child: Text(
                          role.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF065F46),
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section 1: Operasional
          if (role == 'admin') ...[
            _sectionHeader('OPERASIONAL & STOK'),
            _groupedCard([
              _MenuItem(
                icon: Icons.square_foot_rounded,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF2563EB),
                title: 'Satuan (UOM)',
                subtitle: 'Konversi dan satuan hitung produk',
                page: const UomPage(),
              ),
              _MenuItem(
                icon: Icons.storefront_rounded,
                iconBg: const Color(0xFFF0FDF4),
                iconColor: const Color(0xFF16A34A),
                title: 'Supplier',
                subtitle: 'Daftar mitra distributor & kontak',
                page: const SupplierPage(),
              ),
              _MenuItem(
                icon: Icons.shopping_basket_rounded,
                iconBg: const Color(0xFFFFF7ED),
                iconColor: const Color(0xFFEA580C),
                title: 'Kulakan Barang',
                subtitle: 'Catat belanja langsung di pasar / swalayan',
                page: const KulakanPage(),
              ),
              _MenuItem(
                icon: Icons.local_shipping_rounded,
                iconBg: const Color(0xFFFAF5FF),
                iconColor: const Color(0xFF9333EA),
                title: 'Purchase Order',
                subtitle: 'Pemesanan barang masuk ke supplier',
                page: const PoPage(),
              ),
              _MenuItem(
                icon: Icons.warehouse_outlined,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF2563EB),
                title: 'Stok Opname & Adjust',
                subtitle: 'Sesuaikan stok barang dan lihat status stok',
                page: const StockOpnamePage(),
              ),
              _MenuItem(
                icon: Icons.swap_vert_rounded,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFF9A681A),
                title: 'Kartu & Mutasi Stok',
                subtitle: 'Riwayat lengkap barang masuk/keluar/opname',
                page: const StockMutationPage(),
              ),
              _MenuItem(
                icon: Icons.assignment_return_rounded,
                iconBg: const Color(0xFFFFF0ED),
                iconColor: const Color(0xFFB83A32),
                title: 'Retur Supplier',
                subtitle: 'Pengembalian barang rusak / kadaluarsa',
                page: const SupplierReturnsPage(),
              ),
              _MenuItem(
                icon: Icons.qr_code_2_rounded,
                iconBg: const Color(0xFFEAF2E8),
                iconColor: const Color(0xFF315C45),
                title: 'Cetak Label Barcode & Rak',
                subtitle: 'Generate & cetak label harga/barcode',
                page: const BarcodeLabelPage(),
              ),
            ], context),
            const SizedBox(height: 18),
          ],

          if (role == 'gudang') ...[
            _sectionHeader('OPERASIONAL GUDANG'),
            _groupedCard([
              _MenuItem(
                icon: Icons.shopping_basket_rounded,
                iconBg: const Color(0xFFFFF7ED),
                iconColor: const Color(0xFFEA580C),
                title: 'Kulakan Barang',
                subtitle: 'Catat belanja langsung di pasar / swalayan',
                page: const KulakanPage(),
              ),
              _MenuItem(
                icon: Icons.local_shipping_rounded,
                iconBg: const Color(0xFFFAF5FF),
                iconColor: const Color(0xFF9333EA),
                title: 'Purchase Order',
                subtitle: 'Kelola pemesanan & terima barang',
                page: const PoPage(),
              ),
              _MenuItem(
                icon: Icons.storefront_rounded,
                iconBg: const Color(0xFFF0FDF4),
                iconColor: const Color(0xFF16A34A),
                title: 'Supplier',
                subtitle: 'Data mitra supplier & kontak',
                page: const SupplierPage(),
              ),
              _MenuItem(
                icon: Icons.square_foot_rounded,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF2563EB),
                title: 'Satuan (UOM)',
                subtitle: 'Daftar satuan kemasan barang',
                page: const UomPage(),
              ),
              _MenuItem(
                icon: Icons.swap_vert_rounded,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFF9A681A),
                title: 'Kartu & Mutasi Stok',
                subtitle: 'Riwayat lengkap barang masuk/keluar/opname',
                page: const StockMutationPage(),
              ),
              _MenuItem(
                icon: Icons.assignment_return_rounded,
                iconBg: const Color(0xFFFFF0ED),
                iconColor: const Color(0xFFB83A32),
                title: 'Retur Supplier',
                subtitle: 'Pengembalian barang rusak / kadaluarsa',
                page: const SupplierReturnsPage(),
              ),
              _MenuItem(
                icon: Icons.qr_code_2_rounded,
                iconBg: const Color(0xFFEAF2E8),
                iconColor: const Color(0xFF315C45),
                title: 'Cetak Label Barcode & Rak',
                subtitle: 'Generate & cetak label harga/barcode',
                page: const BarcodeLabelPage(),
              ),
            ], context),
            const SizedBox(height: 18),
          ],

          if (role == 'kasir' || role == 'admin') ...[
            _sectionHeader('PENJUALAN & TRANSAKSI'),
            _groupedCard([
              _MenuItem(
                icon: Icons.receipt_long_rounded,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF2563EB),
                title: 'Riwayat Transaksi',
                subtitle: 'Lihat dan cetak ulang transaksi penjualan',
                page: const ReceiptPage(),
              ),
              _MenuItem(
                icon: Icons.square_foot_rounded,
                iconBg: const Color(0xFFFAF5FF),
                iconColor: const Color(0xFF9333EA),
                title: 'Informasi Satuan (UOM)',
                subtitle: 'Daftar satuan konversi produk',
                page: const UomPage(),
              ),
            ], context),
            const SizedBox(height: 18),
          ],

          // Section 2: Keuangan & Laporan
          _sectionHeader('KEUANGAN & LAPORAN'),
          _groupedCard([
            if (role == 'admin')
              _MenuItem(
                icon: Icons.local_offer_rounded,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFF9A681A),
                title: 'Manajemen Promo',
                subtitle: 'Diskon dan promo per produk / global',
                page: const PromoPage(),
              ),
            if (role != 'gudang')
              _MenuItem(
                icon: Icons.analytics_rounded,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: const Color(0xFF2563EB),
                title: 'Analitik Penjualan',
                subtitle: 'Top produk terlaris & slow-moving',
                page: const AnalyticsPage(),
              ),
            if (role != 'gudang')
              _MenuItem(
                icon: Icons.insights_rounded,
                iconBg: const Color(0xFFEAF2E8),
                iconColor: const Color(0xFF315C45),
                title: 'Laporan Penjualan & Laba',
                subtitle: 'Ringkasan omset harian, bulanan & profit',
                page: const ReportPage(),
              ),
            if (role == 'admin' || role == 'gudang')
              _MenuItem(
                icon: Icons.account_balance_wallet_rounded,
                iconBg: const Color(0xFFFFF6E4),
                iconColor: const Color(0xFF9A681A),
                title: 'Hutang Supplier',
                subtitle: 'Monitoring jatuh tempo tagihan supplier',
                page: const DebtPage(),
              ),
            if (role == 'admin')
              _MenuItem(
                icon: Icons.upload_file_rounded,
                iconBg: const Color(0xFFEEEAE0),
                iconColor: const Color(0xFF6D746C),
                title: 'Import Produk CSV',
                subtitle: 'Upload massal sku, harga, stok awal',
                page: const ImportPage(),
              ),
            if (role != 'gudang')
              _MenuItem(
                icon: Icons.account_balance_rounded,
                iconBg: const Color(0xFFEAF2E8),
                iconColor: const Color(0xFF315C45),
                title: 'Rekonsiliasi Kas',
                subtitle: 'Bandingkan uang fisik vs sistem',
                page: const CashReconcilePage(),
              ),
            if (role != 'gudang')
              _MenuItem(
                icon: Icons.picture_as_pdf_rounded,
                iconBg: const Color(0xFFFFF0ED),
                iconColor: const Color(0xFFB83A32),
                title: 'Laporan PDF',
                subtitle: 'Cetak penjualan atau hutang',
                page: const PdfReportPage(),
              ),
            if (role == 'admin')
              _MenuItem(
                icon: Icons.history_rounded,
                iconBg: const Color(0xFFF5F3EC),
                iconColor: const Color(0xFF242A25),
                title: 'Log Aktivitas',
                subtitle: 'Siapa ubah apa',
                page: const AuditPage(),
              ),
            if (role == 'admin')
              _MenuItem(
                icon: Icons.backup_rounded,
                iconBg: const Color(0xFFEAF2E8),
                iconColor: const Color(0xFF315C45),
                title: 'Backup Data',
                subtitle: 'Ekspor seluruh data toko ke file JSON',
                page: const _BackupItem(),
              ),
          ], context),
          const SizedBox(height: 18),

          // Section 3: Akun & Keamanan
          if (role == 'admin') ...[
            _sectionHeader('AKUN & PENGATURAN'),
            _groupedCard([
              _MenuItem(
                icon: Icons.manage_accounts_rounded,
                iconBg: const Color(0xFFEEEAE0),
                iconColor: const Color(0xFF6D746C),
                title: 'Pengguna & Akses',
                subtitle: 'Kelola kasir, gudang, dan password',
                page: const UserPage(),
              ),
            ], context),
            const SizedBox(height: 22),
          ],

          // Logout Action Tile
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  title: const Text('Keluar dari Akun',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  content: const Text(
                    'Anda akan diarahkan kembali ke layar masuk.',
                    style: TextStyle(color: Color(0xFF6D746C)),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal',
                          style: TextStyle(
                              color: Color(0xFF6D746C),
                              fontWeight: FontWeight.w600)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB83A32),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Keluar',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                await auth.logout();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (r) => false,
                  );
                }
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0ED),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1D1C9)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.logout_rounded,
                      color: Color(0xFFB83A32), size: 20),
                  SizedBox(width: 12),
                  Text(
                    'Keluar / Ganti Akun',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: Color(0xFFB83A32),
                    ),
                  ),
                  Spacer(),
                  Icon(Icons.chevron_right_rounded,
                      color: Color(0xFFF87171), size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Footnote
          const Center(
            child: Text(
              'Warungku POS · Versi 1.0.0',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF92978F)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFF92978F),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _groupedCard(List<_MenuItem> items, BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E1D6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x040F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            InkWell(
              borderRadius: BorderRadius.vertical(
                top: i == 0 ? const Radius.circular(18) : Radius.zero,
                bottom: i == items.length - 1
                    ? const Radius.circular(18)
                    : Radius.zero,
              ),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => items[i].page)),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: items[i].iconBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(items[i].icon,
                          color: items[i].iconColor, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF242A25),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6D746C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: Color(0xFFC9C3B5), size: 20),
                  ],
                ),
              ),
            ),
            if (i < items.length - 1)
              const Padding(
                padding: EdgeInsets.only(left: 70, right: 16),
                child: Divider(height: 1, color: Color(0xFFEEEAE0)),
              ),
          ],
        ],
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget page;

  _MenuItem({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.page,
  });
}

class _BackupItem extends StatefulWidget {
  const _BackupItem();
  @override
  State<_BackupItem> createState() => _BackupItemState();
}

class _BackupItemState extends State<_BackupItem> {
  bool _working = false;
  String? _lastSavedPath;

  Future<void> _export() async {
    setState(() => _working = true);
    try {
      final path = await BackupService.export(context);
      if (mounted) {
        setState(() {
          _working = false;
          _lastSavedPath = path;
        });
        _showSaved(path);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _working = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal backup: $e'),
            backgroundColor: const Color(0xFFB83A32),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showSaved(String path) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFEAF2E8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF315C45)),
        ),
        title: const Text('Backup Tersimpan',
            style: TextStyle(
                fontWeight: FontWeight.w800, color: Color(0xFF173626))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'File JSON sudah dibuat.',
              style: TextStyle(color: Color(0xFF173626), fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: const Color(0xFF315C45).withOpacity(0.2)),
              ),
              child: Text(
                path,
                style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: Color(0xFF173626)),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Backup Data Toko',
            style: TextStyle(
                fontWeight: FontWeight.w800, color: Color(0xFF242A25))),
        actions: [
          IconButton(
            onPressed: _working ? null : _export,
            icon: _working
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.download_rounded, color: Color(0xFF242A25)),
            tooltip: 'Unduh file backup',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tersimpan di',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92978F)),
              ),
              const SizedBox(height: 6),
              if (_lastSavedPath != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2E8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFF315C45).withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('File terakhir',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF315C45))),
                      const SizedBox(height: 4),
                      Text(
                        _lastSavedPath!,
                        style: const TextStyle(
                            fontSize: 12,
                            fontFamily: 'monospace',
                            color: Color(0xFF173626)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'Catatan',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF242A25)),
              ),
              const SizedBox(height: 8),
              const _InfoRow(
                  icon: Icons.data_object,
                  text:
                      'Backup berisi: produk, kategori, satuan, supplier, PO, stok, penjualan, retur, rekonsiliasi kas, log aktivitas.'),
              const _InfoRow(
                  icon: Icons.schedule,
                  text:
                      'Format: file JSON per hari. Simpan di tempat yang mudah kamu temukan.'),
              const _InfoRow(
                  icon: Icons.lock_clock,
                  text:
                      'Backup tidak otomatis. Tekan tombol unduh setiap kali kamu ingin menyimpan salinan data.'),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6D746C)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF6D746C)))),
        ],
      ),
    );
  }
}

/// Exports the full Warungku dataset to a JSON file on the device.
class BackupService {
  static Future<String> export(BuildContext context) async {
    // Use HttpClient.get to pull the JSON backup payload, then write it to the
    // app's external documents directory and return the absolute path.
    final jsonPayload = await HttpClient.get('/backup', includeToken: true);
    final jsonText = convert.jsonEncode(jsonPayload);
    final dir = await getApplicationDocumentsDirectory();
    final file = io.File(
        '${dir.path}/warungku-backup-${DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '')}.json');
    await file.writeAsString(jsonText);
    return file.path;
  }
}
