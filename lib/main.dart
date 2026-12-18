import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/collection/collection_screen.dart';
import 'screens/drawing/drawing_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/library/library_screen.dart';
import 'screens/login/dialogs/login_time_limit_dialog.dart';
import 'screens/login/login_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'utils/app_config.dart';
import 'utils/responsive.dart';
import 'widgets/app_loading.dart';
import 'widgets/app_screen_background.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.init();
  runApp(const SketchTaleApp());
}

class SketchTaleApp extends StatefulWidget {
  const SketchTaleApp({super.key});

  @override
  State<SketchTaleApp> createState() => _SketchTaleAppState();
}

class _SketchTaleAppState extends State<SketchTaleApp> {
  final AppState _appState = AppState();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _wasTimeLimitLocked = false;

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onAppStateChanged);
  }

  void _onAppStateChanged() {
    final isLocked = _appState.isTimeLimitLocked;
    if (isLocked && !_wasTimeLimitLocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
    _wasTimeLimitLocked = isLocked;
  }

  @override
  void dispose() {
    _appState.removeListener(_onAppStateChanged);
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'SketchTale - Xứ Sở Tranh Vẽ Kỳ Diệu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: GoogleFonts.nunito().fontFamily,
        scaffoldBackgroundColor: AppColors.surface,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.surface,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          tertiary: AppColors.tertiary,
        ),
      ),
      home: ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          if (_appState.isInitializingSession) {
            return const AppLoadingScreen(
              label: 'Chào Mừng Bé Đến Với SketchTale!',
              subtitle:
                  'Mèo Miu đang mở cánh cửa Xứ Sở Tranh Vẽ và những câu chuyện kỳ diệu...',
            );
          }
          if (!_appState.isLoggedIn) {
            return LoginScreen(
              appState: _appState,
              onLoginSuccess: () {},
            );
          }
          if (_appState.isTimeLimitLocked) {
            return PopScope(
              canPop: false,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: AppScreenBackground(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: Colors.black.withValues(alpha: 0.65)),
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: LoginTimeLimitDialog(
                            isLockedMode: true,
                            onAcknowledge: () {},
                            onRefreshLimit: _appState.refreshDailyLimitStatus,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return MainShellScreen(appState: _appState);
        },
      ),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  final AppState appState;

  const MainShellScreen({super.key, required this.appState});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0; // 0: Khám phá, 1: Bé Vẽ Tranh, 2: Kể Chuyện, 3: Tủ Đồ
  int _previousIndex = 0;

  void _switchTab(int index) {
    if (index == _currentIndex) return;
    setState(() {
      if (_currentIndex != 1) {
        _previousIndex = _currentIndex;
      }
      _currentIndex = index;
    });
    if (index == 3) {
      widget.appState.syncCompletedStoriesFromBackend().then((_) {
        widget.appState.syncQuizHistoryFromBackend();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appState.startDailyUsageTracker();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      widget.appState.flushAccumulatedUsageSeconds();
    } else if (state == AppLifecycleState.resumed) {
      widget.appState.resetUsageTimerAnchor();
      widget.appState.refreshDailyLimitStatus();
    }
  }

  void _showProfileMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(9999),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.outline, width: 1.5),
                    ),
                    child: ClipOval(
                      child: widget.appState.childAvatarAsset.startsWith('http')
                          ? Image.network(
                              widget.appState.childAvatarAsset,
                              width: 52,
                              height: 52,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.person_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            )
                          : Image.asset(
                              widget.appState.childAvatarAsset,
                              width: 52,
                              height: 52,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.person_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.appState.kidName,
                      style: AppTypography.headlineMd(
                        color: AppColors.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Squishy3DButton.primary(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  setState(() => _currentIndex = 3);
                },
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.onPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Hồ Sơ Của Bé',
                      style: AppTypography.labelMd(color: AppColors.onPrimary)
                          .copyWith(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Squishy3DButton.quiet(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  widget.appState.logout();
                },
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.logout_rounded,
                      color: AppColors.onSurface,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Đăng Xuất',
                      style: AppTypography.labelMd(
                        color: AppColors.onSurface,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: false,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: [
                    HomeScreen(
                      appState: state,
                      onOpenDrawing: () => _switchTab(1),
                      onOpenLibrary: () => _switchTab(2),
                      onOpenCollection: () => _switchTab(3),
                      onOpenProfileMenu: _showProfileMenu,
                    ),
                    DrawingScreen(
                      appState: state,
                      onOpenCollection: () => _switchTab(3),
                      onBack: () =>
                          _switchTab(_previousIndex == 1 ? 0 : _previousIndex),
                    ),
                    LibraryScreen(
                      appState: state,
                      onOpenDrawing: () => _switchTab(1),
                    ),
                    CollectionScreen(
                      appState: state,
                      onOpenDrawing: () => _switchTab(1),
                      onOpenLibrary: () => _switchTab(2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _currentIndex == 1
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    Responsive.horizontalPadding(context),
                    10,
                    Responsive.horizontalPadding(context),
                    14,
                  ),
                  child: Center(
                    heightFactor: 1.0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            height: 66,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest
                                  .withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.outline,
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x16001050),
                                  offset: Offset(0, 4),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            // Tab 0: Khám phá
                            Expanded(
                              child: _buildBottomNavItem(
                                index: 0,
                                icon: Icons.explore_rounded,
                                label: 'Khám Phá',
                                isSelected: _currentIndex == 0,
                              ),
                            ),
                            // Tab 1: Vẽ tranh
                            Expanded(
                              child: _buildBottomNavItem(
                                index: 1,
                                icon: Icons.palette_rounded,
                                label: 'Bé Vẽ',
                                isSelected: _currentIndex == 1,
                              ),
                            ),
                            // Tab 2: Thư viện
                            Expanded(
                              child: _buildBottomNavItem(
                                index: 2,
                                icon: Icons.menu_book_rounded,
                                label: 'Kho Truyện',
                                isSelected: _currentIndex == 2,
                              ),
                            ),
                            // Tab 3: Hồ sơ bé
                            Expanded(
                              child: _buildBottomNavItem(
                                index: 3,
                                icon: Icons.stars_rounded,
                                label: 'Góc Của Bé',
                                isSelected: _currentIndex == 3,
                              ),
                            ),
                          ],
                        ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildBottomNavItem({
    required int index,
    required IconData icon,
    String? imageAsset,
    required String label,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _switchTab(index),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: isSelected
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 5)
              : const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: isSelected
              ? BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFFCD34D),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18F59E0B),
                      offset: Offset(0, 3),
                      blurRadius: 6,
                    ),
                  ],
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (imageAsset != null)
                Image.asset(
                  imageAsset,
                  width: isSelected ? 24 : 22,
                  height: isSelected ? 24 : 22,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    icon,
                    size: isSelected ? 24 : 22,
                    color: isSelected
                        ? const Color(0xFF92400E)
                        : AppColors.onSurfaceVariant,
                  ),
                )
              else
                Icon(
                  icon,
                  size: isSelected ? 24 : 22,
                  color: isSelected
                      ? const Color(0xFF92400E)
                      : AppColors.onSurfaceVariant,
                ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: isSelected ? 11.5 : 11,
                    height: 1.15,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? const Color(0xFF92400E)
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
