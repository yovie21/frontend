import 'package:flutter/material.dart';
import '../../core/constants.dart';
import 'package:provider/provider.dart';
import '../../data/services/services.dart';
import '../../providers/admin_provider.dart';

class StockMutationPage extends StatefulWidget {
  const StockMutationPage({super.key});

  @override
  State<StockMutationPage> createState() => _StockMutationPageState();
}

class _StockMutationPageState extends State<StockMutationPage> {
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  bool _isLoading = false;
  List<dynamic> _transactions = [];
  int? _selectedProductId;
  String? _errorMessage;

  Future<void> _selectProduct(List products) async {
    final searchCtrl = TextEditingController();
    final selectedId = await showDialog<int?>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final query = searchCtrl.text.trim().toLowerCase();
          final matches = products.where((p) =>
              p.name.toLowerCase().contains(query) ||
              p.sku.toLowerCase().contains(query) ||
              (p.barcode?.toLowerCase().contains(query) ?? false));
          return AlertDialog(
            title: const Text('Pilih Produk'),
            content: SizedBox(
              width: 420,
              height: 420,
              child: Column(children: [
                TextField(
                  controller: searchCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Cari nama, SKU, barcode...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              searchCtrl.clear();
                              setDialogState(() {});
                            },
                          ),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(children: [
                    ListTile(
                      leading: const Icon(Icons.list_alt),
                      title: const Text('Semua Produk'),
                      onTap: () => Navigator.pop(dialogContext, null),
                    ),
                    ...matches.map((p) => ListTile(
                          title: Text(p.name),
                          subtitle: Text('SKU ${p.sku} · Stok ${p.stock}'),
                          onTap: () => Navigator.pop(dialogContext, p.id),
                        )),
                  ]),
                ),
              ]),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, _selectedProductId),
                child: const Text('Batal'),
              ),
            ],
          );
        },
      ),
    );
    searchCtrl.dispose();
    if (selectedId != _selectedProductId) {
      setState(() => _selectedProductId = selectedId);
      await _loadData();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final admin = context.read<AdminProvider>();
      if (admin.products.isEmpty) {
        await admin.fetchProducts();
      }
      final txs = _selectedProductId == null
          ? await StockServiceExt.getAllStockHistory()
          : await StockServiceExt.getStockHistory(_selectedProductId!);
      if (mounted) {
        setState(() {
          _transactions = txs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Kartu & Mutasi Stok',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          // Filter Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.history_rounded,
                          color: Color(0xFF2563EB), size: 20),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Filter Riwayat Produk',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary),
                      ),
                    ),
                    if (_selectedProductId != null)
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _selectedProductId = null);
                          _loadData();
                        },
                        icon: const Icon(Icons.clear, size: 16),
                        label: const Text('Reset',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _selectProduct(admin.products),
                  icon: const Icon(Icons.search_rounded),
                  label: Text(
                    _selectedProductId == null
                        ? 'Cari / Pilih Produk'
                        : admin.products
                                .where((p) => p.id == _selectedProductId)
                                .map((p) => p.name)
                                .firstOrNull ??
                            'Pilih Produk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.textPrimary,
                    backgroundColor: AppColors.borderLight,
                    side: const BorderSide(color: AppColors.borderDark),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),

          // Main List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadData,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text('Error: $_errorMessage',
                                textAlign: TextAlign.center),
                          ),
                        )
                      : _transactions.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 100),
                                Center(
                                  child: Column(
                                    children: [
                                      Icon(Icons.swap_vert_rounded,
                                          size: 56, color: AppColors.textMuted),
                                      SizedBox(height: 12),
                                      Text(
                                        'Belum ada transaksi mutasi stok',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _transactions.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (ctx, i) {
                                final tx =
                                    _transactions[i] as Map<String, dynamic>;
                                final int qtyChange = tx['qtyChange'] ?? 0;
                                final String refType =
                                    tx['refType'] ?? 'adjust';
                                final product =
                                    tx['product'] as Map<String, dynamic>?;
                                final String prodName =
                                    product?['name'] ?? 'Produk';
                                final String sku = product?['sku'] ?? '-';
                                final DateTime createdAt = (DateTime.tryParse(
                                            tx['createdAt']?.toString() ??
                                                '') ??
                                        DateTime.now().toUtc())
                                    .toUtc()
                                    .add(const Duration(hours: 7));
                                final String mutationNo =
                                    tx['mutationNo']?.toString() ??
                                        'MUT-${tx['id']}';
                                final bool isSale = refType == 'sale';
                                final String documentLabel = isSale
                                    ? 'No. nota'
                                    : refType == 'purchase'
                                        ? 'No. PO'
                                        : 'No. mutasi';
                                final String displayReference = isSale
                                    ? (tx['invoiceNo'] as String? ??
                                        'TANPA NOTA • $mutationNo')
                                    : refType == 'purchase'
                                        ? (tx['poNo'] as String? ?? mutationNo)
                                        : mutationNo;
                                final DateTime wibDate = createdAt;
                                final String wibDateLabel =
                                    '${wibDate.day.toString().padLeft(2, '0')} '
                                    '${_monthNames[wibDate.month - 1]} ${wibDate.year} '
                                    '${wibDate.hour.toString().padLeft(2, '0')}:'
                                    '${wibDate.minute.toString().padLeft(2, '0')} WIB';

                                return _buildMutationCard(
                                  prodName: prodName,
                                  sku: sku,
                                  qtyChange: qtyChange,
                                  refType: refType,
                                  referenceNo: displayReference,
                                  documentLabel: documentLabel,
                                  mutationNo: mutationNo,
                                  dateLabel: wibDateLabel,
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMutationCard({
    required String prodName,
    required String sku,
    required int qtyChange,
    required String refType,
    required String referenceNo,
    required String documentLabel,
    required String mutationNo,
    required String dateLabel,
  }) {
    Color badgeBg;
    Color badgeColor;
    String badgeText;
    String referenceLabel;
    IconData typeIcon;

    if (refType == 'purchase') {
      badgeBg = AppColors.successBg;
      badgeColor = AppColors.successFg;
      badgeText = 'KULAKAN';
      referenceLabel = referenceNo;
      typeIcon = Icons.arrow_downward_rounded;
    } else if (refType == 'sale') {
      badgeBg = AppColors.alertBg;
      badgeColor = AppColors.statusError;
      badgeText = 'PENJUALAN';
      referenceLabel = referenceNo;
      typeIcon = Icons.arrow_upward_rounded;
    } else if (refType == 'return') {
      badgeBg = AppColors.warnBg;
      badgeColor = AppColors.statusWarning;
      badgeText = 'RETUR';
      referenceLabel = mutationNo;
      typeIcon = Icons.assignment_return_rounded;
    } else {
      badgeBg = AppColors.warnBg;
      badgeColor = AppColors.statusWarning;
      badgeText = 'OPNAME';
      referenceLabel = mutationNo;
      typeIcon = Icons.tune_rounded;
    }

    final isPositive = qtyChange > 0;
    final signStr = isPositive ? '+$qtyChange' : '$qtyChange';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x040F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: badgeColor.withOpacity(0.3)),
            ),
            child: Icon(typeIcon, color: badgeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        prodName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      signStr,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: isPositive
                            ? AppColors.successFg
                            : AppColors.statusError,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: badgeColor),
                      ),
                    ),
                    Text(
                      '$documentLabel: $referenceLabel',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                      softWrap: true,
                    ),
                    Text(
                      'SKU $sku',
                      style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                const Divider(height: 1),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 13, color: AppColors.textMuted),
                    const SizedBox(width: 5),
                    Text(
                      dateLabel,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Nomor mutasi: $mutationNo',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
