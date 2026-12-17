import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../data/dto/dto.dart';
import '../../../data/models/models.dart';
import '../../../providers/admin_provider.dart';
import '../gudang/stock_history_page.dart';
import '../gudang/label_print_page.dart';
import '../widgets/camera_scanner_page.dart';
import '../widgets/modern_widgets.dart';
import '../widgets/confirm_dialog.dart';

class ProductPage extends StatefulWidget {
  final int initialStockFilter;
  const ProductPage({super.key, this.initialStockFilter = 0});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  Widget _priceInfo(String label, double amount,
          {Color? color, bool prominent = false}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 9,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text('Rp ${AppUtils.formatCurrency(amount)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: prominent ? 13 : 11,
                  fontWeight: FontWeight.w800,
                  color: color ?? AppColors.textPrimary)),
        ],
      );

  Widget _productMeta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textSecondary)),
        ],
      );

  final _searchCtrl = TextEditingController();
  int? _selectedCategoryFilter;
  int _stockFilter = 0; // 0 semua, 1 habis, 2 menipis, 3 tersedia

  @override
  void initState() {
    super.initState();
    _stockFilter = widget.initialStockFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().initAdminData();
    });
  }

  @override
  void didUpdateWidget(covariant ProductPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStockFilter != widget.initialStockFilter) {
      _stockFilter = widget.initialStockFilter;
    }
  }

  Future<void> _showForm({Product? product}) async {
    final admin = context.read<AdminProvider>();
    if (admin.categories.isEmpty) {
      await admin.fetchCategories(forceRefresh: true);
      if (!mounted) return;
    }
    if (admin.categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Kategori belum tersedia. Muat ulang atau tambahkan kategori terlebih dahulu.')),
      );
      return;
    }

    final namaCtrl = TextEditingController(text: product?.name ?? '');
    final skuCtrl = TextEditingController(text: product?.sku ?? '');
    final barcodeCtrl = TextEditingController(text: product?.barcode ?? '');
    final priceCtrl = TextEditingController(
        text: product != null
            ? AppUtils.formatCurrency(product.price.toInt())
            : '');
    final costCtrl = TextEditingController(
        text: product != null
            ? AppUtils.formatCurrency(product.costPrice.toInt())
            : '');
    final minStockCtrl = TextEditingController(
        text: product != null ? product.minStock.toString() : '5');
    final initialStockCtrl =
        TextEditingController(text: product == null ? '0' : '');

    final pId = product?.id;
    int? selectedCat = product?.categoryId ??
        (admin.categories.isNotEmpty ? admin.categories.first.id : null);
    int? selectedUom =
        product?.uomId ?? (admin.uoms.isNotEmpty ? admin.uoms.first.id : null);

    List<Map<String, dynamic>> extraUoms = [];
    if (product != null && product.productUoms != null) {
      for (final pu in product.productUoms!) {
        extraUoms.add({
          'uomId':
              pu['uomId'] ?? (admin.uoms.isNotEmpty ? admin.uoms.first.id : 1),
          'factorCtrl': TextEditingController(
              text: pu['conversionFactor']?.toString() ?? '1'),
          'priceCtrl': TextEditingController(
              text:
                  AppUtils.formatCurrency((pu['price'] as num?)?.toInt() ?? 0)),
        });
      }
    }

    bool isSaving = false;
    String? saveError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              left: 24,
              right: 24,
              top: 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(product == null ? 'Tambah Produk' : 'Edit Produk',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 24),
                TextField(
                    controller: namaCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nama Produk *',
                        prefixIcon: Icon(Icons.shopping_bag_outlined))),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                      child: TextField(
                          controller: skuCtrl,
                          decoration: const InputDecoration(
                              labelText: 'SKU *',
                              prefixIcon: Icon(Icons.qr_code)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: barcodeCtrl,
                      decoration: InputDecoration(
                        labelText: 'Barcode',
                        prefixIcon: const Icon(Icons.qr_code_2_rounded),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.camera_alt_rounded,
                              color: Color(0xFF244B38)),
                          tooltip: 'Scan dengan Kamera',
                          onPressed: () async {
                            final code =
                                await Navigator.of(context).push<String>(
                              MaterialPageRoute(
                                builder: (_) => const CameraScannerPage(
                                    title: 'Scan Barcode Produk'),
                              ),
                            );
                            if (code != null && code.isNotEmpty) {
                              final existing = admin.products
                                  .where((p) =>
                                      (p.barcode ?? '').trim() == code.trim() &&
                                      p.id != pId)
                                  .firstOrNull;
                              if (existing != null) {
                                setM(() => saveError =
                                    'Barcode sudah dipakai: ${existing.name} (SKU ${existing.sku}).');
                              } else {
                                barcodeCtrl.text = code;
                              }
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: admin.categories.isEmpty
                          ? null
                          : () async {
                              final selected =
                                  await showModalBottomSheet<Category>(
                                context: ctx,
                                backgroundColor: AppColors.surface,
                                isScrollControlled: true,
                                builder: (sheetContext) => SafeArea(
                                  child: ListView(
                                    shrinkWrap: true,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            20, 18, 20, 10),
                                        child: Text('Pilih Kategori',
                                            style: Theme.of(sheetContext)
                                                .textTheme
                                                .titleMedium),
                                      ),
                                      ...admin.categories.map(
                                        (category) => ListTile(
                                          title: Text(category.name),
                                          trailing: category.id == selectedCat
                                              ? const Icon(Icons.check_rounded,
                                                  color: AppColors.primary)
                                              : null,
                                          onTap: () => Navigator.pop(
                                              sheetContext, category),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              if (selected != null) {
                                setM(() => selectedCat = selected.id);
                              }
                            },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Kategori',
                          suffixIcon: const Icon(Icons.expand_more_rounded),
                          enabled: admin.categories.isNotEmpty,
                        ),
                        child: Text(
                          admin.categories
                                  .where((c) => c.id == selectedCat)
                                  .map((c) => c.name)
                                  .firstOrNull ??
                              'Pilih kategori',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: admin.categories.isEmpty
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: DropdownButtonFormField<int>(
                          value: selectedUom,
                          decoration:
                              const InputDecoration(labelText: 'Satuan Utama'),
                          items: admin.uoms
                              .map((u) => DropdownMenuItem(
                                  value: u.id, child: Text(u.symbol ?? u.name)))
                              .toList(),
                          onChanged: (v) => selectedUom = v)),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                      child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            CurrencyInputFormatter()
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Harga Jual Utama *',
                              prefixText: 'Rp '))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextField(
                          controller: costCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            CurrencyInputFormatter()
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Harga Modal *', prefixText: 'Rp '))),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  if (product == null)
                    Expanded(
                        child: TextField(
                            controller: initialStockCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                const InputDecoration(labelText: 'Stok Awal'))),
                  if (product == null) const SizedBox(width: 12),
                  Expanded(
                      child: TextField(
                          controller: minStockCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Min Stok Alert'))),
                ]),

                // MULTI UOM CONVERSION SECTION
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Multi-UOM (Satuan Alternatif)',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    TextButton.icon(
                      onPressed: () {
                        if (admin.uoms.isEmpty) return;
                        setM(() {
                          extraUoms.add({
                            'uomId': admin.uoms.first.id,
                            'factorCtrl': TextEditingController(text: '12'),
                            'priceCtrl': TextEditingController(text: '0'),
                          });
                        });
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah UOM'),
                    ),
                  ],
                ),
                for (int i = 0; i < extraUoms.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F3EC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                value: extraUoms[i]['uomId'],
                                decoration:
                                    const InputDecoration(labelText: 'Satuan'),
                                items: admin.uoms
                                    .map((u) => DropdownMenuItem(
                                        value: u.id,
                                        child: Text(u.symbol ?? u.name)))
                                    .toList(),
                                onChanged: (v) =>
                                    setM(() => extraUoms[i]['uomId'] = v),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () =>
                                  setM(() => extraUoms.removeAt(i)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: extraUoms[i]['factorCtrl'],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                decoration: const InputDecoration(
                                    labelText: 'Isi (Faktor Konversi)'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: extraUoms[i]['priceCtrl'],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  CurrencyInputFormatter()
                                ],
                                decoration: const InputDecoration(
                                    labelText: 'Harga Jual UOM',
                                    prefixText: 'Rp '),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                if (saveError != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      saveError!,
                      style: const TextStyle(color: Color(0xFFB91C1C)),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ModernButton(
                  text: 'Simpan Produk',
                  isLoading: isSaving,
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (namaCtrl.text.isEmpty ||
                              skuCtrl.text.isEmpty ||
                              priceCtrl.text.isEmpty) return;
                          setM(() => isSaving = true);
                          final uomList = <Map<String, dynamic>>[];
                          for (var u in extraUoms) {
                            final f = int.tryParse(u['factorCtrl'].text) ?? 1;
                            final p =
                                AppUtils.parseCurrency(u['priceCtrl'].text);
                            if (u['uomId'] != null && f > 0 && p > 0) {
                              uomList.add({
                                'uomId': u['uomId'],
                                'conversionFactor': f,
                                'price': p,
                              });
                            }
                          }

                          final dto = ProductDto(
                            name: namaCtrl.text.trim(),
                            sku: skuCtrl.text.trim(),
                            barcode: barcodeCtrl.text.trim().isEmpty
                                ? null
                                : barcodeCtrl.text.trim(),
                            categoryId: selectedCat,
                            uomId: selectedUom,
                            price: AppUtils.parseCurrency(priceCtrl.text),
                            costPrice: AppUtils.parseCurrency(costCtrl.text),
                            minStock: int.tryParse(minStockCtrl.text) ?? 5,
                            initialStock: product == null
                                ? (int.tryParse(initialStockCtrl.text) ?? 0)
                                : null,
                            productUoms: uomList,
                          );
                          bool success = pId == null
                              ? await admin.createProduct(dto)
                              : await admin.updateProduct(pId, dto);
                          if (!ctx.mounted) return;
                          if (success) {
                            Navigator.pop(ctx);
                          } else {
                            setM(() {
                              isSaving = false;
                              saveError = admin.errorMessage ??
                                  'Gagal menyimpan produk.';
                            });
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stockFilterChip(String label, int value, Color tone) {
    final selected = _stockFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: tone,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? tone : const Color(0xFFE5E1D6)),
        labelStyle: TextStyle(
          color: selected ? Colors.white : tone,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        onSelected: (_) => setState(() => _stockFilter = value),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    // Filter products by category
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredProducts = admin.products.where((p) {
      final matchesCategory = _selectedCategoryFilter == null ||
          p.categoryId == _selectedCategoryFilter;
      final matchesSearch = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query) ||
          (p.barcode?.toLowerCase().contains(query) ?? false);
      final isOut = p.stock <= 0;
      final isLow = !isOut && p.minStock > 0 && p.stock <= p.minStock;
      final matchesStock = _stockFilter == 0 ||
          (_stockFilter == 1 && isOut) ||
          (_stockFilter == 2 && isLow) ||
          (_stockFilter == 3 && !isOut && !isLow);
      return matchesCategory && matchesSearch && matchesStock;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            const Text(
              'Kelola Barang',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF242A25),
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2E8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Text(
                '${filteredProducts.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF065F46),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: AppColors.primary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Tambah',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E1D6)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x050F172A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchCtrl,
                decoration: const InputDecoration(
                  hintText: 'Cari produk, SKU, barcode...',
                  hintStyle: TextStyle(color: Color(0xFF92978F), fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: Color(0xFF6D746C), size: 22),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),

          // Luxury Category Filter Tabs
          if (admin.categories.isNotEmpty)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () =>
                          setState(() => _selectedCategoryFilter = null),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedCategoryFilter == null
                              ? AppColors.primary
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _selectedCategoryFilter == null
                                ? AppColors.primary
                                : const Color(0xFFE5E1D6),
                          ),
                          boxShadow: _selectedCategoryFilter == null
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          'Semua',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _selectedCategoryFilter == null
                                ? Colors.white
                                : const Color(0xFF6D746C),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...admin.categories.map((cat) {
                    final isSel = _selectedCategoryFilter == cat.id;
                    final n = cat.name.toUpperCase();
                    final tone = n.contains('DRY')
                        ? const Color(0xFF8B611D)
                        : n.contains('NON')
                            ? const Color(0xFF1D4ED8)
                            : n.contains('FRESH')
                                ? const Color(0xFF047857)
                                : AppColors.primary;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() =>
                            _selectedCategoryFilter = isSel ? null : cat.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel ? tone : tone.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: isSel ? tone : tone.withOpacity(0.45)),
                            boxShadow: isSel
                                ? [
                                    BoxShadow(
                                      color: tone.withOpacity(0.28),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            cat.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSel ? Colors.white : tone,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _stockFilterChip('Semua stok', 0, AppColors.primary),
                _stockFilterChip('Habis', 1, const Color(0xFFB42318)),
                _stockFilterChip('Menipis', 2, const Color(0xFFB54708)),
                _stockFilterChip('Tersedia', 3, const Color(0xFF28724D)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: admin.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEEAE0),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(Icons.inventory_2_outlined,
                                  size: 32, color: Color(0xFF92978F)),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Belum ada produk',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: Color(0xFF6D746C)),
                            ),
                          ],
                        ),
                      )
                    : Builder(builder: (ctx) {
                        final alertCount = filteredProducts
                            .where((p) =>
                                p.stock == 0 ||
                                (p.minStock > 0 && p.stock <= p.minStock))
                            .length;
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filteredProducts.length +
                              (alertCount > 0 ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (ctx, i) {
                            if (alertCount > 0 && i == 0) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF6E4),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFFFDE68A)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.warning_amber_rounded,
                                        color: Color(0xFF9A681A), size: 20),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '$alertCount produk butuh restock (habis / menipis)',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: Color(0xFF8B611D)),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            final p =
                                filteredProducts[alertCount > 0 ? i - 1 : i];
                            final habis = p.stock == 0;
                            final menipis = !habis &&
                                p.minStock > 0 &&
                                p.stock <= p.minStock;
                            final catIdx = admin.categories
                                .indexWhere((c) => c.id == p.categoryId);
                            final categoryName = catIdx >= 0
                                ? admin.categories[catIdx].name
                                : 'Umum';
                            final stockColor = habis
                                ? const Color(0xFFB42318)
                                : (menipis
                                    ? const Color(0xFFB54708)
                                    : const Color(0xFF28724D));
                            final categoryUpper = categoryName.toUpperCase();
                            final categoryTone = categoryUpper.contains('DRY')
                                ? const Color(0xFFB7791F)
                                : categoryUpper.contains('NON')
                                    ? const Color(0xFF3867A6)
                                    : categoryUpper.contains('FRESH')
                                        ? const Color(0xFF28724D)
                                        : AppColors.primary;

                            return Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border:
                                    Border.all(color: AppColors.borderLight),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x080F172A),
                                      blurRadius: 14,
                                      offset: Offset(0, 4))
                                ],
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => _showForm(product: p),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 12, 6, 12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: categoryTone.withOpacity(0.10),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Icon(Icons.inventory_2_rounded,
                                            color: categoryTone, size: 21),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.zero,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(children: [
                                                Expanded(
                                                    child: Text(
                                                        categoryName
                                                            .toUpperCase(),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                            fontSize: 10,
                                                            letterSpacing: 0.8,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color:
                                                                categoryTone))),
                                                Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                          width: 6,
                                                          height: 6,
                                                          decoration:
                                                              BoxDecoration(
                                                                  color:
                                                                      stockColor,
                                                                  shape: BoxShape
                                                                      .circle)),
                                                      const SizedBox(width: 5),
                                                      Text(
                                                          habis
                                                              ? 'Habis'
                                                              : menipis
                                                                  ? 'Menipis'
                                                                  : 'Tersedia',
                                                          style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color:
                                                                  stockColor)),
                                                    ]),
                                              ]),
                                              const SizedBox(height: 4),
                                              Text(p.name,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 15,
                                                      height: 1.2,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          Color(0xFF202820))),
                                              const SizedBox(height: 4),
                                              Wrap(
                                                spacing: 12,
                                                runSpacing: 4,
                                                children: [
                                                  _productMeta(
                                                      Icons.qr_code_rounded,
                                                      'SKU ${p.sku}'),
                                                  if ((p.barcode ?? '')
                                                      .trim()
                                                      .isNotEmpty)
                                                    _productMeta(
                                                        Icons.qr_code_2_rounded,
                                                        'Barcode ${p.barcode}'),
                                                  if (p.uom?['symbol'] != null)
                                                    _productMeta(
                                                        Icons
                                                            .straighten_rounded,
                                                        'Satuan ${p.uom!['symbol']}'),
                                                ],
                                              ),
                                              const SizedBox(height: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 11,
                                                        vertical: 10),
                                                decoration: BoxDecoration(
                                                  color: AppColors.background,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                      color: AppColors.border
                                                          .withOpacity(0.7)),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: _priceInfo(
                                                        'HARGA JUAL',
                                                        p.price,
                                                        color:
                                                            AppColors.primary,
                                                        prominent: true,
                                                      ),
                                                    ),
                                                    Container(
                                                      width: 1,
                                                      height: 32,
                                                      color: AppColors.border,
                                                    ),
                                                    Expanded(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(left: 12),
                                                        child: _priceInfo(
                                                            'MODAL',
                                                            p.costPrice),
                                                      ),
                                                    ),
                                                    Container(
                                                      width: 1,
                                                      height: 32,
                                                      color: AppColors.border,
                                                    ),
                                                    Expanded(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(left: 12),
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            const Text(
                                                              'STOK',
                                                              style: TextStyle(
                                                                fontSize: 9,
                                                                letterSpacing:
                                                                    0.5,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                color: AppColors
                                                                    .textSecondary,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 4),
                                                            Text(
                                                              '${p.stock} / ${p.minStock}',
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                color:
                                                                    stockColor,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Builder(builder: (context) {
                                                final margin = p.price > 0
                                                    ? ((p.price - p.costPrice) /
                                                            p.price) *
                                                        100
                                                    : null;
                                                final profit =
                                                    p.price - p.costPrice;
                                                final marginColor = margin ==
                                                        null
                                                    ? AppColors.textSecondary
                                                    : margin < 0
                                                        ? AppColors.alertFg
                                                        : AppColors.successFg;
                                                return Row(
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 10,
                                                          vertical: 6),
                                                      decoration: BoxDecoration(
                                                        color: marginColor
                                                            .withOpacity(0.09),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(9),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                              Icons
                                                                  .percent_rounded,
                                                              size: 14,
                                                              color:
                                                                  marginColor),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            margin == null
                                                                ? 'Margin —'
                                                                : 'Margin ${margin.toStringAsFixed(1)}%',
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color:
                                                                  marginColor,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    if (margin != null)
                                                      Text(
                                                        profit < 0
                                                            ? 'Rugi Rp ${AppUtils.formatCurrency(profit.abs())}/unit'
                                                            : 'Untung Rp ${AppUtils.formatCurrency(profit)}/unit',
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: marginColor,
                                                        ),
                                                      ),
                                                  ],
                                                );
                                              }),
                                              if (p.productUoms != null &&
                                                  p.productUoms!
                                                      .isNotEmpty) ...[
                                                const SizedBox(height: 7),
                                                _productMeta(
                                                    Icons.inventory_2_outlined,
                                                    '${p.productUoms!.length} satuan tambahan'),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: 'Aksi produk',
                                        icon: const Icon(Icons.more_vert,
                                            color: Color(0xFF6B7280)),
                                        itemBuilder: (ctx) => const [
                                          PopupMenuItem(
                                              value: 'history',
                                              child: Text('Kartu Stok')),
                                          PopupMenuItem(
                                              value: 'label',
                                              child: Text('Cetak Label')),
                                          PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Edit')),
                                          PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Hapus',
                                                  style: TextStyle(
                                                      color:
                                                          Color(0xFFB83A32)))),
                                        ],
                                        onSelected: (val) async {
                                          if (val == 'history') {
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        StockHistoryPage(
                                                            productId: p.id,
                                                            productName:
                                                                p.name)));
                                          }
                                          if (val == 'label') {
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        LabelPrintPage(
                                                            product: p)));
                                          }
                                          if (val == 'edit')
                                            _showForm(product: p);
                                          if (val == 'delete') {
                                            final ok = await showConfirmDialog(
                                              context,
                                              title: 'Hapus Produk',
                                              message:
                                                  'Yakin ingin menghapus "${p.name}"? Data tidak bisa dikembalikan.',
                                            );
                                            if (ok && context.mounted)
                                              context
                                                  .read<AdminProvider>()
                                                  .deleteProduct(p.id);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }),
          ),
        ],
      ),
    );
  }
}
