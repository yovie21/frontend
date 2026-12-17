import 'package:flutter/material.dart';
import '../../core/constants.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/utils.dart';
import '../../../providers/gudang_provider.dart';
import '../widgets/modern_widgets.dart';
import '../widgets/camera_scanner_page.dart';

class StockOpnamePage extends StatefulWidget {
  const StockOpnamePage(
      {super.key, this.kulakanOnly = false, this.initialProductId});
  final bool kulakanOnly;
  final int? initialProductId;

  @override
  State<StockOpnamePage> createState() => _StockOpnamePageState();
}

class _StockOpnamePageState extends State<StockOpnamePage> {
  Widget _priceInfo(String label, double amount) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary)),
            Text(AppUtils.formatCurrency(amount),
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );

  final _searchCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  String _stockFilter = 'Semua';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final gudang = context.read<GudangProvider>();
      await gudang.fetchProducts(forceRefresh: widget.kulakanOnly);
      if (!mounted || widget.initialProductId == null) return;
      for (final product in gudang.products) {
        if (product.id == widget.initialProductId) {
          _showAdjustDialog(product.id, product.name, product.stock,
              currentCost: product.costPrice,
              currentPrice: product.price,
              purchaseOnly: true);
          break;
        }
      }
    });
  }

  void _showAdjustDialog(int productId, String name, int currentStock,
      {double? currentCost, double? currentPrice, bool purchaseOnly = false}) {
    final qtyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final costCtrl = TextEditingController(
        text: purchaseOnly && currentCost != null
            ? currentCost.round().toString()
            : '');
    final priceCtrl = TextEditingController(
        text: currentPrice == null ? '' : currentPrice.round().toString());

    showDialog(
      context: context,
      builder: (ctx) {
        bool isSaving = false;
        bool isPurchase = purchaseOnly;
        String? formError;
        return StatefulBuilder(
          builder: (ctx, setM) => AlertDialog(
            scrollable: true,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(purchaseOnly ? 'Catat Kulakan' : 'Koreksi Stok',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (purchaseOnly) ...[
                  _priceInfo('Harga beli lama', currentCost ?? 0),
                  _priceInfo('Harga jual lama', currentPrice ?? 0),
                  const SizedBox(height: 8),
                ],
                Text('Stok saat ini: $currentStock',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                if (!purchaseOnly) ...[
                  const SizedBox(height: 4),
                  const Text(
                      'Jumlah + menambah stok, jumlah - mengurangi stok.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                ],
                const SizedBox(height: 16),
                if (purchaseOnly)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Kulakan pasar / swalayan'),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Koreksi stok'),
                  ),
                if (isPurchase) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Harga tersimpan: beli dan jual. Isi harga beli saat ini; harga jual boleh disesuaikan.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: costCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      CurrencyInputFormatter()
                    ],
                    decoration: const InputDecoration(
                        labelText: 'Harga beli per barang', prefixText: 'Rp '),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      CurrencyInputFormatter()
                    ],
                    decoration: const InputDecoration(
                        labelText: 'Harga jual baru', prefixText: 'Rp '),
                  ),
                ],
                if (formError != null) ...[
                  const SizedBox(height: 12),
                  Text(formError!,
                      style: const TextStyle(color: Color(0xFFB91C1C))),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: purchaseOnly
                          ? 'Jumlah barang dibeli'
                          : 'Perubahan stok (+/-)',
                      hintText: purchaseOnly ? 'Contoh: 1' : 'Contoh: -1',
                      prefixIcon: const Icon(Icons.compare_arrows)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Catatan Penyesuaian',
                      prefixIcon: Icon(Icons.edit_note)),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ModernButton(
                text: 'Simpan',
                isLoading: isSaving,
                onPressed: isSaving
                    ? null
                    : () async {
                        final qty = int.tryParse(qtyCtrl.text) ?? 0;
                        final unitCost = isPurchase
                            ? AppUtils.parseCurrency(costCtrl.text)
                            : null;
                        final salePrice = isPurchase
                            ? AppUtils.parseCurrency(priceCtrl.text)
                            : null;
                        if (qty == 0) {
                          setM(() => formError = 'Masukkan jumlah stok.');
                          return;
                        }
                        if (isPurchase && qty < 0) {
                          setM(() =>
                              formError = 'Jumlah kulakan harus lebih dari 0.');
                          return;
                        }
                        if (isPurchase && (unitCost == null || unitCost <= 0)) {
                          setM(() =>
                              formError = 'Masukkan harga beli yang valid.');
                          return;
                        }
                        if (isPurchase &&
                            (salePrice == null || salePrice <= 0)) {
                          setM(() =>
                              formError = 'Masukkan harga jual yang valid.');
                          return;
                        }
                        setM(() {
                          isSaving = true;
                          formError = null;
                        });
                        final gudang = context.read<GudangProvider>();
                        final ok = await gudang.adjustStock(productId, qty,
                            note: noteCtrl.text.trim(),
                            unitCost: unitCost,
                            salePrice: salePrice);

                        if (!ctx.mounted) return;
                        if (ok) {
                          Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Berhasil disimpan')),
                            );
                          }
                        } else {
                          setM(() {
                            isSaving = false;
                            formError = gudang.errorMessage ??
                                'Gagal menyimpan. Periksa data lalu coba lagi.';
                          });
                        }
                      },
              ),
            ],
          ),
        );
      },
    );
  }

  void _lookupKulakanBarcode(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) return;
    final gudang = context.read<GudangProvider>();
    for (final product in gudang.products) {
      if (product.barcode?.trim() == code || product.sku.trim() == code) {
        _barcodeCtrl.clear();
        _showAdjustDialog(product.id, product.name, product.stock,
            currentCost: product.costPrice,
            currentPrice: product.price,
            purchaseOnly: true);
        return;
      }
    }
    _searchCtrl.text = code;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Barcode $code belum terdaftar. Produk perlu ditambahkan dulu.')),
    );
  }

  Future<void> _scanKulakan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
          builder: (_) =>
              const CameraScannerPage(title: 'Scan Barang Kulakan')),
    );
    if (!mounted || code == null) return;
    _lookupKulakanBarcode(code);
  }

  @override
  Widget build(BuildContext context) {
    final gudang = context.watch<GudangProvider>();
    final totalProduk = gudang.products.length;
    final totalStok = gudang.products.fold(0, (sum, p) => sum + p.stock);
    final habisCount = gudang.products.where((p) => p.stock == 0).length;
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredProducts = gudang.products.where((p) {
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query);
      final matchesFilter = switch (_stockFilter) {
        'Habis' => p.stock == 0,
        'Stok rendah' => p.stock > 0 && p.stock <= p.minStock,
        _ => true,
      };
      return matchesQuery && matchesFilter;
    }).toList();

    if (widget.kulakanOnly) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: const Text('Kulakan Barang',
              style: TextStyle(fontWeight: FontWeight.w800)),
          centerTitle: false,
        ),
        body: gudang.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(.08),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.shopping_basket_rounded,
                                  color: AppColors.primary, size: 26),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${filteredProducts.length} produk',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16)),
                                    const SizedBox(height: 3),
                                    const Text(
                                        'Pilih produk untuk mencatat barang kulakan',
                                        style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: (_) => setState(() {}),
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText: 'Cari nama, SKU, atau barcode',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon: _searchCtrl.text.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Hapus pencarian',
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() {});
                                          },
                                          icon: const Icon(Icons.close_rounded),
                                        ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 52,
                              width: 52,
                              child: IconButton.filled(
                                tooltip: 'Pindai barcode',
                                onPressed: _scanKulakan,
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                ),
                                icon: const Icon(Icons.qr_code_scanner_rounded),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _barcodeCtrl,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Atau ketik barcode scanner USB',
                            prefixIcon: const Icon(Icons.barcode_reader),
                            suffixIcon: _barcodeCtrl.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Cari barcode',
                                    onPressed: () => _lookupKulakanBarcode(
                                        _barcodeCtrl.text),
                                    icon:
                                        const Icon(Icons.arrow_forward_rounded),
                                  ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: _lookupKulakanBarcode,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filteredProducts.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.search_off_rounded,
                                      size: 42,
                                      color: AppColors.textSecondary
                                          .withOpacity(.6)),
                                  const SizedBox(height: 12),
                                  const Text('Produk tidak ditemukan',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16)),
                                  const SizedBox(height: 4),
                                  const Text(
                                      'Coba kata kunci atau barcode lain.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: filteredProducts.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 9),
                            itemBuilder: (context, index) {
                              final p = filteredProducts[index];
                              final lowStock = p.stock <= p.minStock;
                              return Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => _showAdjustDialog(
                                      p.id, p.name, p.stock,
                                      currentCost: p.costPrice,
                                      currentPrice: p.price,
                                      purchaseOnly: true),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withOpacity(.08),
                                            borderRadius:
                                                BorderRadius.circular(13),
                                          ),
                                          child: const Icon(
                                              Icons.inventory_2_outlined,
                                              color: AppColors.primary),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(p.name,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14)),
                                              const SizedBox(height: 7),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 4,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Text('Stok ${p.stock}',
                                                      style: TextStyle(
                                                          color: lowStock
                                                              ? const Color(
                                                                  0xFF8B611D)
                                                              : AppColors
                                                                  .textSecondary,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600)),
                                                  Text('·',
                                                      style: TextStyle(
                                                          color: AppColors
                                                              .textSecondary)),
                                                  Text(
                                                      'Beli ${AppUtils.formatCurrency(p.costPrice)}',
                                                      style: const TextStyle(
                                                          color: AppColors
                                                              .textSecondary,
                                                          fontSize: 12)),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton.filled(
                                          tooltip: 'Tambah kulakan',
                                          onPressed: () => _showAdjustDialog(
                                              p.id, p.name, p.stock,
                                              currentCost: p.costPrice,
                                              currentPrice: p.price,
                                              purchaseOnly: true),
                                          style: IconButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            minimumSize: const Size(42, 42),
                                          ),
                                          icon: const Icon(Icons.add_rounded),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Stok Opname Gudang',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => gudang.fetchProducts(),
        child: gudang.isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  // Luxury Executive Summary Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.primary,
                          Color(0xFF315C45),
                          Color(0xFF0D281C)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x300F3826),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.warehouse_rounded,
                                  color: Color(0xFFB8964B), size: 22),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'MONITORING INVENTARIS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB8964B),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Total Produk',
                                      style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$totalProduk SKU',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                                width: 1,
                                height: 35,
                                color: Colors.white.withOpacity(0.15)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Total Qty Unit',
                                      style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$totalStok Pcs',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ),
                            if (habisCount > 0) ...[
                              Container(
                                  width: 1,
                                  height: 35,
                                  color: Colors.white.withOpacity(0.15)),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Stok Habis',
                                        style: TextStyle(
                                            color: Color(0xFFFCA5A5),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$habisCount SKU',
                                      style: const TextStyle(
                                          color: Color(0xFFFCA5A5),
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'DAFTAR STOK BARANG',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari nama produk atau SKU',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filter in ['Semua', 'Stok rendah', 'Habis'])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(filter),
                              selected: _stockFilter == filter,
                              onSelected: (_) =>
                                  setState(() => _stockFilter = filter),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (filteredProducts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: Text('Produk tidak ditemukan')),
                    )
                  else
                    ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: filteredProducts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) {
                        final p = filteredProducts[i];
                        final habis = p.stock == 0;
                        final low = !habis && p.stock <= p.minStock;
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
                                        : (low
                                            ? [
                                                AppColors.warnBg,
                                                const Color(0xFFFEF3C7)
                                              ]
                                            : [
                                                const Color(0xFFF0FDF4),
                                                const Color(0xFFDCFCE7)
                                              ]),
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: habis
                                        ? const Color(0xFFF1D1C9)
                                        : (low
                                            ? const Color(0xFFFDE68A)
                                            : const Color(0xFFBBF7D0)),
                                  ),
                                ),
                                child: Icon(
                                  Icons.warehouse_rounded,
                                  color: habis
                                      ? AppColors.statusError
                                      : (low
                                          ? AppColors.statusWarning
                                          : AppColors.primary),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.5,
                                            color: AppColors.textPrimary)),
                                    const SizedBox(height: 4),
                                    Text(
                                        'SKU: ${p.sku} · ${habis ? 'Habis' : 'Stok ${p.stock}'}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: habis
                                                ? AppColors.statusError
                                                : AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _showAdjustDialog(p.id, p.name, p.stock),
                                icon: const Icon(Icons.tune_rounded, size: 16),
                                label: const Text('Sesuaikan'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
      ),
    );
  }
}
