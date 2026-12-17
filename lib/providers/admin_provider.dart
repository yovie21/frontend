import 'package:flutter/material.dart';
import '../../data/services/services.dart';
import '../../data/models/models.dart';
import '../../data/dto/dto.dart';

class AdminProvider extends ChangeNotifier {
  List<Product> _products = [];
  List<Category> _categories = [];
  List<Uom> _uoms = [];
  final List<Supplier> _suppliers = [];
  List<User> _users = [];
  bool _isLoading = false;
  int _productRequestId = 0;
  String? _errorMessage;

  List<Product> get products => _products;
  List<Category> get categories => _categories;
  List<Uom> get uoms => _uoms;
  List<Supplier> get suppliers => _suppliers;
  List<User> get users => _users;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // PRODUCTS
  Future<void> fetchProducts({String? query, bool forceRefresh = false}) async {
    final requestId = ++_productRequestId;
    final normalizedQuery = query?.trim();
    if (!forceRefresh &&
        _products.isNotEmpty &&
        (normalizedQuery == null || normalizedQuery.isEmpty)) return;
    if (_products.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }
    _errorMessage = null;
    try {
      final products = await ProductService.getProducts(query: normalizedQuery);
      if (requestId != _productRequestId) return;
      _products = products;
    } catch (e) {
      if (requestId != _productRequestId) return;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      if (requestId == _productRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> createProduct(ProductDto dto) async {
    try {
      final created = await ProductService.createProduct(dto);
      // Tambah langsung ke list lokal di depan — tidak perlu tunggu roundtrip fetch ulang
      _products.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(int id, ProductDto dto) async {
    try {
      final updated = await ProductService.updateProduct(id, dto);
      final idx = _products.indexWhere((p) => p.id == id);
      if (idx != -1) {
        // Pertahankan stok lama jika response update belum menyertakan stok
        final oldStock = _products[idx].stock;
        final merged = Product(
          id: updated.id,
          sku: updated.sku,
          barcode: updated.barcode,
          name: updated.name,
          categoryId: updated.categoryId,
          category: updated.category ?? _products[idx].category,
          uomId: updated.uomId,
          uom: updated.uom ?? _products[idx].uom,
          price: updated.price,
          costPrice: updated.costPrice,
          minStock: updated.minStock,
          stock: updated.stock != 0 ? updated.stock : oldStock,
          productUoms: updated.productUoms ?? _products[idx].productUoms,
        );
        _products[idx] = merged;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(int id) async {
    try {
      await ProductService.deleteProduct(id);
      _products.removeWhere((p) => p.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // CATEGORIES
  Future<void> fetchCategories({bool forceRefresh = false}) async {
    if (!forceRefresh && _categories.isNotEmpty) return;
    try {
      _categories = await CategoryService.getCategories();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  Future<bool> createCategory(String name, {int? parentId}) async {
    try {
      final c = await CategoryService.createCategory(name, parentId: parentId);
      _categories.insert(0, c);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCategory(int id, String name, {int? parentId}) async {
    try {
      final c =
          await CategoryService.updateCategory(id, name, parentId: parentId);
      final idx = _categories.indexWhere((x) => x.id == id);
      if (idx != -1) _categories[idx] = c;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCategory(int id) async {
    try {
      await CategoryService.deleteCategory(id);
      _categories.removeWhere((x) => x.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // UOMS
  Future<void> fetchUoms({bool forceRefresh = false}) async {
    if (!forceRefresh && _uoms.isNotEmpty) return;
    try {
      _uoms = await UomService.getUoms();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  Future<bool> createUom(String name, {String? symbol}) async {
    try {
      final u = await UomService.createUom(name, symbol: symbol);
      _uoms.insert(0, u);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUom(int id, String name, {String? symbol}) async {
    try {
      final u = await UomService.updateUom(id, name, symbol: symbol);
      final idx = _uoms.indexWhere((x) => x.id == id);
      if (idx != -1) _uoms[idx] = u;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteUom(int id) async {
    try {
      await UomService.deleteUom(id);
      _uoms.removeWhere((x) => x.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // USERS
  Future<void> fetchUsers() async {
    if (_users.isEmpty) {
      _isLoading = true;
      notifyListeners();
    }
    _errorMessage = null;
    try {
      _users = await UserService.getUsers();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createUser(String username, String password, String role) async {
    try {
      await UserService.createUser(username, password, role);
      await fetchUsers();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateUser(int id,
      {String? username, String? password, String? role}) async {
    try {
      await UserService.updateUser(id,
          username: username, password: password, role: role);
      await fetchUsers();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteUser(int id) async {
    try {
      await UserService.deleteUser(id);
      await fetchUsers();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // SUPPLIERS
  Future<void> fetchSuppliers({bool forceRefresh = false}) async {
    if (!forceRefresh && _suppliers.isNotEmpty) return;
    try {
      _suppliers.clear();
      _suppliers.addAll(await SupplierService.getSuppliers());
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  Future<bool> createSupplier(Map<String, dynamic> data) async {
    try {
      await SupplierService.createSupplier(data);
      await fetchSuppliers(forceRefresh: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateSupplier(int id, Map<String, dynamic> data) async {
    try {
      await SupplierService.updateSupplier(id, data);
      await fetchSuppliers(forceRefresh: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSupplier(int id) async {
    try {
      await SupplierService.deleteSupplier(id);
      await fetchSuppliers(forceRefresh: true);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  // INITIAL LOAD
  Future<void> initAdminData() async {
    await Future.wait([
      fetchProducts(),
      fetchCategories(),
      fetchUoms(),
      fetchUsers(),
    ]);
  }

  Future<List<dynamic>> fetchStockHistory(int productId) async {
    try {
      return await StockServiceExt.getStockHistory(productId);
    } catch (_) {
      return [];
    }
  }

  Future<List<dynamic>> fetchSupplierReturns() async {
    try {
      return await SupplierReturnService.getSupplierReturns();
    } catch (_) {
      return [];
    }
  }

  Future<bool> createSupplierReturn({
    required int supplierId,
    required int productId,
    required int qty,
    required String reason,
  }) async {
    try {
      await SupplierReturnService.createSupplierReturn(
        supplierId: supplierId,
        productId: productId,
        qty: qty,
        reason: reason,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}
