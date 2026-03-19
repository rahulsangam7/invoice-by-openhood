import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'utils/helpers.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/clients/client_list_screen.dart';
import 'screens/invoices/documents_screen.dart';
import 'screens/business/business_list_screen.dart';
import 'screens/business/business_form_screen.dart';
import 'screens/clients/client_form_screen.dart';
import 'screens/invoices/invoice_form_screen.dart';
import 'widgets/ai_insights.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // White status bar with dark icons
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  final appState = AppState();
  await appState.init();

  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      child: const InvoiceByOpenHoodApp(),
    ),
  );
}

class InvoiceByOpenHoodApp extends StatelessWidget {
  const InvoiceByOpenHoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final accentHex = state.activeBusiness.accentColor.isNotEmpty
            ? state.activeBusiness.accentColor
            : defaultAccent;
        final accentColor = Color(
          int.parse(accentHex.replaceFirst('#', 'FF'), radix: 16),
        );

        return MaterialApp(
          title: 'Invoice by OpenHood',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            primaryColor: accentColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: accentColor,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
            textTheme: const TextTheme().apply(fontFamily: 'Inter'),
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.white.withValues(alpha: 0.8),
              foregroundColor: const Color(0xFF0F172A),
              elevation: 0,
              scrolledUnderElevation: 0.5,
              centerTitle: false,
              titleTextStyle: TextStyle(fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
              ),
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: const Color(0xFFE2E8F0).withValues(alpha: 0.8)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accentColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              hintStyle: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ),
          home: const MainShell(),
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _showCreateChooser() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'What would you like to create?',
              style: TextStyle(fontFamily: 'Inter',fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  // Navigate to new business form (no pre-persist)
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const BusinessFormScreen(),
                  ));
                },
                icon: const Icon(Icons.business_outlined, size: 18),
                label: Text('Add New Business', style: TextStyle(fontFamily: 'Inter',
                  fontSize: 13, fontWeight: FontWeight.w600,
                )),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _CreateOption(
                    icon: Icons.person_add_outlined,
                    label: 'Client',
                    color: const Color(0xFF64748B),
                    bgColor: const Color(0xFFF8FAFC),
                    borderColor: const Color(0xFFE2E8F0),
                    onTap: () {
                      Navigator.pop(ctx);
                      // Navigate to new client form (no pre-persist)
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const ClientFormScreen(isNew: true),
                      ));
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CreateOption(
                    icon: Icons.description_outlined,
                    label: 'Quote',
                    color: const Color(0xFF7C3AED),
                    bgColor: const Color(0xFFF5F3FF),
                    borderColor: const Color(0xFFDDD6FE),
                    onTap: () {
                      Navigator.pop(ctx);
                      // Navigate to new quote form (no pre-persist)
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const InvoiceFormScreen(docType: 'quote'),
                      ));
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CreateOption(
                    icon: Icons.receipt_long_outlined,
                    label: 'Invoice',
                    color: Theme.of(context).primaryColor,
                    bgColor: Theme.of(context).primaryColor.withValues(alpha: 0.06),
                    borderColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                    onTap: () {
                      Navigator.pop(ctx);
                      // Navigate to new invoice form (no pre-persist)
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const InvoiceFormScreen(docType: 'invoice'),
                      ));
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final accentColor = Theme.of(context).primaryColor;

    // If no business set up, show onboarding
    if (state.needsOnboarding) {
      return _OnboardingScreen();
    }

    // New nav: Home(0), Documents(1), _create_(2), Clients(3), Business(4)
    final screens = [
      const DashboardScreen(),
      const DocumentsScreen(),
      const SizedBox.shrink(), // placeholder for create
      const ClientListScreen(),
      const BusinessListScreen(),
    ];

    return Scaffold(
      body: Column(
        children: [
          // Storage warning banner
          if (state.storageWarning)
            Material(
              color: const Color(0xFFFEF2F2),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 18,
                          color: Color(0xFFDC2626)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Data could not be saved. Storage may be full.',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 12,
                              fontWeight: FontWeight.w500, color: Color(0xFFDC2626)),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => state.dismissStorageWarning(),
                        child: const Icon(Icons.close, size: 16,
                            color: Color(0xFFDC2626)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                IndexedStack(
                  index: _currentIndex == 2 ? 0 : _currentIndex,
                  children: screens,
                ),
                if (state.activeBusiness.name.isNotEmpty)
                  Positioned(
                    right: 16,
                    bottom: 90,
                    child: AiInsightsFab(),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          border: Border(
            top: BorderSide(color: const Color(0xFFE2E8F0).withValues(alpha: 0.8)),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  label: 'Home',
                  isSelected: _currentIndex == 0,
                  accentColor: accentColor,
                  onTap: () => setState(() => _currentIndex = 0),
                ),
                _NavItem(
                  icon: Icons.description_outlined,
                  label: 'Documents',
                  isSelected: _currentIndex == 1,
                  accentColor: accentColor,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: _showCreateChooser,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, -12),
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: accentColor,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _NavItem(
                  icon: Icons.people_outline_rounded,
                  label: 'Clients',
                  isSelected: _currentIndex == 3,
                  accentColor: accentColor,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
                _NavItem(
                  icon: Icons.business_outlined,
                  label: 'Business',
                  isSelected: _currentIndex == 4,
                  accentColor: accentColor,
                  onTap: () => setState(() => _currentIndex = 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Onboarding Screen (first-run: no business set up) ──────────────────────

class _OnboardingScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).primaryColor;
    final state = context.read<AppState>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(Icons.business_center_outlined,
                      size: 40, color: accentColor),
                ),
                const SizedBox(height: 24),
                Text(
                  'Welcome to Invoice',
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Set up your business to start creating\ninvoices and quotes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 15,
                    color: const Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => BusinessFormScreen(
                          businessId: state.activeBusiness.id,
                        ),
                      ));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Set Up Business',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Business Switcher Chip (for use in app bars) ───────────────────────────

class BusinessSwitcherChip extends StatelessWidget {
  const BusinessSwitcherChip({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final biz = state.activeBusiness;
    final accentColor = Theme.of(context).primaryColor;

    return GestureDetector(
      onTap: () => _showBusinessPicker(context, state),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accentColor.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                biz.name.isNotEmpty ? biz.name : 'Select Business',
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down, size: 16, color: accentColor),
          ],
        ),
      ),
    );
  }

  void _showBusinessPicker(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Switch Business',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 16, fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...state.businesses.where((b) => b.name.isNotEmpty).map((biz) {
              final isActive = biz.id == state.activeBusinessId;
              return ListTile(
                leading: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _hexToColor(biz.accentColor.isNotEmpty
                        ? biz.accentColor : defaultAccent),
                    shape: BoxShape.circle,
                  ),
                ),
                title: Text(
                  biz.name,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: isActive
                    ? const Icon(Icons.check, size: 18, color: Color(0xFF059669))
                    : null,
                onTap: () {
                  state.setActiveBusiness(biz.id);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

Color _hexToColor(String hex) {
  final h = hex.replaceAll('#', '');
  if (h.length == 6) {
    return Color(int.parse('FF$h', radix: 16));
  }
  return const Color(0xFF6366f1);
}

// ─── Nav Item ────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 150),
              child: Icon(
                icon,
                size: 22,
                color: isSelected ? accentColor : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isSelected ? accentColor : const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _CreateOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: color),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
