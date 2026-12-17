import 'package:flutter/material.dart';
import '../../core/constants.dart';
import 'package:provider/provider.dart';
import '../../../providers/gudang_provider.dart';
import '../widgets/modern_widgets.dart';

class StockReportPage extends StatefulWidget {
  const StockReportPage({super.key});

  @override
  State<StockReportPage> createState() => _StockReportPageState();
}

class _StockReportPageState extends State<StockReportPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GudangProvider>().fetchStockReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gudang = context.watch<GudangProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            const Text(
              'Stok Menipis & Habis',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warnBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                '${gudang.lowStockProducts.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.warnFg,
                ),
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => gudang.fetchStockReport(),
        child: gudang.isLoading
            ? const Center(child: CircularProgressIndicator())
            : gudang.lowStockProducts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.successBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFCDD9C8)),
                          ),
                          child: const Icon(Icons.check_circle_rounded,
                              size: 36, color: AppColors.successFg),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Semua Stok Produk Aman!',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tidak ada produk yang perlu di-restock.',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    itemCount: gudang.lowStockProducts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) {
                      final p = gudang.lowStockProducts[i];
                      final habis = p.stock == 0;
                      return ModernCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: habis
                                      ? [
                                          AppColors.alertBg,
                                          const Color(0xFFFEE2E2)
                                        ]
                                      : [
                                          AppColors.warnBg,
                                          const Color(0xFFFEF3C7)
                                        ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: habis
                                      ? const Color(0xFFF1D1C9)
                                      : const Color(0xFFFDE68A),
                                ),
                              ),
                              child: Icon(
                                habis
                                    ? Icons.cancel_outlined
                                    : Icons.warning_amber_rounded,
                                color: habis
                                    ? AppColors.statusError
                                    : AppColors.statusWarning,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'SKU: ${p.sku}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: habis
                                    ? AppColors.alertBg
                                    : AppColors.warnBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: habis
                                      ? const Color(0xFFF1D1C9)
                                      : const Color(0xFFFDE68A),
                                ),
                              ),
                              child: Text(
                                habis
                                    ? 'Habis (0)'
                                    : 'Sisa ${p.stock} (Min: ${p.minStock})',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: habis
                                      ? AppColors.statusError
                                      : AppColors.warnFg,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
