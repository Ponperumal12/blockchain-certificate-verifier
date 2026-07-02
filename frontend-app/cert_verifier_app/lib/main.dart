import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'screens/issuer_screen.dart';
import 'screens/verifier_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Lock to portrait orientation for a consistent credential-card experience.
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // Transparent system bars for an immersive dark-mode look.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const CertVaultApp());
}

class CertVaultApp extends StatelessWidget {
  const CertVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CertVault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const MainShell(),
    );
  }
}

/// ─── Main Shell ──────────────────────────────────────────────────────────────
/// Houses the BottomNavigationBar and the two primary screens.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  // Using IndexedStack to preserve screen state across tab switches.
  static const List<Widget> _screens = [
    IssuerScreen(),
    VerifierScreen(),
  ];

  void _onTabTapped(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTabTapped,
        backgroundColor: Colors.transparent,
        elevation: 0,
        items: [
          BottomNavigationBarItem(
            icon: _buildTabIcon(
                icon: Icons.workspace_premium_outlined,
                activeIcon: Icons.workspace_premium,
                isActive: _selectedIndex == 0),
            label: 'Issue',
          ),
          BottomNavigationBarItem(
            icon: _buildTabIcon(
                icon: Icons.qr_code_scanner,
                activeIcon: Icons.qr_code,
                isActive: _selectedIndex == 1),
            label: 'Verify',
          ),
        ],
      ),
    );
  }

  Widget _buildTabIcon({
    required IconData icon,
    required IconData activeIcon,
    required bool isActive,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 16),
      decoration: BoxDecoration(
        // ignore: deprecated_member_use
        color: isActive
            ? AppColors.gold.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: isActive
            ? Border.all(
                // ignore: deprecated_member_use
                color: AppColors.gold.withValues(alpha: 0.3))
            : null,
      ),
      child: Icon(
        isActive ? activeIcon : icon,
        size: 22,
        color: isActive ? AppColors.gold : AppColors.textMuted,
      ),
    );
  }
}
