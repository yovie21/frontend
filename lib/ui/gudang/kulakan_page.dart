import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../core/barcode_scanner_helper.dart';
import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../data/models/models.dart';
import '../../providers/gudang_provider.dart';

/// Per-barang rencana kulakan (belanja) yang dihitung otomatis.
class _PlanItem {
  final Product product;
  int qty; // jumlah beli, bisa diubah user
  double cost; // harga beli per barang, bisa diubah user
  _PlanItem(this.product, {required this.qty, required this.cost});
  double get subtotal => qty * cost;
}

class KulakanPage extends StatefulWidget {
  const KulakanPage({super.key});

  @override
  State<KulakanPage> createState() => _KulakanPageState();
}

class _KulakanPageState extends State<KulakanPage> {
  final Map<int, _PlanItem> _plan = {};
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GudangProvider>().fetchProducts(forceRefresh: true);
      context.read<GudangProvider>().fetchStockReport();
    });
  }

  /// Jumlah beli yang disarankan: cukup untuk mencapai stok minimum;
  /// barang habis minimal 1 pcs.
  int _suggestedQty(Product p) {
    final need = p.minStock - p.stock;
    if (need > 0) return need;
    return p.stock == 0 ? 1 : 0;
  }

  void _add(Product p) => setState(() =>
      _plan[p.id] = _PlanItem(p, qty: _suggestedQty(p), cost: p.costPrice));

  void _remove(int id) => setState(() => _plan.remove(id));

  void _setQty(int id, int qty) => setState(() {
        final it = _plan[id];
        if (it != null) it.qty = qty.clamp(0, 1 << 20);
      });

  void _setCost(int id, double cost) => setState(() {
        final it = _plan[id];
        if (it != null) it.cost = cost;
      });

  int get totalItems => _plan.values.fold(0, (s, p) => s + p.qty);
  double get totalModal => _plan.values.fold(0.0, (s, p) => s + p.subtotal);

  Future<void> _scanBarcode(BuildContext context) async {
    final code = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const _KulakanScannerPage(),
      ),
    );
    if (code is! String || code.isEmpty) return;
    if (!context.mounted) return;
    final g = context.read<GudangProvider>();
    final found = g.products.where((p) => p.barcode == code).firstOrNull;
    if (found == null) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(height: 6),
            Text(
                'Barcode $code tidak ditemukan. Tambahkan ke daftar produk terlebih dahulu.'),
          ]),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    setState(() {
      _plan[found.id] =
          _PlanItem(found, qty: _suggestedQty(found), cost: found.costPrice);
    });
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final g = context.watch<GudangProvider>();
    final q = _query.trim().toLowerCase();
    // Restock = barang habis/menipis yang match search (kalau ada query).
    // Kalau ada query tapi tidak match restock, tampilkan semua produk yang match.
    final restockBase = g.products.where((p) => p.stock <= p.minStock).toList()
      ..sort((a, b) {
        final ca = a.stock == 0 ? 0 : 1;
        final cb = b.stock == 0 ? 0 : 1;
        if (ca != cb) return ca - cb; // habis dulu
        return b.stock - a.stock; // yang menipis berat dulu
      });
    final restock = q.isEmpty
        ? restockBase
        : g.products.where((p) => p.name.toLowerCase().contains(q)).toList()
      ..sort((a, b) {
        final ca = a.stock == 0 ? 0 : 1;
        final cb = b.stock == 0 ? 0 : 1;
        if (ca != cb) return ca - cb;
        return b.stock - a.stock;
      });
    final inPlan = _plan.isNotEmpty;
    final hasSearch = q.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Belanja Kulakan',
            style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.background,
        centerTitle: false,
        actions: [
          if (inPlan)
            TextButton(
                onPressed: () => setState(() => _plan.clear()),
                child: const Text('Kosongkan')),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Panel ringkasan yang selalu terlihat
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: inPlan
                  ? const LinearGradient(
                      colors: [Color(0xFF0A2A1B), Color(0xFF145236)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: inPlan ? null : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: inPlan
                      ? const Color(0xFFB8964B).withOpacity(0.4)
                      : AppColors.border),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x220A2A1B),
                    blurRadius: 18,
                    offset: Offset(0, 8)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: inPlan
                        ? Colors.white.withOpacity(0.14)
                        : AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.local_atm_rounded,
                    color: inPlan ? Colors.white : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MODAL KULAKAN',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                          color: inPlan
                              ? const Color(0xFFF6E05E)
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Rp ${AppUtils.formatCurrency(totalModal)}',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                            color:
                                inPlan ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$totalItems item · ${_plan.length} produk',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: inPlan
                              ? Colors.white.withOpacity(0.75)
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (inPlan)
                  FilledButton.icon(
                    onPressed: () {
                      setState(() => _plan.clear());
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content:
                              Text('Daftar kosong. Mulai lagi kapan saja.')));
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Kosongkan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
              ],
            ),
          ),

          // Tombol scan barcode
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: OutlinedButton.icon(
              onPressed: () => _scanBarcode(context),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
              label: const Text('Scan Barcode Kulakan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Search field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                prefixIconColor: AppColors.textMuted,
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => setState(() => _query = ''),
                      )
                    : null,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                ),
                filled: true,
                fillColor: AppColors.surface,
              ),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(height: 8),

          if (restock.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hasSearch ? 'Hasil Pencarian' : 'Butuh Restock',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary),
                  ),
                  Text(
                    hasSearch
                        ? '${restock.length} hasil'
                        : '${restock.length} produk',
                    style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),

          Expanded(
            child: restock.isEmpty && !inPlan
                ? hasSearch
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: const BoxDecoration(
                                  color: AppColors.warnBg,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.search_off_rounded,
                                    color: AppColors.warnFg, size: 36),
                              ),
                              const SizedBox(height: 16),
                              const Text('Tidak ditemukan',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary)),
                              const SizedBox(height: 6),
                              const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 40),
                                  child: Text(
                                      'Coba kata kunci lain atau cek ejaan.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: AppColors.textSecondary,
                                          height: 1.45))),
                            ],
                          ),
                        ),
                      )
                    : Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                  color: AppColors.successBg,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppColors.successFg
                                          .withOpacity(0.25))),
                              child: const Icon(Icons.verified_rounded,
                                  color: AppColors.successFg, size: 40),
                            ),
                            const SizedBox(height: 16),
                            const Text('Semua stok aman',
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary)),
                            const SizedBox(height: 6),
                            const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 40),
                                child: Text(
                                    'Tidak ada barang habis atau menipis. Muat ulang jika stok berubah.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        height: 1.45))),
                          ],
                        ),
                      )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: restock.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (c, i) => _productCard(restock[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(Product p) {
    final item = _plan[p.id];
    final outOfStock = p.stock == 0;
    return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: item != null
                        ? AppColors.primary.withOpacity(0.35)
                        : AppColors.border,
                    width: item != null ? 1.4 : 1),
                boxShadow: item != null
                    ? [
                        BoxShadow(
                            color: AppColors.primary.withOpacity(0.10),
                            blurRadius: 12,
                            offset: const Offset(0, 4))
                      ]
                    : null),
            child: item == null
                ? Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                            color: outOfStock
                                ? AppColors.alertBg
                                : AppColors.warnBg,
                            borderRadius: BorderRadius.circular(13)),
                        child: Icon(
                            outOfStock
                                ? Icons.remove_circle_outline_rounded
                                : Icons.trending_down_rounded,
                            color: outOfStock
                                ? AppColors.alertFg
                                : AppColors.warnFg,
                            size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: AppColors.textPrimary)),
                            const SizedBox(height: 4),
                            Text(
                              outOfStock
                                  ? 'Habis · min ${p.minStock} · beli Rp ${AppUtils.formatCurrency(p.costPrice)}'
                                  : 'Stok ${p.stock} · min ${p.minStock} · beli Rp ${AppUtils.formatCurrency(p.costPrice)}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Tambah ke rencana',
                        onPressed: () => _add(p),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(42, 42),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.add_shopping_cart_rounded,
                            size: 20),
                      ),
                    ],
                  )
                : _editable(item)));
  }

  /// Bagian kartu setelah item ditambahkan: input qty + harga beli + subtotal.
  Widget _editable(_PlanItem it) {
    final p = it.product;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.check_rounded,
                  color: AppColors.successFg, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(
              p.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: AppColors.textPrimary),
            )),
            IconButton(
                tooltip: 'Hapus',
                onPressed: () => _remove(p.id),
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textMuted, size: 20)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Jumlah (pcs)',
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Kurang 1',
                        onPressed: () => _setQty(p.id, it.qty - 1),
                        icon: const Icon(Icons.remove_rounded, size: 18),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(40, 40),
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Center(
                          child: Text('${it.qty}',
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Tambah 1',
                        onPressed: () => _setQty(p.id, it.qty + 1),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(40, 40),
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Pakai saran',
                        onPressed: () => _setQty(p.id, _suggestedQty(p)),
                        icon: const Icon(Icons.bolt_rounded, size: 18),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(40, 40),
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Harga beli (Rp)',
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    key: ValueKey('cost_${p.id}_${it.cost}'),
                    controller:
                        TextEditingController(text: it.cost.round().toString()),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9]'))
                    ],
                    onChanged: (v) =>
                        _setCost(p.id, double.tryParse(v) ?? it.cost),
                    decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(vertical: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Subtotal',
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
            Text(
              'Rp ${AppUtils.formatCurrency(it.subtotal)}',
              style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 15),
            ),
          ],
        ),
      ],
    );
  }
}

class _KulakanScannerPage extends StatefulWidget {
  const _KulakanScannerPage();

  @override
  State<_KulakanScannerPage> createState() => _KulakanScannerPageState();
}

class _KulakanScannerPageState extends State<_KulakanScannerPage> {
  final MobileScannerController _controller = createRetailScannerController();
  bool _isScanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned) return;
    final code = extractRetailBarcode(capture);
    if (code != null) {
      _isScanned = true;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan Barcode Kulakan',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_outlined,
                            color: Colors.redAccent, size: 32),
                      ),
                      const SizedBox(height: 16),
                      const Text('Izin Kamera Diperlukan',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(
                        'Kamera tidak dapat diakses. Periksa izin kamera di pengaturan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.7), height: 1.4),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Overlay
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    colors: [Colors.transparent, Colors.black54],
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white70, width: 3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        'Arahkan ke barcode produk',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
