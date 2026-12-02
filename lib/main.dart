import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';
import 'login_screen.dart';
import 'tabs/ekspedisi_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/katalog_tab.dart';
import 'tabs/log_profil_tab.dart';
import 'tabs/maintenance_tab.dart';
import 'tabs/peminjaman_tab.dart';
import 'utils/export_utils.dart';
import 'utils/notification_service.dart';
import 'widgets/responsive_layout.dart';

const String supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://YOUR_PROJECT_ID.supabase.co',
);

const String supabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'YOUR_SUPABASE_PUBLISHABLE_KEY',
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  await NotificationService.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        title: 'Logistik Beruang Merah',
        debugShowCheckedModeBanner: false,
        themeMode: _themeMode,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F766E),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF1F5F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF10B981),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF09090B),
          cardTheme: const CardThemeData(color: Color(0xFF18181B)),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF27272A),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF3F3F46)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF3F3F46)),
            ),
          ),
        ),
        home: AuthGate(
          onToggleTheme: _toggleTheme,
          isDarkMode: _themeMode == ThemeMode.dark,
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const AuthGate({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final isInit = context.select<AppState, bool>((s) => s.isInitializingAuth);
    final user = context.select<AppState, dynamic>((s) => s.currentUser);

    if (isInit) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (user == null) {
      return LoginScreen(onToggleTheme: onToggleTheme);
    }
    return HomeScreen(
      onToggleTheme: onToggleTheme,
      isDarkMode: isDarkMode,
    );
  }
}

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  void _navigateToTab(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _handleExport(AppState state, {required bool isPdf}) async {
    try {
      if (_currentIndex == 1) {
        isPdf
            ? await ExportUtils.exportKatalogPdf(state.filteredItems)
            : await ExportUtils.exportKatalogExcel(state.filteredItems);
      } else if (_currentIndex == 2) {
        isPdf
            ? await ExportUtils.exportLoansPdf(
                state.filteredLoans, state.items)
            : await ExportUtils.exportLoansExcel(
                state.filteredLoans, state.items);
      } else if (_currentIndex == 4) {
        isPdf
            ? await ExportUtils.exportMaintenancePdf(
                state.filteredMaintenance, state.items)
            : await ExportUtils.exportMaintenanceExcel(
                state.filteredMaintenance, state.items);
      } else {
        isPdf
            ? await ExportUtils.exportKatalogPdf(state.items)
            : await ExportUtils.exportKatalogExcel(state.items);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor laporan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tabs = [
      HomeTab(onNavigateToTab: _navigateToTab),
      const KatalogTab(),
      const PeminjamanTab(),
      const EkspedisiTab(),
      const MaintenanceTab(),
      const LogProfilTab(),
    ];

    final alertCount =
        state.pendingLoansCount + state.dueTodayOrOverdueLoans.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF18181B) : Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/logo.jpg',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const CircleAvatar(
                  radius: 17,
                  backgroundColor: Color(0xFF991B1B),
                  child: Icon(Icons.pets, size: 18, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'KORSA BERUANG MERAH',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: Color(0xFFEF4444),
                  ),
                ),
                Text(
                  '${user?.namaLapangan ?? '-'} • ${user?.divisi ?? '-'}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.isDarkMode ? 'Mode Terang' : 'Mode Gelap',
            icon: Icon(
              widget.isDarkMode ? Icons.light_mode : Icons.dark_mode,
              size: 20,
            ),
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            tooltip: 'Ekspor Excel',
            icon: const Icon(Icons.table_view,
                color: Color(0xFF10B981), size: 20),
            onPressed: () => _handleExport(state, isPdf: false),
          ),
          IconButton(
            tooltip: 'Ekspor PDF',
            icon: const Icon(Icons.picture_as_pdf,
                color: Color(0xFFF59E0B), size: 20),
            onPressed: () => _handleExport(state, isPdf: true),
          ),
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 14, left: 6),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: state.isAdmin
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                        : const Color(0xFF10B981).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: state.isAdmin
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF10B981),
                    ),
                  ),
                  child: Text(
                    user.divisi.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: state.isAdmin
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFF34D399),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Row(
        children: [
          if (isDesktop)
            NavigationRail(
              extended: true,
              backgroundColor:
                  isDark ? const Color(0xFF18181B) : Colors.white,
              selectedIndex: _currentIndex,
              onDestinationSelected: _navigateToTab,
              indicatorColor:
                  const Color(0xFF10B981).withValues(alpha: 0.18),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard, color: Color(0xFF10B981)),
                  label: Text('Beranda'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon:
                      Icon(Icons.inventory_2, color: Color(0xFF10B981)),
                  label: Text('Katalog Alat'),
                ),
                NavigationRailDestination(
                  icon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.assignment_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child:
                        const Icon(Icons.assignment, color: Color(0xFF10B981)),
                  ),
                  label: const Text('Peminjaman'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.terrain_outlined),
                  selectedIcon: Icon(Icons.terrain, color: Color(0xFF10B981)),
                  label: Text('Ekspedisi'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build, color: Color(0xFF10B981)),
                  label: Text('Perbaikan'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person, color: Color(0xFF10B981)),
                  label: Text('Log & Profil'),
                ),
              ],
            ),
          if (isDesktop) const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(index: _currentIndex, children: tabs),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: _navigateToTab,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Beranda',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Katalog',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.assignment_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.assignment),
                  ),
                  label: 'Pinjam',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.terrain_outlined),
                  selectedIcon: Icon(Icons.terrain),
                  label: 'Ekspedisi',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build),
                  label: 'Servis',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profil',
                ),
              ],
            ),
    );
  }
}
