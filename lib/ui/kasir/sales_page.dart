import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../../core/barcode_scanner_helper.dart';
import '../../../core/constants.dart';
import '../../../core/thermal_printer_service.dart';
import '../../../core/utils.dart';
import '../../../data/models/models.dart';
import '../../../data/services/services.dart';
import '../../../providers/kasir_provider.dart';
import '../widgets/camera_scanner_page.dart';

class SalesPage extends StatefulWidget {
  final bool isActive;
  const SalesPage({super.key, this.isActive = false});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> with WidgetsBindingObserver {
  static const _scanSound = MethodChannel('warungku/scanner_sound');
  static const Color _inkMuted = Color(0xFF555D55);

  final _searchCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final MobileScannerController _scanner = createRetailScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 250,
  );

  bool _handlingBarcode = false;
  bool _showCamera = true;
  String? _lastBarcode;
  DateTime? _lastBarcodeAt;
  List<Category> _categories = [];
  int? _selectedCategoryId;

  void _playScanBeep() {
    unawaited(_scanSound.invokeMethod<void>('beep').catchError((_) {}));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<KasirProvider>().fetchProducts();
      _loadCategories();
      _syncScanner();
    });
  }

  @override
  void didUpdateWidget(covariant SalesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        context.read<KasirProvider>().fetchProducts(forceRefresh: true);
      }
      _syncScanner();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _syncScanner();
  }

  void _syncScanner() {
    if (!mounted) return;
    if (widget.isActive &&
        _showCamera &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _scanner.start();
    } else {
      _scanner.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanner.dispose();
    _searchCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  void _onBarcodeDetect(BarcodeCapture capture) {
    if (_handlingBarcode || !widget.isActive) return;
    final code = extractRetailBarcode(capture);
    if (code == null) return;
    final now = DateTime.now();
    if (code == _lastBarcode &&
        now.difference(_lastBarcodeAt ?? DateTime(0)) <
            const Duration(seconds: 2)) {
      return;
    }
    _handlingBarcode = true;
    _lastBarcode = code;
    _lastBarcodeAt = now;
    HapticFeedback.mediumImpact();
    _scanBarcode(code).whenComplete(() {
      if (mounted) _handlingBarcode = false;
    });
  }

  Future<void> _openFullscreenScanner() async {
    await _scanner.stop();
    if (!mounted) return;
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const CameraScannerPage(title: 'Scan Barcode Barang'),
      ),
    );
    if (!mounted) return;
    _syncScanner();
    if (code != null && code.trim().isNotEmpty) {
      await _scanBarcode(code);
    }
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await CategoryService.getCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (e) {
      debugPrint('Category load error: $e');
    }
  }

  Future<void> _scanBarcode(String code) async {
    final cleanCode = code.trim();
    if (cleanCode.isEmpty) return;

    final kasir = context.read<KasirProvider>();
    Product? p = kasir.products
        .where((e) =>
            (e.barcode ?? '').trim() == cleanCode || e.sku.trim() == cleanCode)
        .firstOrNull;

    // Jika tidak ada di cache lokal, cari langsung ke server
    if (p == null) {
      try {
        final serverProducts =
            await ProductService.getProducts(query: cleanCode);
        p = serverProducts
                .where((e) =>
                    (e.barcode ?? '').trim() == cleanCode ||
                    e.sku.trim() == cleanCode)
                .firstOrNull ??
            (serverProducts.isNotEmpty ? serverProducts.first : null);
        if (p != null) {
          await kasir.fetchProducts(forceRefresh: true);
        }
      } catch (_) {}
    }

    if (!mounted) return;

    if (p != null) {
      if (p.productUoms != null && p.productUoms!.isNotEmpty) {
        _showUomSelectorModal(p);
      } else {
        final added = kasir.addToCart(p);
        if (!added) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Stok ${p.name} habis atau tidak cukup')),
          );
          return;
        }
        _playScanBeep();
        _showAddedSnackBar(p.name);
      }
      _barcodeCtrl.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.statusError,
          content:
              Text('Produk dengan barcode/SKU "$cleanCode" tidak ditemukan'),
        ),
      );
    }
  }

  void _showAddedSnackBar(String productName) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primary,
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('$productName ditambahkan ke keranjang')),
          ],
        ),
        duration: const Duration(milliseconds: 900),
      ),
    );
  }

  void _handleProductTap(KasirProvider kasir, Product p) {
    if (p.stock <= 0) return;
    if (p.productUoms != null && p.productUoms!.isNotEmpty) {
      _showUomSelectorModal(p);
      return;
    }
    final added = kasir.addToCart(p);
    if (added) {
      _playScanBeep();
      _showAddedSnackBar(p.name);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.statusError,
          content: Text('Stok ${p.name} habis atau tidak cukup'),
        ),
      );
    }
  }

  void _incrementProductQty(KasirProvider kasir, Product p) {
    final added = kasir.addToCart(p);
    if (added) {
      HapticFeedback.selectionClick();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.statusError,
          content: Text('Stok ${p.name} sudah mencapai batas tersedia'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _showUomSelectorModal(Product p) {
    final kasir = context.read<KasirProvider>();
    final baseSymbol = (p.uom?['symbol'] ?? 'PCS').toString();
    final List<Map<String, dynamic>> uomOptions = [
      {
        'symbol': baseSymbol,
        'name': p.uom?['name'] ?? 'Satuan Utama',
        'price': p.price,
        'factor': 1,
      }
    ];

    if (p.productUoms != null) {
      for (final pu in p.productUoms!) {
        final symbol =
            (pu['uom']?['symbol'] ?? pu['uom']?['name'] ?? 'UOM').toString();
        final price = (pu['price'] as num).toDouble();
        final factor = (pu['conversionFactor'] as num).toInt();
        uomOptions.add({
          'symbol': symbol,
          'name': 'Isi $factor $baseSymbol',
          'price': price,
          'factor': factor,
        });
      }
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pilih Satuan: ${p.name}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Builder(
                builder: (_) {
                  final avail = kasir.getAvailableStock(p);
                  return Text(
                    'Sisa stok tersedia: $avail ${p.uom?['symbol'] ?? 'PCS'}',
                    style: TextStyle(
                      color: avail > 0
                          ? AppColors.successFg
                          : AppColors.statusError,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              for (final opt in uomOptions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      final success = kasir.addToCart(
                        p,
                        customPrice: opt['price'],
                        uomSymbol: opt['symbol'],
                        conversionFactor: opt['factor'],
                      );
                      if (success) {
                        _playScanBeep();
                        Navigator.pop(ctx);
                        _showAddedSnackBar(p.name);
                      } else if (mounted) {
                        Navigator.pop(ctx);
                        final avail = kasir.getAvailableStock(p);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.statusError,
                            content: Text(
                                'Stok tidak cukup! Sisa stok ${p.name} hanya $avail ${p.uom?['symbol'] ?? 'PCS'}'),
                          ),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 54),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${opt['symbol'].toString().toUpperCase()} (${opt['name']})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppColors.textPrimary),
                                ),
                                if (opt['factor'] > 1)
                                  Text(
                                    'Konversi: 1 ${opt['symbol']} = ${opt['factor']} ${p.uom?['symbol'] ?? 'PCS'}',
                                    style: const TextStyle(
                                        fontSize: 12, color: _inkMuted),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            'Rp ${AppUtils.formatCurrency(opt['price'])}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showCustomUomModal(p);
                },
                icon: const Icon(Icons.add),
                label: const Text('Tambah satuan lain'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCustomUomModal(Product p) {
    final kasir = context.read<KasirProvider>();
    final symbolCtrl = TextEditingController();
    final factorCtrl = TextEditingController(text: '12');
    final priceCtrl = TextEditingController();
    final base = (p.uom?['symbol'] ?? 'PCS').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Satuan Lain: ${p.name}',
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 12),
                TextField(
                  controller: symbolCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                      labelText: 'Nama satuan (DUS, KARTON, PACK)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: factorCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration:
                      InputDecoration(labelText: '1 satuan = berapa $base'),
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
                      labelText: 'Harga jual satuan ini', prefixText: 'Rp '),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    final factor = int.tryParse(factorCtrl.text) ?? 0;
                    final price = AppUtils.parseCurrency(priceCtrl.text);
                    final symbol = symbolCtrl.text.trim();
                    if (symbol.isEmpty || factor < 1 || price <= 0) return;
                    Navigator.pop(ctx);
                    kasir.addToCart(p,
                        customPrice: price,
                        uomSymbol: symbol,
                        conversionFactor: factor);
                  },
                  child: const Text('Masukkan ke Keranjang'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showReceiptDialog(
    Sale s,
    List<Map<String, dynamic>> items,
    double cashPaid,
    double changeGiven,
    String paymentMethod,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dlgCtx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: AppColors.successFg, size: 32),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Transaksi Selesai',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Nota: ${s.nota}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _inkMuted,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 150),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (ctx, i) {
                          final it = items[i];
                          final qty = it['qty'] as int? ?? 1;
                          final price =
                              (it['price'] as num?)?.toDouble() ?? 0.0;
                          final uom = it['uomSymbol'] ?? 'pcs';
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${it['name']} x$qty $uom',
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Rp ${AppUtils.formatCurrency(price * qty)}',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const Divider(height: 18, color: AppColors.borderDark),
                    _receiptRow('Total Belanja', s.total,
                        bold: true, fontSize: 14),
                    const SizedBox(height: 4),
                    _receiptRow('Metode Bayar', 0,
                        customVal: paymentMethod.toUpperCase()),
                    if (paymentMethod == 'tunai') ...[
                      const SizedBox(height: 4),
                      _receiptRow('Uang Diterima', cashPaid),
                      const Divider(height: 16, color: AppColors.borderDark),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kembalian',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.successFg),
                          ),
                          Text(
                            'Rp ${AppUtils.formatCurrency(changeGiven)}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.successFg,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        side: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                      ),
                      icon: const Icon(Icons.print_rounded,
                          size: 18, color: AppColors.primary),
                      label: const Text('Cetak Nota'),
                      onPressed: () async {
                        try {
                          await ThermalPrinterService.printReceipt(
                              sale: s, items: items);
                        } catch (e) {
                          if (!dlgCtx.mounted) return;
                          messenger.showSnackBar(
                            SnackBar(content: Text('Gagal mencetak struk: $e')),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                      ),
                      onPressed: () => Navigator.pop(dlgCtx),
                      child: const Text('Selesai'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, double value,
      {bool bold = false, double fontSize = 12.5, String? customVal}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? AppColors.textPrimary : _inkMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            customVal ?? 'Rp ${AppUtils.formatCurrency(value)}',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: bold ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  void _showCheckoutModal(KasirProvider kasir) {
    final cashCtrl = TextEditingController();
    final discCtrl = TextEditingController(text: '0');
    var method = 'tunai';
    var isProcessing = false;
    const methods = [
      ('tunai', 'Tunai', Icons.payments_outlined),
      ('qris', 'QRIS', Icons.qr_code_2_rounded),
      ('transfer', 'Transfer', Icons.account_balance_outlined),
      ('debit', 'Debit', Icons.credit_card_outlined),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) {
          final disc = AppUtils.parseCurrency(discCtrl.text);
          final total = (kasir.subtotal - disc).clamp(0.0, double.infinity);
          final cash =
              method == 'tunai' ? AppUtils.parseCurrency(cashCtrl.text) : total;
          final sisa = cash - total;
          final canPay = total > 0 && (method != 'tunai' || cash >= total);

          void setQuickCash(double amount) {
            final formatted = AppUtils.formatCurrency(amount.round());
            cashCtrl.value = TextEditingValue(
              text: formatted,
              selection: TextSelection.collapsed(offset: formatted.length),
            );
            setM(() {});
          }

          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Pembayaran',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      IconButton(
                          tooltip: 'Tutup',
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: methods.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: 58,
                    ),
                    itemBuilder: (_, idx) {
                      final m = methods[idx];
                      final selected = method == m.$1;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setM(() => method = m.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                m.$3,
                                size: 18,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                m.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _summaryRow('Subtotal', kasir.subtotal),
                        const SizedBox(height: 10),
                        TextField(
                          controller: discCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            CurrencyInputFormatter()
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Diskon (Rp)', prefixText: 'Rp '),
                          onChanged: (_) => setM(() {}),
                        ),
                        const Divider(height: 22),
                        _summaryRow('Total Tagihan', total,
                            bold: true, fontSize: 17),
                      ],
                    ),
                  ),
                  if (method == 'tunai') ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: cashCtrl,
                      keyboardType: TextInputType.number,
                      autofocus: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        CurrencyInputFormatter()
                      ],
                      decoration: const InputDecoration(
                          labelText: 'Uang tunai diterima *',
                          prefixText: 'Rp '),
                      onChanged: (_) => setM(() {}),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _quickCashButton('Uang Pas', () => setQuickCash(total)),
                        _quickCashButton(
                            'Rp 10.000', () => setQuickCash(10000)),
                        _quickCashButton(
                            'Rp 20.000', () => setQuickCash(20000)),
                        _quickCashButton(
                            'Rp 50.000', () => setQuickCash(50000)),
                        _quickCashButton(
                            'Rp 100.000', () => setQuickCash(100000)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: sisa >= 0
                            ? AppColors.successBg
                            : AppColors.alertBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sisa >= 0
                              ? AppColors.primary.withOpacity(0.25)
                              : AppColors.alertFg.withOpacity(0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            sisa >= 0
                                ? Icons.check_circle_outline_rounded
                                : Icons.info_outline_rounded,
                            size: 18,
                            color: sisa >= 0
                                ? AppColors.successFg
                                : AppColors.alertFg,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sisa >= 0
                                  ? 'Kembalian: Rp ${AppUtils.formatCurrency(sisa)}'
                                  : 'Kurang: Rp ${AppUtils.formatCurrency(sisa.abs())}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: sisa >= 0
                                    ? AppColors.successFg
                                    : AppColors.alertFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: (!canPay || isProcessing)
                          ? null
                          : () async {
                              setM(() => isProcessing = true);
                              final purchasedItems =
                                  List<Map<String, dynamic>>.from(
                                kasir.cart
                                    .map((e) => Map<String, dynamic>.from(e)),
                              );

                              try {
                                final s = await kasir.checkout(cash,
                                    discount: disc, paymentMethod: method);
                                if (!ctx.mounted) return;
                                if (s != null) {
                                  Navigator.pop(ctx);
                                  if (!mounted) return;
                                  _showReceiptDialog(
                                      s, purchasedItems, cash, sisa, method);
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppColors.statusError,
                                      content: Text(kasir.errorMessage ??
                                          'Gagal memproses transaksi'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.statusError,
                                    content: Text(e
                                        .toString()
                                        .replaceFirst('Exception: ', '')),
                                  ),
                                );
                              } finally {
                                if (ctx.mounted) {
                                  setM(() => isProcessing = false);
                                }
                              }
                            },
                      child: isProcessing
                          ? const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2.2),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Memproses Pembayaran...',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: Colors.white),
                                ),
                              ],
                            )
                          : Text(
                              method == 'tunai'
                                  ? 'Selesaikan Pembayaran'
                                  : 'Konfirmasi ${method.toUpperCase()} · Rp ${AppUtils.formatCurrency(total)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: Colors.white),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _quickCashButton(String label, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.borderDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  Widget _summaryRow(String label, double value,
      {bool bold = false, double fontSize = 14}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(label,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  fontSize: fontSize,
                  color: bold ? AppColors.textPrimary : _inkMuted)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text('Rp ${AppUtils.formatCurrency(value)}',
              textAlign: TextAlign.end,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                  fontSize: fontSize,
                  color: bold ? AppColors.primary : AppColors.textPrimary)),
        ),
      ],
    );
  }

  void _showMobileCart(KasirProvider kasir) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Consumer<KasirProvider>(
        builder: (context, cartState, _) => SafeArea(
          child: Container(
            height: MediaQuery.sizeOf(context).height * 0.75,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Keranjang (${cartState.cart.length} item)',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    TextButton(
                      onPressed:
                          cartState.cart.isEmpty ? null : cartState.clearCart,
                      child: const Text('Kosongkan'),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: cartState.cart.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada barang di keranjang',
                            style: TextStyle(color: _inkMuted),
                          ),
                        )
                      : ListView.separated(
                          itemCount: cartState.cart.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = cartState.cart[index];
                            return _cartItemRow(cartState, item);
                          },
                        ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Belanja',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    Text('Rp ${AppUtils.formatCurrency(cartState.subtotal)}',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: cartState.cart.isEmpty
                        ? null
                        : () {
                            Navigator.pop(sheetContext);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) _showCheckoutModal(kasir);
                            });
                          },
                    child: const Text('Lanjut Pembayaran'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _scannerPreview() => Container(
        height: 142,
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFF111827),
          border: Border(bottom: BorderSide(color: AppColors.borderDark)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _scanner,
              onDetect: _onBarcodeDetect,
              errorBuilder: (context, error, child) => Container(
                color: const Color(0xFF111827),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: const Text(
                  'Kamera belum aktif. Izinkan akses kamera untuk scan barcode.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ),
            ),
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 248,
                  height: 62,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const Positioned(
              top: 8,
              left: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xCC000000),
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text('Arahkan barcode ke kotak',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            Positioned(
              top: 6,
              right: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<MobileScannerState>(
                    valueListenable: _scanner,
                    builder: (context, state, _) {
                      final isTorchOn = state.torchState == TorchState.on;
                      return IconButton(
                        tooltip: isTorchOn ? 'Matikan lampu' : 'Nyalakan lampu',
                        style: IconButton.styleFrom(
                          backgroundColor: isTorchOn
                              ? AppColors.primary
                              : const Color(0xCC000000),
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(
                          isTorchOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          size: 19,
                        ),
                        onPressed: () => _scanner.toggleTorch(),
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Buka scanner layar penuh',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xCC000000),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.fullscreen_rounded, size: 20),
                    onPressed: _openFullscreenScanner,
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildSearchAndBarcodeBar(double availableWidth) {
    final isCompact = availableWidth < 520;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      color: AppColors.surface,
      child: Row(
        children: [
          Expanded(
            flex: isCompact ? 11 : 3,
            child: SizedBox(
              height: 44,
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                style:
                    const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Cari nama atau SKU...',
                  hintStyle: const TextStyle(fontSize: 13, color: _inkMuted),
                  filled: true,
                  fillColor: AppColors.background,
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textSecondary, size: 19),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: isCompact ? 10 : 2,
            child: SizedBox(
              height: 44,
              child: TextField(
                controller: _barcodeCtrl,
                textInputAction: TextInputAction.done,
                style:
                    const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Kode barcode',
                  hintStyle: const TextStyle(fontSize: 13, color: _inkMuted),
                  filled: true,
                  fillColor: AppColors.background,
                  prefixIcon: isCompact
                      ? null
                      : const Icon(Icons.qr_code_2_rounded,
                          color: AppColors.primary, size: 19),
                  suffixIcon: IconButton(
                    tooltip: 'Cari kode barcode',
                    icon: const Icon(Icons.arrow_forward_rounded,
                        color: AppColors.primary, size: 19),
                    onPressed: () => _scanBarcode(_barcodeCtrl.text),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
                onSubmitted: _scanBarcode,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryStrip() {
    if (_categories.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 46,
      color: AppColors.surface,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
        children: [
          _categoryTab('Semua', _selectedCategoryId == null,
              () => setState(() => _selectedCategoryId = null)),
          for (final cat in _categories)
            _categoryTab(
              cat.name,
              _selectedCategoryId == cat.id,
              () => setState(() => _selectedCategoryId =
                  _selectedCategoryId == cat.id ? null : cat.id),
            ),
        ],
      ),
    );
  }

  Widget _categoryTab(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: selected ? AppColors.primary : AppColors.background,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductTile(KasirProvider kasir, Product p) {
    final hasMultiUom = p.productUoms != null && p.productUoms!.isNotEmpty;
    final isAvailable = p.stock > 0;
    final isLowStock = isAvailable && p.stock <= p.minStock;
    final uomSymbol = (p.uom?['symbol'] ?? 'PCS').toString();
    final scannedQty = kasir.cart
        .where((item) => item['id'] == p.id)
        .fold<int>(0, (sum, item) => sum + (item['qty'] as int));

    String? singleCartKey;
    if (scannedQty > 0 && !hasMultiUom) {
      final matching = kasir.cart.where((item) => item['id'] == p.id).toList();
      if (matching.length == 1) {
        singleCartKey = matching.first['key'] as String?;
      }
    }

    return Material(
      color: scannedQty > 0
          ? AppColors.successBg.withOpacity(0.55)
          : (isAvailable ? AppColors.surface : AppColors.background),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: isAvailable ? () => _handleProductTap(kasir, p) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scannedQty > 0
                  ? AppColors.primary
                  : (isAvailable ? AppColors.border : AppColors.borderLight),
              width: scannedQty > 0 ? 1.4 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        height: 1.25,
                        color: isAvailable ? AppColors.textPrimary : _inkMuted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Rp ${AppUtils.formatCurrency(p.price)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            color: isAvailable ? AppColors.primary : _inkMuted,
                          ),
                        ),
                        _stockStatusLabel(
                          isAvailable: isAvailable,
                          isLowStock: isLowStock,
                          stock: p.stock,
                          uomSymbol: uomSymbol,
                        ),
                        if (hasMultiUom)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.warnBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: AppColors.secondary.withOpacity(0.45)),
                            ),
                            child: const Text(
                              'Multi satuan',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.warnFg,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (singleCartKey != null)
                _inlineQtyStepper(kasir, p, singleCartKey, scannedQty)
              else if (scannedQty > 0)
                Container(
                  constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_rounded,
                          color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '$scannedQty',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? AppColors.primary
                        : AppColors.borderLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: isAvailable ? Colors.white : _inkMuted,
                    size: 22,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stockStatusLabel({
    required bool isAvailable,
    required bool isLowStock,
    required int stock,
    required String uomSymbol,
  }) {
    final Color bg;
    final Color fg;
    final IconData icon;
    final String text;
    if (!isAvailable) {
      bg = AppColors.alertBg;
      fg = AppColors.alertFg;
      icon = Icons.block_rounded;
      text = 'Habis';
    } else if (isLowStock) {
      bg = AppColors.warnBg;
      fg = AppColors.warnFg;
      icon = Icons.warning_amber_rounded;
      text = 'Sisa $stock $uomSymbol';
    } else {
      bg = AppColors.background;
      fg = _inkMuted;
      icon = Icons.inventory_2_outlined;
      text = '$stock $uomSymbol';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: fg),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _inlineQtyStepper(
      KasirProvider kasir, Product p, String cartKey, int qty) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Kurangi jumlah',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            padding: EdgeInsets.zero,
            onPressed: () => kasir.updateCartQty(cartKey, -1),
            icon: const Icon(Icons.remove_rounded,
                size: 18, color: AppColors.primary),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '$qty',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tambah jumlah',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            padding: EdgeInsets.zero,
            onPressed: () => _incrementProductQty(kasir, p),
            icon: const Icon(Icons.add_rounded,
                size: 18, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCollection(
    KasirProvider kasir,
    List<Product> filteredProducts,
    double width, {
    required bool reserveBottomDock,
  }) {
    if (kasir.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Memuat daftar produk...',
              style: TextStyle(color: _inkMuted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    if (kasir.errorMessage != null && kasir.products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 40, color: AppColors.alertFg),
              const SizedBox(height: 10),
              Text(
                'Gagal memuat produk: ${kasir.errorMessage}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textPrimary, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => kasir.fetchProducts(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredProducts.isEmpty) {
      final hasFilter =
          _searchCtrl.text.trim().isNotEmpty || _selectedCategoryId != null;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasFilter
                    ? Icons.search_off_rounded
                    : Icons.inventory_2_outlined,
                size: 40,
                color: _inkMuted,
              ),
              const SizedBox(height: 10),
              Text(
                hasFilter
                    ? 'Tidak ada produk yang cocok dengan filter.'
                    : 'Belum ada data produk di kasir.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: _inkMuted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (hasFilter)
                OutlinedButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _selectedCategoryId = null);
                  },
                  child: const Text('Reset Filter'),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => kasir.fetchProducts(forceRefresh: true),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Muat Ulang'),
                ),
            ],
          ),
        ),
      );
    }

    final bottomPad = reserveBottomDock ? 88.0 : 14.0;
    final useTwoColumns = width >= 1024;
    if (useTwoColumns) {
      return GridView.builder(
        padding: EdgeInsets.fromLTRB(12, 10, 12, bottomPad),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: 94,
        ),
        itemCount: filteredProducts.length,
        itemBuilder: (ctx, i) => _buildProductTile(kasir, filteredProducts[i]),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(12, 10, 12, bottomPad),
      itemCount: filteredProducts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) => _buildProductTile(kasir, filteredProducts[i]),
    );
  }

  Widget _cartItemRow(KasirProvider kasir, Map<String, dynamic> item) {
    final symbol = (item['uomSymbol'] ?? 'pcs').toString().toUpperCase();
    final totalItemPrice =
        (item['price'] as double) * (item['qty'] as int);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item['qty']} $symbol × Rp ${AppUtils.formatCurrency(item['price'])} = Rp ${AppUtils.formatCurrency(totalItemPrice)}',
                  style: const TextStyle(fontSize: 12, color: _inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Kurangi jumlah',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: () => kasir.updateCartQty(item['key'], -1),
                icon: const Icon(Icons.remove_circle_outline,
                    color: AppColors.primary),
              ),
              Text(
                '${item['qty']}',
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.textPrimary),
              ),
              IconButton(
                tooltip: 'Tambah jumlah',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: () {
                  final ok = kasir.updateCartQty(item['key'], 1);
                  if (!ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppColors.statusError,
                        content: Text(
                            'Stok ${item['name']} sudah mencapai batas tersedia'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add_circle_outline,
                    color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSideCartPanel(KasirProvider kasir) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Keranjang (${kasir.cart.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (kasir.cart.isNotEmpty)
                  TextButton(
                    onPressed: kasir.clearCart,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.alertFg,
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text('Kosongkan'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: kasir.cart.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.shopping_basket_outlined,
                              size: 36, color: _inkMuted),
                          SizedBox(height: 8),
                          Text(
                            'Belum ada barang dipilih.\nScan barcode atau tap produk.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _inkMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: kasir.cart.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppColors.borderLight),
                    itemBuilder: (ctx, i) =>
                        _cartItemRow(kasir, kasir.cart[i]),
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Belanja',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Rp ${AppUtils.formatCurrency(kasir.subtotal)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 19,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: kasir.cart.isEmpty
                        ? null
                        : () => _showCheckoutModal(kasir),
                    child: const Text('Bayar Sekarang'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCheckoutDock(KasirProvider kasir) {
    final totalQty = kasir.cart
        .fold<int>(0, (sum, item) => sum + (item['qty'] as int? ?? 0));
    return Material(
      color: AppColors.surface,
      elevation: 6,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _showMobileCart(kasir),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: kasir.cart.isEmpty
                                ? AppColors.background
                                : AppColors.successBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Icon(
                            Icons.shopping_basket_outlined,
                            size: 20,
                            color: kasir.cart.isEmpty
                                ? _inkMuted
                                : AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kasir.cart.isEmpty
                                    ? 'Keranjang kosong'
                                    : '${kasir.cart.length} produk · $totalQty item',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _inkMuted,
                                ),
                              ),
                              Text(
                                'Rp ${AppUtils.formatCurrency(kasir.subtotal)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (kasir.cart.isNotEmpty)
                          const Icon(Icons.expand_less_rounded,
                              color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  onPressed: kasir.cart.isEmpty
                      ? null
                      : () => _showCheckoutModal(kasir),
                  child: const Text('Bayar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kasir = context.watch<KasirProvider>();
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredProducts = kasir.products.where((p) {
      final matchesCategory =
          _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query) ||
          (p.barcode ?? '').toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'Kasir POS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withOpacity(0.22)),
              ),
              child: Text(
                '${filteredProducts.length}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _showCamera
                ? 'Sembunyikan kamera POS'
                : 'Tampilkan kamera POS',
            icon: Icon(
              _showCamera
                  ? Icons.videocam_outlined
                  : Icons.videocam_off_outlined,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() => _showCamera = !_showCamera);
              _syncScanner();
            },
          ),
          IconButton(
            tooltip: 'Scan layar penuh',
            icon:
                const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
            onPressed: _openFullscreenScanner,
          ),
          IconButton(
            tooltip: 'Muat ulang produk',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () {
              kasir.fetchProducts(forceRefresh: true);
              _loadCategories();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Memperbarui data produk...'),
                  duration: Duration(milliseconds: 800),
                ),
              );
            },
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isWide = width >= 680;
          final productFlex = width >= 1024 ? 62 : 58;
          final cartFlex = 100 - productFlex;

          return Column(
            children: [
              if (_showCamera) _scannerPreview(),
              Expanded(
                child: isWide
                    ? Row(
                        children: [
                          Expanded(
                            flex: productFlex,
                            child: Column(
                              children: [
                                _buildSearchAndBarcodeBar(
                                    width * (productFlex / 100)),
                                _buildCategoryStrip(),
                                const Divider(
                                    height: 1, color: AppColors.border),
                                Expanded(
                                  child: _buildProductCollection(
                                    kasir,
                                    filteredProducts,
                                    width,
                                    reserveBottomDock: false,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: cartFlex,
                            child: _buildSideCartPanel(kasir),
                          ),
                        ],
                      )
                    : Stack(
                        children: [
                          Column(
                            children: [
                              _buildSearchAndBarcodeBar(width),
                              _buildCategoryStrip(),
                              const Divider(
                                  height: 1, color: AppColors.border),
                              Expanded(
                                child: _buildProductCollection(
                                  kasir,
                                  filteredProducts,
                                  width,
                                  reserveBottomDock: true,
                                ),
                              ),
                            ],
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: _buildBottomCheckoutDock(kasir),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
