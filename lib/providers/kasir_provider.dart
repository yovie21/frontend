import 'package:flutter/material.dart';
import '../core/http_client.dart';
import '../../data/services/services.dart';
import '../../data/models/models.dart';
import '../../data/dto/dto.dart';

class KasirProvider extends ChangeNotifier {
  List<Product> _products = [];
  final List<Map<String, dynamic>> _cart = [];
  List<Sale> _salesHistory = [];
  String? _salesHistoryError;
  bool _isLoading = false;
  bool _isCheckingOut = false;
  String? _errorMessage;

  List<Product> get products => _products;
  List<Map<String, dynamic>> get cart => _cart;
  List<Sale> get salesHistory => _salesHistory;
  String? get salesHistoryError => _salesHistoryError;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  double get subtotal => _cart.fold(0,
      (sum, item) => sum + ((item['price'] as double) * (item['qty'] as int)));

  Future<void> fetchProducts({String? query, bool forceRefresh = false}) async {
    if (_products.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }
    _errorMessage = null;
    try {
      _products = await ProductService.getProducts(query: query);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  int _getUsedBaseStock(int productId, {String? excludeKey}) {
    int used = 0;
    for (final item in _cart) {
      if (item['id'] == productId && item['key'] != excludeKey) {
        used += (item['qty'] as int) * (item['conversionFactor'] as int? ?? 1);
      }
    }
    return used;
  }

  int getAvailableStock(Product p) {
    return (p.stock - _getUsedBaseStock(p.id)).clamp(0, p.stock);
  }

  bool addToCart(Product p,
      {double? customPrice, String? uomSymbol, int conversionFactor = 1}) {
    final cartKey = '${p.id}_${uomSymbol ?? 'base'}';
    final idx = _cart.indexWhere((i) => i['key'] == cartKey);
    final selectedPrice = customPrice ?? p.price;
    final symbol = uomSymbol ?? p.uom?['symbol'] ?? 'pcs';

    final usedByOthers = _getUsedBaseStock(p.id, excludeKey: cartKey);
    final currentQtyInRow = idx >= 0 ? (_cart[idx]['qty'] as int) : 0;
    final neededBaseQty = (currentQtyInRow + 1) * conversionFactor;

    if (usedByOthers + neededBaseQty <= p.stock) {
      if (idx >= 0) {
        _cart[idx]['qty'] = currentQtyInRow + 1;
      } else {
        _cart.add({
          'key': cartKey,
          'id': p.id,
          'sku': p.sku,
          'name': p.name,
          'price': selectedPrice,
          'qty': 1,
          'uomSymbol': symbol,
          'conversionFactor': conversionFactor,
          'maxStock': p.stock,
        });
      }
      notifyListeners();
      return true;
    }
    notifyListeners();
    return false;
  }

  bool updateCartQty(String key, int delta) {
    final idx = _cart.indexWhere((i) => i['key'] == key);
    if (idx >= 0) {
      final newQty = (_cart[idx]['qty'] as int) + delta;
      final factor = (_cart[idx]['conversionFactor'] as int? ?? 1);
      final productId = _cart[idx]['id'] as int;
      final maxStock = (_cart[idx]['maxStock'] as int);

      if (newQty <= 0) {
        _cart.removeAt(idx);
        notifyListeners();
        return true;
      } else {
        final usedByOthers = _getUsedBaseStock(productId, excludeKey: key);
        if (usedByOthers + (newQty * factor) <= maxStock) {
          _cart[idx]['qty'] = newQty;
          notifyListeners();
          return true;
        } else {
          notifyListeners();
          return false;
        }
      }
    }
    return false;
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<Sale?> checkout(double cashPaid,
      {double discount = 0, String paymentMethod = 'tunai'}) async {
    final due = (subtotal - discount).clamp(0, double.infinity);
    final paid = paymentMethod == 'tunai' ? cashPaid : due;
    if (_cart.isEmpty ||
        _isCheckingOut ||
        (paymentMethod == 'tunai' && paid < due)) return null;
    _isCheckingOut = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final items = _cart
          .map((i) => {
                'productId': i['id'],
                'qty': i['qty'],
                'unitPrice': i['price'],
                'conversionFactor': i['conversionFactor'] ?? 1,
                'uomSymbol': i['uomSymbol'],
                'discount': 0.0,
              })
          .toList();

      final dto = CheckoutDto(
          items: items,
          cashPaid: paid.toDouble(),
          discount: discount,
          paymentMethod: paymentMethod);
      final key = await HttpClient.checkoutKey();
      final sale = await SaleService.checkout(dto, idempotencyKey: key);
      await HttpClient.rotateCheckoutKey();
      _cart.clear();
      notifyListeners();
      fetchProducts(forceRefresh: true);
      return sale;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      return null;
    } finally {
      _isCheckingOut = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSalesHistory() async {
    _isLoading = true;
    _salesHistoryError = null;
    notifyListeners();
    try {
      _salesHistory = await SaleService.getSales();
    } catch (e) {
      _salesHistoryError = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
