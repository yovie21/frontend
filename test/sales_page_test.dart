import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/models/models.dart';
import 'package:frontend/providers/kasir_provider.dart';
import 'package:frontend/ui/kasir/sales_page.dart';
import 'package:provider/provider.dart';

class _TestKasirProvider extends KasirProvider {
  _TestKasirProvider(this._seedProducts);

  final List<Product> _seedProducts;

  @override
  List<Product> get products => _seedProducts;

  @override
  Future<void> fetchProducts({String? query, bool forceRefresh = false}) async {}
}

Product _product({
  int id = 1,
  String sku = '853243',
  String name = 'PEPSODENT WHITE 70GR',
  String? barcode = '8999999000123',
  double price = 5000,
  int stock = 5,
  int minStock = 2,
}) {
  return Product(
    id: id,
    sku: sku,
    name: name,
    barcode: barcode,
    price: price,
    costPrice: 4000,
    stock: stock,
    minStock: minStock,
    uom: {'symbol': 'PCS', 'name': 'Pieces'},
    productUoms: const [],
  );
}

Widget _wrap(KasirProvider provider, Size size) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: ChangeNotifierProvider<KasirProvider>.value(
      value: provider,
      child: const MaterialApp(
        home: SalesPage(isActive: false),
      ),
    ),
  );
}

void main() {
  testWidgets('mobile POS adds item, steps qty, and opens checkout with quick cash',
      (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final kasir = _TestKasirProvider([_product()]);
    await tester.pumpWidget(_wrap(kasir, const Size(360, 760)));
    await tester.pump();

    expect(find.text('PEPSODENT WHITE 70GR'), findsOneWidget);
    expect(find.text('Keranjang kosong'), findsOneWidget);

    await tester.tap(find.text('PEPSODENT WHITE 70GR'));
    await tester.pump();

    expect(kasir.cart.length, 1);
    expect(kasir.cart.first['qty'], 1);
    expect(find.text('1 produk · 1 item'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah jumlah').first);
    await tester.pump();
    expect(kasir.cart.first['qty'], 2);

    await tester.tap(find.text('Bayar'));
    await tester.pumpAndSettle();

    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.text('Uang Pas'), findsOneWidget);

    await tester.tap(find.text('Uang Pas'));
    await tester.pump();

    expect(find.text('Kembalian: Rp 0'), findsOneWidget);
  });

  testWidgets('wide POS renders 2-column grid and side cart without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final kasir = _TestKasirProvider([
      _product(id: 1, name: 'PEPSODENT WHITE 70GR', price: 5000, stock: 5),
      _product(id: 2, sku: '002', name: 'INDOMIE GORENG', price: 3500, stock: 0),
    ]);
    await tester.pumpWidget(_wrap(kasir, const Size(1100, 800)));
    await tester.pump();

    expect(find.text('Keranjang (0)'), findsOneWidget);
    expect(find.text('Bayar Sekarang'), findsOneWidget);
    expect(find.text('Habis'), findsOneWidget);
  });
}
