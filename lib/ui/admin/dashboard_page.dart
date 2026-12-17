import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../data/services/services.dart';

class DashboardPage extends StatefulWidget {
  final ValueChanged<int>? onNavigate;
  final ValueChanged<int>? onStockFilter;
  const DashboardPage({super.key, this.onNavigate, this.onStockFilter});

  @override
  State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _loading = true;
  String? _error;
  double omzet = 0;
  double omzetKotor = 0;
  double totalDiskon = 0;
  double hppEstimasi = 0;
  double labaKotorEstimasi = 0;
  int txCount = 0;
  int habis = 0;
  int menipis = 0;
  int hutang = 0;
  DateTime? _lastUpdated;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    refreshData(showSpinner: true);
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) refreshData(showSpinner: false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      refreshData(showSpinner: false);
    }
  }

  Future<void> refreshData({bool showSpinner = false}) async {
    if (mounted) {
      setState(() {
        _loading = showSpinner;
        _error = null;
      });
    }
    try {
      final data = await DashboardService.getSummary();
      if (!mounted) return;
      setState(() {
        omzet = (data['omzetBersih'] as num?)?.toDouble() ?? 0;
        omzetKotor = (data['omzetKotor'] as num?)?.toDouble() ?? 0;
        totalDiskon = (data['totalDiskon'] as num?)?.toDouble() ?? 0;
        hppEstimasi = (data['hppEstimasi'] as num?)?.toDouble() ?? 0;
        labaKotorEstimasi =
            (data['labaKotorEstimasi'] as num?)?.toDouble() ?? 0;
        txCount = (data['txCount'] as num?)?.toInt() ?? 0;
        habis = (data['habis'] as num?)?.toInt() ?? 0;
        menipis = (data['menipis'] as num?)?.toInt() ?? 0;
        hutang = (data['hutang'] as num?)?.toInt() ?? 0;
        _lastUpdated = DateTime.now();
        _loading = false;
      });
      _animController.forward(from: 0.8);
    } catch (e) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
    }
  }

  Widget _quickAction(String label, IconData icon, int index,
          {Color tint = const Color(0xFF315C45)}) =>
      Expanded(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: widget.onNavigate == null
                ? null
                : () => widget.onNavigate!(index),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 84,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E1D6)),
                boxShadow: [
                  BoxShadow(
                      color: tint.withOpacity(0.10),
                      blurRadius: 10,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tint.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: tint, size: 22),
                  ),
                  const SizedBox(height: 10),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF242A25),
                          letterSpacing: 0.2)),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _summaryRow(String label, double value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                  color: highlight ? Colors.white : const Color(0xFFC9C3B5),
                  fontSize: highlight ? 13 : 12,
                  fontWeight: highlight ? FontWeight.w800 : FontWeight.w500,
                )),
          ),
          Text(
            '${value < 0 ? '-' : ''}Rp ${AppUtils.formatCurrency(value.abs().toInt())}',
            style: TextStyle(
              color: highlight ? const Color(0xFF6EE7B7) : Colors.white,
              fontSize: highlight ? 13 : 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color accentColor,
      {String? subtitle, VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accentColor.withOpacity(0.28)),
            boxShadow: [
              BoxShadow(
                  color: accentColor.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 5)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Color(0xFF6D746C),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style: TextStyle(
                            color: accentColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5)),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle,
                        style: TextStyle(
                            color: accentColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: Color(0xFF10251B),
            letterSpacing: -0.4,
          ),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF6D746C)),
            onPressed: () => refreshData(showSpinner: true),
            tooltip: 'Sinkronisasi Data',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => refreshData(showSpinner: false),
        color: const Color(0xFF244B38),
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (_loading)
                const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(
                        color: Color(0xFF145236),
                        backgroundColor: Color(0xFFE5EAE7),
                        minHeight: 2)),
              if (_error != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: Color(0xFFC2410C), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text('Data belum tersinkron: $_error',
                            style: const TextStyle(
                                color: Color(0xFF9A3412), fontSize: 12))),
                    TextButton(
                        onPressed: () => refreshData(showSpinner: true),
                        child: const Text('Coba lagi')),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Ringkasan hari ini',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF718078))),
                    ),
                    if (_lastUpdated != null)
                      Text(
                          'Diperbarui ${TimeOfDay.fromDateTime(_lastUpdated!).format(context)}',
                          style: const TextStyle(
                              fontSize: 10, color: Color(0xFF718078))),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0A2A1B), Color(0xFF145236)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFFB8964B).withOpacity(0.25),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF0A2A1B).withOpacity(0.16),
                        blurRadius: 20,
                        offset: const Offset(0, 8)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB8964B).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFB8964B).withOpacity(0.4),
                              width: 1,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.workspace_premium_rounded,
                                  size: 14, color: Color(0xFFF6E05E)),
                              SizedBox(width: 6),
                              Text(
                                'RINGKASAN PENJUALAN',
                                style: TextStyle(
                                  color: Color(0xFFF6E05E),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.trending_up_rounded,
                            color: Color(0xFF34D399),
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Omzet bersih hari ini',
                      style: TextStyle(
                        color: Color(0xFF92978F),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Rp ${AppUtils.formatCurrency(omzet.toInt())}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.2,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Total penjualan setelah diskon, sebelum dikurangi modal barang.',
                      style: TextStyle(
                        color: Color(0xFFC9C3B5),
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _summaryRow('Omzet kotor', omzetKotor),
                    _summaryRow('Diskon', -totalDiskon),
                    _summaryRow('HPP estimasi', -hppEstimasi),
                    const Divider(color: Color(0x33FFFFFF), height: 16),
                    _summaryRow('Laba kotor estimasi', labaKotorEstimasi,
                        highlight: true),
                    const SizedBox(height: 5),
                    const Text(
                      'Estimasi memakai harga modal produk saat ini; belum termasuk biaya operasional.',
                      style: TextStyle(
                        color: Color(0xFFC9C3B5),
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.receipt_rounded,
                              color: Color(0xFFCDD9C8), size: 15),
                          const SizedBox(width: 8),
                          Text(
                            '$txCount transaksi berhasil',
                            style: const TextStyle(
                              color: Color(0xFFCDD9C8),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Akses cepat',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF10251B))),
              const SizedBox(height: 11),
              Row(
                children: [
                  _quickAction('Produk', Icons.inventory_2_outlined, 1,
                      tint: const Color(0xFF244B38)),
                  const SizedBox(width: 10),
                  _quickAction('Kategori', Icons.category_outlined, 2,
                      tint: const Color(0xFFB8964B)),
                  const SizedBox(width: 10),
                  _quickAction('Menu', Icons.grid_view_rounded, 6,
                      tint: const Color(0xFF527A5D)),
                ],
              ),
              const SizedBox(height: 22),

              // Stock Critical Notice Banner (hanya tampil bila ada stok menipis/habis)
              if (habis > 0 || menipis > 0)
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    widget.onStockFilter?.call(habis > 0 ? 1 : 2);
                    widget.onNavigate?.call(1);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: habis > 0
                            ? [const Color(0xFFFFF1F2), const Color(0xFFFFE4E6)]
                            : [
                                const Color(0xFFFFF6E4),
                                const Color(0xFFFEF3C7)
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: habis > 0
                            ? const Color(0xFFFDA4AF)
                            : const Color(0xFFFCD34D),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            habis > 0
                                ? Icons.error_outline_rounded
                                : Icons.warning_amber_rounded,
                            color: habis > 0
                                ? const Color(0xFFE11D48)
                                : const Color(0xFF9A681A),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$habis produk habis · $menipis stok menipis',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                  color: habis > 0
                                      ? const Color(0xFF9F1239)
                                      : const Color(0xFF92400E),
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text('Ketuk untuk melihat daftar produk',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF6D746C),
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                habis > 0
                                    ? 'Perlu segera restock agar penjualan tidak terhambat'
                                    : 'Stok mendekati batas aman minimum',
                                style: TextStyle(
                                  color: habis > 0
                                      ? const Color(0xFFBE123C)
                                      : const Color(0xFF8B611D),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Section Heading
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  'Ringkasan Operasional',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF242A25),
                    letterSpacing: -0.3,
                  ),
                ),
              ),

              // Modern 2x2 Grid Stats
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.05,
                children: [
                  _statCard(
                    'Produk Habis',
                    habis.toString(),
                    Icons.inventory_2_outlined,
                    const Color(0xFFE11D48),
                    subtitle: 'Ketuk untuk lihat barang',
                    onTap: () {
                      widget.onStockFilter?.call(1);
                      widget.onNavigate?.call(1);
                    },
                  ),
                  _statCard(
                    'Stok Menipis',
                    menipis.toString(),
                    Icons.trending_down_rounded,
                    const Color(0xFF9A681A),
                    subtitle: 'Ketuk untuk lihat barang',
                    onTap: () {
                      widget.onStockFilter?.call(2);
                      widget.onNavigate?.call(1);
                    },
                  ),
                  _statCard(
                    'Hutang Supplier',
                    'Rp ${AppUtils.formatCurrency(hutang)}',
                    Icons.account_balance_wallet_outlined,
                    const Color(0xFF0284C7),
                    subtitle: 'PO Tempo',
                  ),
                  _statCard(
                    'Total Transaksi',
                    txCount.toString(),
                    Icons.point_of_sale_rounded,
                    const Color(0xFF315C45),
                    subtitle: 'Kasir aktif',
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
