import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/constants/app_assets.dart';
import '../../../../core/widgets/erp_header_bar.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/services/profile_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../core/services/firebase_messaging_service.dart';
import '../../../../core/services/dashboard_service.dart';

class DashboardPage extends StatefulWidget {
  final VoidCallback? onNavigateToLowStocks;
  final VoidCallback? onNavigateToInventory;
  final VoidCallback? onNavigateToProduction;
  final VoidCallback? onNavigateToEmployees;

  const DashboardPage({
    super.key,
    this.onNavigateToLowStocks,
    this.onNavigateToInventory,
    this.onNavigateToProduction,
    this.onNavigateToEmployees,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with AutomaticKeepAliveClientMixin {
  final PageController _pageController = PageController();
  final ValueNotifier<int> _currentCarouselIndex = ValueNotifier<int>(0);
  Timer? _autoSlideTimer;
  Timer? _notificationPollTimer;
  Timer? _summaryRefreshTimer;
  final Set<String> _poppedNotificationIds = {};

  @override
  bool get wantKeepAlive => true;

  // Summary stats
  String _totalItems = '-';
  String _lowStockItems = '-';
  String _activeOrders = '-';
  String _clockedIn = '-';
  String _totalEmployees = '-';
  String _logsToday = '-';
  int _unreadNotifs = 0;
  bool _showQuickGuide = true;
  late bool _summaryLoading;

  @override
  void initState() {
    super.initState();

    final cached = DashboardService.cachedSummary;
    if (cached != null) {
      _totalItems = '${cached['totalItems'] ?? 0}';
      _lowStockItems = '${cached['lowStockItems'] ?? 0}';
      _activeOrders = '${cached['activeOrders'] ?? 0}';
      _clockedIn = '${cached['clockedInEmployees'] ?? 0}';
      _totalEmployees = '${cached['totalEmployees'] ?? 0}';
      _logsToday = '${cached['logsToday'] ?? 0}';
      _summaryLoading = false;
    } else {
      _summaryLoading = true;
    }

    _loadGuidePreference();

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_pageController.hasClients) {
        int nextPage = (_pageController.page?.round() ?? 0) + 1;
        if (nextPage >= 3) nextPage = 0;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      }
    });

    LocalNotificationService.requestPermission();
    FirebaseMessagingService.syncToken();

    _notificationPollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _pollNotifications();
    });
    _pollNotifications();

    _fetchSummary();
    _summaryRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchSummary();
    });
  }

  Future<void> _loadGuidePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final hidden = prefs.getBool('hide_dashboard_quick_guide') ?? false;
    if (mounted) {
      setState(() => _showQuickGuide = !hidden);
    }
  }

  Future<void> _setGuideVisible(bool visible) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hide_dashboard_quick_guide', !visible);
    if (mounted) {
      setState(() => _showQuickGuide = visible);
    }
  }

  Future<void> _fetchSummary() async {
    final result = await DashboardService.getSummary();
    if (result['success'] && mounted) {
      final data = result['data'];
      setState(() {
        _totalItems = '${data['totalItems'] ?? 0}';
        _lowStockItems = '${data['lowStockItems'] ?? 0}';
        _activeOrders = '${data['activeOrders'] ?? 0}';
        _clockedIn = '${data['clockedInEmployees'] ?? 0}';
        _totalEmployees = '${data['totalEmployees'] ?? 0}';
        _logsToday = '${data['logsToday'] ?? 0}';
        _summaryLoading = false;
      });
    } else if (mounted) {
      setState(() => _summaryLoading = false);
    }
  }

  Future<void> _pollNotifications() async {
    final result = await NotificationService.getNotifications();
    if (result['success'] && mounted) {
      final List<dynamic> notifs = result['data'];
      int unread = 0;
      for (var n in notifs) {
        if (n['is_read'] == false) {
          unread++;
          if (!_poppedNotificationIds.contains(n['id'])) {
            _poppedNotificationIds.add(n['id']);
            LocalNotificationService.showNotification(
              id: (n['id'].hashCode.abs()) & 0x7FFFFFFF,
              title: n['title'] ?? 'New Notification',
              body: n['message'] ?? '',
            );
          }
        }
      }
      if (unread != _unreadNotifs) {
        setState(() => _unreadNotifs = unread);
      }
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _notificationPollTimer?.cancel();
    _summaryRefreshTimer?.cancel();
    _pageController.dispose();
    _currentCarouselIndex.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    setState(() => _summaryLoading = true);
    await Future.wait([_fetchSummary(), _pollNotifications()]);
  }

  void _openLowStocks() {
    if (widget.onNavigateToLowStocks != null) {
      widget.onNavigateToLowStocks!();
    } else {
      Navigator.pushNamed(context, '/low-stocks');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lowStockCount = int.tryParse(_lowStockItems) ?? 0;
    final activeOrderCount = int.tryParse(_activeOrders) ?? 0;
    final clockedInCount = int.tryParse(_clockedIn) ?? 0;
    final totalEmpCount = int.tryParse(_totalEmployees) ?? 0;
    final attendancePct = totalEmpCount > 0
        ? ((clockedInCount / totalEmpCount) * 100).round().clamp(0, 100)
        : 0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: const Color(0xFF5B3DF5),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        onRefresh: _handleRefresh,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 105.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ErpHeaderBar(
                title: 'Dashboard',
                isNotificationActive: _unreadNotifs > 0 || lowStockCount > 0,
              ),
              const SizedBox(height: 8),

              // 1. Greeting & Daily Health Banner
              _GreetingBanner(
                lowStockCount: lowStockCount,
                activeOrders: activeOrderCount,
                attendancePct: attendancePct,
                totalEmployees: totalEmpCount,
                onTapAlert: lowStockCount > 0 ? _openLowStocks : null,
              ),
              const SizedBox(height: 18),

              // 2. One-Tap Quick Actions for Small Business Owners
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (!_showQuickGuide)
                      GestureDetector(
                        onTap: () => _setGuideVisible(true),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.help_outline_rounded,
                                size: 15, color: Color(0xFF5B3DF5)),
                            SizedBox(width: 4),
                            Text(
                              'How to use',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5B3DF5),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.inventory_2_rounded,
                        label: 'Stock',
                        sublabel: 'Add / View',
                        color: const Color(0xFF5B3DF5),
                        onTap: widget.onNavigateToInventory,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.precision_manufacturing_rounded,
                        label: 'Factory',
                        sublabel: 'Log Stage',
                        color: const Color(0xFFFF8C00),
                        onTap: widget.onNavigateToProduction,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.people_rounded,
                        label: 'Staff',
                        sublabel: 'Attendance',
                        color: const Color(0xFF00B039),
                        onTap: widget.onNavigateToEmployees,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionTile(
                        icon: Icons.notifications_active_rounded,
                        label: 'Alerts',
                        sublabel: _unreadNotifs > 0
                            ? '$_unreadNotifs new'
                            : 'Check',
                        color: const Color(0xFFFF334B),
                        badgeCount: _unreadNotifs > 0
                            ? _unreadNotifs
                            : (lowStockCount > 0 ? lowStockCount : 0),
                        onTap: () =>
                            Navigator.pushNamed(context, '/notifications'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. Needs Attention Banner (when low stock exists)
              if (lowStockCount > 0) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: _NeedsAttentionCard(
                    title:
                        '$lowStockCount item${lowStockCount == 1 ? '' : 's'} running low on stock',
                    subtitle: 'Tap to review & restock before production slows down.',
                    onTap: _openLowStocks,
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // 4. Live Overview Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Live Overview',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (_summaryLoading)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFF5B3DF5)),
                      )
                    else
                      GestureDetector(
                        onTap: _handleRefresh,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.refresh_rounded,
                                size: 16, color: Color(0xFF5B3DF5)),
                            SizedBox(width: 4),
                            Text(
                              'Refresh',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5B3DF5),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2x2 grid stat cards + wide card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _GridCard(
                            title: 'Inventory Items',
                            value: _totalItems,
                            unit: 'Total SKUs in stock',
                            icon: Icons.inventory_2_rounded,
                            iconColor: const Color(0xFF5B3DF5),
                            iconBg: const Color(0x1F5B3DF5),
                            onTap: widget.onNavigateToInventory,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _GridCard(
                            title: 'Production',
                            value: _activeOrders,
                            unit: 'Active orders',
                            icon: Icons.settings_suggest_rounded,
                            iconColor: const Color(0xFFFF8C00),
                            iconBg: const Color(0x1FFF8C00),
                            onTap: widget.onNavigateToProduction,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _GridCard(
                            title: 'Attendance',
                            value: _clockedIn,
                            unit: totalEmpCount > 0
                                ? '$_totalEmployees staff • $attendancePct% in'
                                : 'No staff added yet',
                            icon: Icons.people_rounded,
                            iconColor: const Color(0xFF00B039),
                            iconBg: const Color(0x1F00B039),
                            onTap: widget.onNavigateToEmployees,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _GridCard(
                            title: 'Low Stock',
                            value: _lowStockItems,
                            unit: lowStockCount > 0
                                ? 'Needs restock'
                                : 'All healthy',
                            icon: Icons.notifications_active_rounded,
                            iconColor: const Color(0xFFFF334B),
                            iconBg: const Color(0x1FFF334B),
                            isAlert: lowStockCount > 0,
                            onTap: _openLowStocks,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _GridCardWide(
                      title: 'Process Steps Logged Today',
                      value: _logsToday,
                      unit: 'Steps completed across all orders',
                      icon: Icons.playlist_add_check_rounded,
                      iconColor: const Color(0xFF5B3DF5),
                      iconBg: const Color(0x1F5B3DF5),
                      onTap: widget.onNavigateToProduction,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 5. Guided Daily Workflow Checklist (for new & busy owners)
              if (_showQuickGuide) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: _DailyWorkflowGuideCard(
                    onDismiss: () => _setGuideVisible(false),
                    onTapInventory: widget.onNavigateToInventory,
                    onTapEmployees: widget.onNavigateToEmployees,
                    onTapProduction: widget.onNavigateToProduction,
                    onTapAlerts: _openLowStocks,
                    hasItems: (int.tryParse(_totalItems) ?? 0) > 0,
                    hasEmployees: totalEmpCount > 0,
                    hasActiveOrders: activeOrderCount > 0,
                  ),
                ),
                const SizedBox(height: 22),
              ],

              // 6. Interactive Feature Highlights Carousel
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  'Explore Features',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 148,
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) =>
                      _currentCarouselIndex.value = index,
                  children: [
                    _SmartInventoryCard(
                      onTap: widget.onNavigateToInventory,
                    ),
                    _CarouselCard(
                      title: 'Track Production & Wastage',
                      subtitle:
                          'Log each stage, auto-deduct raw material & spot scrap early.',
                      buttonText: 'Open Factory',
                      bgColor: isDark
                          ? const Color(0xFF1A1500)
                          : const Color(0xFFFFFBEB),
                      borderColor: isDark
                          ? const Color(0xFF4A3A00)
                          : const Color(0xFFFDE68A),
                      iconBg: const Color(0xFFF59E0B),
                      icon: Icons.precision_manufacturing_rounded,
                      onTap: widget.onNavigateToProduction,
                    ),
                    _CarouselCard(
                      title: 'Staff Attendance & Payroll',
                      subtitle:
                          'Mark daily attendance in seconds and track monthly salary.',
                      buttonText: 'Manage Staff',
                      bgColor: isDark
                          ? const Color(0xFF001A0A)
                          : const Color(0xFFF0FDF4),
                      borderColor: isDark
                          ? const Color(0xFF064E3B)
                          : const Color(0xFFBBF7D0),
                      iconBg: const Color(0xFF10B981),
                      icon: Icons.badge_rounded,
                      onTap: widget.onNavigateToEmployees,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Carousel dots
              ValueListenableBuilder<int>(
                valueListenable: _currentCarouselIndex,
                builder: (context, activeIndex, _) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      final isActive = index == activeIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF5B3DF5)
                              : (isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFCBD5E1)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Greeting Banner ────────────────────────────────────────────────────────

class _GreetingBanner extends StatefulWidget {
  final int lowStockCount;
  final int activeOrders;
  final int attendancePct;
  final int totalEmployees;
  final VoidCallback? onTapAlert;

  const _GreetingBanner({
    required this.lowStockCount,
    required this.activeOrders,
    required this.attendancePct,
    required this.totalEmployees,
    this.onTapAlert,
  });

  @override
  State<_GreetingBanner> createState() => _GreetingBannerState();
}

class _GreetingBannerState extends State<_GreetingBanner> {
  String _firstName = 'Owner';

  @override
  void initState() {
    super.initState();
    _fetchName();
  }

  Future<void> _fetchName() async {
    final result = await ProfileService.getProfile();
    if (result['success'] && mounted) {
      final data = result['data'];
      final name = data['first_name'];
      if (name != null && name.toString().isNotEmpty) {
        setState(() => _firstName = name);
      }
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final isHealthy = widget.lowStockCount == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6C47FF), Color(0xFF4128C4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4D5B3DF5),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()}, $_firstName',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Here's your factory snapshot for today",
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: widget.onTapAlert,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isHealthy
                          ? Colors.white.withValues(alpha: 0.18)
                          : const Color(0xFFFF334B),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isHealthy
                              ? Icons.verified_rounded
                              : Icons.warning_amber_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isHealthy
                              ? 'Healthy'
                              : '${widget.lowStockCount} Low',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _BannerMiniStat(
                    label: 'Orders',
                    value: '${widget.activeOrders} active',
                  ),
                  _BannerDivider(),
                  _BannerMiniStat(
                    label: 'Staff In',
                    value: widget.totalEmployees > 0
                        ? '${widget.attendancePct}%'
                        : '0%',
                  ),
                  _BannerDivider(),
                  _BannerMiniStat(
                    label: 'Stock Alerts',
                    value: widget.lowStockCount == 0
                        ? 'None'
                        : '${widget.lowStockCount} items',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerMiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _BannerMiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      color: Colors.white.withValues(alpha: 0.22),
    );
  }
}

// ─── Quick Action Tile ──────────────────────────────────────────────────────

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;
  final int badgeCount;
  final VoidCallback? onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
    this.badgeCount = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassContainer(
      onTap: onTap,
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              if (badgeCount > 0)
                Positioned(
                  top: -4,
                  right: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF334B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            sublabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Needs Attention Card ───────────────────────────────────────────────────

class _NeedsAttentionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NeedsAttentionCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2B1218) : const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFFF334B).withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFF334B).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.priority_high_rounded,
                  color: Color(0xFFFF334B), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFF334B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFF7F1D1D),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFFFF334B), size: 20),
          ],
        ),
      ),
    );
  }
}

// ─── Daily Workflow Quick-Start Guide ───────────────────────────────────────

class _DailyWorkflowGuideCard extends StatelessWidget {
  final VoidCallback onDismiss;
  final VoidCallback? onTapInventory;
  final VoidCallback? onTapEmployees;
  final VoidCallback? onTapProduction;
  final VoidCallback? onTapAlerts;
  final bool hasItems;
  final bool hasEmployees;
  final bool hasActiveOrders;

  const _DailyWorkflowGuideCard({
    required this.onDismiss,
    this.onTapInventory,
    this.onTapEmployees,
    this.onTapProduction,
    this.onTapAlerts,
    required this.hasItems,
    required this.hasEmployees,
    required this.hasActiveOrders,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassContainer(
      useGradientBorder: true,
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF5B3DF5).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.rocket_launch_rounded,
                    color: Color(0xFF5B3DF5), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How to Run Your Day in Buoy',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Tap any step below to jump right in',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDismiss,
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Text(
                    'Hide',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _WorkflowStepRow(
            step: '1',
            title: 'Add raw materials & set min stock',
            subtitle: 'Keep stock accurate so alerts warn you early.',
            done: hasItems,
            color: const Color(0xFF5B3DF5),
            onTap: onTapInventory,
          ),
          const SizedBox(height: 8),
          _WorkflowStepRow(
            step: '2',
            title: 'Add employees & mark attendance',
            subtitle: 'Track who is in today and manage payroll.',
            done: hasEmployees,
            color: const Color(0xFF00B039),
            onTap: onTapEmployees,
          ),
          const SizedBox(height: 8),
          _WorkflowStepRow(
            step: '3',
            title: 'Start order & log process stages',
            subtitle: 'Used stock deducts automatically from inventory.',
            done: hasActiveOrders,
            color: const Color(0xFFFF8C00),
            onTap: onTapProduction,
          ),
          const SizedBox(height: 8),
          _WorkflowStepRow(
            step: '4',
            title: 'Review low stock & wastage alerts',
            subtitle: 'Reduce scrap and restock before running out.',
            done: false,
            color: const Color(0xFFFF334B),
            onTap: onTapAlerts,
          ),
        ],
      ),
    );
  }
}

class _WorkflowStepRow extends StatelessWidget {
  final String step;
  final String title;
  final String subtitle;
  final bool done;
  final Color color;
  final VoidCallback? onTap;

  const _WorkflowStepRow({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: done ? const Color(0xFF00B039) : color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 15, color: Colors.white)
                    : Text(
                        step,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: isDark
                  ? const Color(0xFF64748B)
                  : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Smart Inventory Carousel Card ──────────────────────────────────────────

class _SmartInventoryCard extends StatelessWidget {
  final VoidCallback? onTap;

  const _SmartInventoryCard({this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1030) : const Color(0xFFF5F3FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF3D2080) : const Color(0xFFDDD6FE),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5B3DF5),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.inventory_2_rounded,
                        color: Colors.white, size: 15),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Smart Inventory Control',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Track stock live & get instant low-stock alerts.',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Text(
                        'Open Inventory',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5B3DF5)),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded,
                          size: 13, color: Color(0xFF5B3DF5)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            RepaintBoundary(
              child: SvgPicture.asset(AppAssets.factoryIllustration,
                  height: 82, fit: BoxFit.contain),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Carousel Card ──────────────────────────────────────────────────────────

class _CarouselCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final Color bgColor;
  final Color borderColor;
  final Color iconBg;
  final IconData icon;
  final VoidCallback? onTap;

  const _CarouselCard({
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.bgColor,
    required this.borderColor,
    required this.iconBg,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: Colors.white, size: 15),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        buttonText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: iconBg,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded,
                          size: 13, color: iconBg),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Grid Stat Card ─────────────────────────────────────────────────────────

class _GridCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final bool isAlert;
  final VoidCallback? onTap;

  const _GridCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.isAlert = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassContainer(
      onTap: onTap,
      useGradientBorder: true,
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: iconBg, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              value,
              key: ValueKey(value),
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: isAlert
                    ? const Color(0xFFFF334B)
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            unit,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: isAlert
                  ? const Color(0xFFFF334B)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Wide Stat Card (full width) ────────────────────────────────────────────

class _GridCardWide extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback? onTap;

  const _GridCardWide({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassContainer(
      onTap: onTap,
      useGradientBorder: true,
      borderRadius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  unit,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                value,
                key: ValueKey(value),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: iconColor,
                ),
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: isDark
                  ? const Color(0xFF64748B)
                  : const Color(0xFF94A3B8),
            ),
          ],
        ],
      ),
    );
  }
}
