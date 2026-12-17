import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../data/services/services.dart';
import '../../../core/utils.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  Map<String, dynamic>? salesData;
  Map<String, dynamic>? productData;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String? error;

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        AnalyticsService.getSalesAnalytics(),
        AnalyticsService.getProductAnalytics(),
      ]);
      if (!mounted) return;
      setState(() {
        salesData = results[0];
        productData = results[1];
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString().replaceAll('Exception: ', '');
        loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() {
      loading = true;
      error = null;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final products = (productData?['topProducts'] as List?) ?? const [];
    final maxQty =
        products.isEmpty ? 1.0 : (products.first['qty'] as num).toDouble();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EC),
      appBar: AppBar(
        title: const Text('Analitik Penjualan',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.3)),
        backgroundColor: const Color(0xFFF5F3EC),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
              tooltip: 'Muat ulang',
              onPressed: loading ? null : _refresh,
              icon: const Icon(Icons.refresh_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off_outlined,
                        size: 36, color: AppColors.textSecondary),
                    const SizedBox(height: 12),
                    Text(error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi')),
                  ]),
                ))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  children: [
                    if (salesData != null) _summaryCard(salesData!),
                    const SizedBox(height: 28),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('PERFORMA PRODUK',
                                    style: TextStyle(
                                        fontSize: 10,
                                        letterSpacing: 1.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF8C8B7E))),
                                SizedBox(height: 5),
                                Text('Paling laris',
                                    style: TextStyle(
                                        fontSize: 23,
                                        height: 1.1,
                                        letterSpacing: -0.7,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF19392B))),
                              ]),
                          if (products.isNotEmpty)
                            Text('${products.length} produk',
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF77786F))),
                        ]),
                    const SizedBox(height: 14),
                    if (products.isEmpty)
                      Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18)),
                          child: const Text(
                              'Belum ada penjualan di periode ini',
                              style: TextStyle(color: AppColors.textSecondary)))
                    else
                      Container(
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFEAE8DF))),
                        child: Column(children: [
                          for (var i = 0; i < products.length; i++)
                            _productRow(products[i], i, maxQty, products.length)
                        ]),
                      ),
                  ],
                ),
    );
  }

  Widget _summaryCard(Map<String, dynamic> data) {
    final summary = data['summary'] as Map<String, dynamic>;
    return Container(
      padding: const EdgeInsets.fromLTRB(21, 20, 21, 19),
      decoration: BoxDecoration(
          color: const Color(0xFF173B2C),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1A173B2C), blurRadius: 18, offset: Offset(0, 8))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
              child: Text('RINGKASAN PENJUALAN',
                  style: TextStyle(
                      color: Color(0xFFCDD9C8),
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700))),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.circle, size: 6, color: Color(0xFFD8BD79)),
                SizedBox(width: 6),
                Text('Ringkasan',
                    style: TextStyle(color: Colors.white, fontSize: 10))
              ])),
        ]),
        const SizedBox(height: 18),
        const Text('Total omzet',
            style: TextStyle(color: Color(0xFFCDD9C8), fontSize: 13)),
        const SizedBox(height: 4),
        FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('Rp ${AppUtils.formatCurrency(summary['total'])}',
                style: const TextStyle(
                    color: Color(0xFFFFFDF6),
                    fontWeight: FontWeight.w700,
                    fontSize: 32,
                    letterSpacing: -1.1))),
        const SizedBox(height: 18),
        Container(height: 1, color: Colors.white.withOpacity(0.16)),
        const SizedBox(height: 13),
        Row(children: [
          const Icon(Icons.receipt_long_outlined,
              size: 17, color: Color(0xFFD8BD79)),
          const SizedBox(width: 8),
          const Text('Transaksi tercatat',
              style: TextStyle(color: Color(0xFFCDD9C8), fontSize: 12)),
          const Spacer(),
          Text('${summary['txCount']}',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15))
        ]),
      ]),
    );
  }

  Widget _productRow(dynamic product, int index, double maxQty, int count) {
    final qty = (product['qty'] as num).toDouble();
    final rankColor = index == 0
        ? const Color(0xFFB8964B)
        : index == 1
            ? const Color(0xFF83958A)
            : index == 2
                ? const Color(0xFFB47B57)
                : const Color(0xFFEFEFEA);
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              width: 29,
              height: 29,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: rankColor, borderRadius: BorderRadius.circular(9)),
              child: Text('${index + 1}',
                  style: TextStyle(
                      color: index < 3 ? Colors.white : const Color(0xFF64665F),
                      fontSize: 12,
                      fontWeight: FontWeight.w700))),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('${product['name']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF262A25))),
                const SizedBox(height: 6),
                Text('${qty.toInt()} terjual',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF77786F))),
              ])),
          const SizedBox(width: 8),
          Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('Rp ${AppUtils.formatCurrency(product['revenue'])}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF244B38)))),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: (qty / maxQty).clamp(0.0, 1.0),
                minHeight: 3,
                backgroundColor: const Color(0xFFF0EFE9),
                valueColor: AlwaysStoppedAnimation(index == 0
                    ? const Color(0xFFB8964B)
                    : const Color(0xFF315C45)))),
        if (index < count - 1)
          const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Divider(height: 1, color: Color(0xFFF0EFE9))),
      ]),
    );
  }
}
