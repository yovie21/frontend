import 'dart:async';
import 'package:flutter/material.dart';
import '../services/app_updater.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../data/models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import 'admin/dashboard_page.dart';
import 'admin/product_page.dart';
import 'admin/category_page.dart';
import 'kasir/sales_page.dart';
import 'kasir/receipt_page.dart';
import 'gudang/stock_opname_page.dart';
import 'admin/menu_page.dart';
import 'auth/login_page.dart';

class MainShell extends StatefulWidget {
  final User? user;
  const MainShell({this.user, super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  int _productStockFilter = 0;
  User? _user;
  final GlobalKey<DashboardPageState> _dashboardKey =
      GlobalKey<DashboardPageState>();
  Timer? _bgSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _user = widget.user;
    if (_user == null) {
      _loadUser();
    }
    // Background polling tiap 12 detik agar data selalu terbarui otomatis
    _bgSyncTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted) return;
      _syncCurrentTab();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bgSyncTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _syncCurrentTab();
    }
  }

  void _syncCurrentTab() {
    final role = _user?.role ?? 'kasir';
    if (role == 'admin') {
      if (_index == 0) {
        _dashboardKey.currentState?.refreshData(showSpinner: false);
      } else if (_index == 1) {
        context.read<AdminProvider>().fetchProducts(forceRefresh: true);
      } else if (_index == 2) {
        context.read<AdminProvider>().fetchCategories(forceRefresh: true);
      }
    } else if (role == 'gudang') {
      if (_index == 0) {
        _dashboardKey.currentState?.refreshData(showSpinner: false);
      }
    }
  }

  Future<void> _loadUser() async {
    final auth = context.read<AuthProvider>();
    await auth.checkAuth();
    if (mounted) {
      setState(() => _user = auth.user);
    }
  }

  void _onTabTapped(int i) {
    setState(() => _index = i);
    // Langsung refresh data halaman yang baru dibuka
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncCurrentTab());
  }

  @override
  Widget build(BuildContext context) {
    final role = _user?.role ?? 'kasir';
    final pages = _buildPages(role);

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index < pages.length ? _index : 0,
          children: pages,
        ),
      ),
      bottomNavigationBar: _buildNav(role),
    );
  }

  List<Widget> _buildPages(String role) {
    switch (role) {
      case 'admin':
        return [
          DashboardPage(
            key: _dashboardKey,
            onNavigate: _onTabTapped,
            onStockFilter: (filter) =>
                setState(() => _productStockFilter = filter),
          ),
          ProductPage(initialStockFilter: _productStockFilter),
          const CategoryPage(),
          SalesPage(isActive: _index == 3),
          ReceiptPage(isActive: _index == 4),
          const StockOpnamePage(),
          const MenuPage(),
        ];
      case 'gudang':
        return [
          DashboardPage(key: _dashboardKey, onNavigate: _onTabTapped),
          const StockOpnamePage(),
          const MenuPage(),
        ];
      default:
        return [
          SalesPage(isActive: _index == 0),
          const ReceiptPage(),
          const MenuPage(),
        ];
    }
  }

  Widget _buildNav(String role) {
    List<BottomNavigationBarItem> items;
    switch (role) {
      case 'admin':
        items = const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'Produk'),
          BottomNavigationBarItem(
              icon: Icon(Icons.category_outlined),
              activeIcon: Icon(Icons.category),
              label: 'Kategori'),
          BottomNavigationBarItem(
              icon: Icon(Icons.point_of_sale_outlined),
              activeIcon: Icon(Icons.point_of_sale),
              label: 'POS'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Riwayat'),
          BottomNavigationBarItem(
              icon: Icon(Icons.warehouse_outlined),
              activeIcon: Icon(Icons.warehouse),
              label: 'Stok'),
          BottomNavigationBarItem(
              icon: Icon(Icons.menu_outlined),
              activeIcon: Icon(Icons.menu),
              label: 'Menu'),
        ];
        break;
      case 'gudang':
        items = const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          BottomNavigationBarItem(
              icon: Icon(Icons.warehouse_outlined),
              activeIcon: Icon(Icons.warehouse),
              label: 'Stok Opname'),
          BottomNavigationBarItem(
              icon: Icon(Icons.menu_outlined),
              activeIcon: Icon(Icons.menu),
              label: 'Menu'),
        ];
        break;
      default:
        items = const [
          BottomNavigationBarItem(
              icon: Icon(Icons.point_of_sale_outlined),
              activeIcon: Icon(Icons.point_of_sale),
              label: 'POS'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Riwayat'),
          BottomNavigationBarItem(
              icon: Icon(Icons.menu_outlined),
              activeIcon: Icon(Icons.menu),
              label: 'Menu'),
        ];
    }

    final selectedIndex = _index < items.length ? _index : 0;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withOpacity(0.07),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: List.generate(items.length, (index) {
                final selected = selectedIndex == index;
                final item = items[index];
                return SizedBox(
                  width: role == 'admin' ? 72 : 96,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Material(
                      color: selected
                          ? AppColors.primary.withOpacity(0.09)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _onTabTapped(index),
                        child: Semantics(
                          button: true,
                          selected: selected,
                          label: item.label,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconTheme(
                                data: IconThemeData(
                                  size: 21,
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                                child: selected ? item.activeIcon : item.icon,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.label ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1.1,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.successBg,
                child: Icon(Icons.person, color: AppColors.primary),
              ),
              title: Text(auth.user?.username ?? 'Pengguna',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Role: ${auth.user?.role.toUpperCase() ?? '-'}'),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.system_update_alt, color: AppColors.primary),
              title: const Text('Pembaruan aplikasi'),
              subtitle: const Text('Cek versi terbaru'),
              onTap: () => AppUpdater.check(context, showCurrent: true),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: AppColors.alertFg),
              title: const Text('Keluar / Logout',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: AppColors.alertFg)),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Konfirmasi Logout'),
                    content: const Text(
                        'Apakah Anda yakin ingin keluar dari aplikasi?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.alertFg),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await auth.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (route) => false,
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
