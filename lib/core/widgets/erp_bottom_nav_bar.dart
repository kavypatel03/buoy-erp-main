import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ErpBottomNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  final PageController? pageController;

  const ErpBottomNavBar({
    super.key,
    required this.currentIndex,
    this.onTap,
    this.pageController,
  });

  @override
  State<ErpBottomNavBar> createState() => _ErpBottomNavBarState();
}

class _ErpBottomNavBarState extends State<ErpBottomNavBar> with SingleTickerProviderStateMixin {
  bool _isDragging = false;
  double? _dragPositionX;
  int _lastHapticIndex = -1;

  @override
  void initState() {
    super.initState();
    _lastHapticIndex = widget.currentIndex;
  }

  void _handleDragStart(DragStartDetails details, double maxWidth) {
    setState(() {
      _isDragging = true;
      _dragPositionX = details.localPosition.dx.clamp(0.0, maxWidth);
    });
    HapticFeedback.selectionClick();
  }

  void _handleDragUpdate(DragUpdateDetails details, double maxWidth) {
    final itemWidth = maxWidth / 5;
    final currentPos = details.localPosition.dx.clamp(0.0, maxWidth);
    final targetIndex = (currentPos / itemWidth).floor().clamp(0, 4);

    if (targetIndex != _lastHapticIndex) {
      _lastHapticIndex = targetIndex;
      HapticFeedback.selectionClick();
    }

    setState(() {
      _dragPositionX = currentPos;
    });
  }

  void _handleDragEnd(DragEndDetails details, double maxWidth) {
    if (_dragPositionX != null) {
      final itemWidth = maxWidth / 5;
      final targetIndex = (_dragPositionX! / itemWidth).floor().clamp(0, 4);
      if (widget.onTap != null) {
        widget.onTap!(targetIndex);
      }
    }
    setState(() {
      _isDragging = false;
      _dragPositionX = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      height: 74,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkMode ? 0.50 : 0.12),
            blurRadius: 28,
            spreadRadius: 1,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: const Color(0xFF5B3DF5).withValues(alpha: isDarkMode ? 0.16 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDarkMode
                    ? [
                        const Color(0xFF222233).withValues(alpha: 0.88),
                        const Color(0xFF14141F).withValues(alpha: 0.84),
                        const Color(0xFF1A1A28).withValues(alpha: 0.86),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.92),
                        const Color(0xFFF6F7FB).withValues(alpha: 0.85),
                        Colors.white.withValues(alpha: 0.90),
                      ],
              ),
              border: Border.all(
                color: isDarkMode
                    ? Colors.white.withValues(alpha: 0.28)
                    : Colors.white.withValues(alpha: 0.96),
                width: 1.3,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth;
                final itemWidth = maxWidth / 5;
                final pillWidth = (itemWidth - 8).clamp(54.0, 76.0);
                const pillHeight = 58.0;

                // Position calculation: either from live touch drag or selected tab index
                final double targetLeft;
                if (_isDragging && _dragPositionX != null) {
                  targetLeft = (_dragPositionX! - (pillWidth / 2)).clamp(4.0, maxWidth - pillWidth - 4.0);
                } else {
                  targetLeft = (widget.currentIndex * itemWidth) + (itemWidth / 2) - (pillWidth / 2);
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (details) => _handleDragStart(details, maxWidth),
                  onHorizontalDragUpdate: (details) => _handleDragUpdate(details, maxWidth),
                  onHorizontalDragEnd: (details) => _handleDragEnd(details, maxWidth),
                  child: Stack(
                    children: [
                      // Subtle top specular glass rim highlight across the bar
                      Positioned(
                        top: 0,
                        left: 24,
                        right: 24,
                        height: 1.2,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: isDarkMode ? 0.32 : 0.95),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // iOS Liquid Glass Sliding Lens Pill
                      AnimatedPositioned(
                        duration: _isDragging ? const Duration(milliseconds: 40) : const Duration(milliseconds: 320),
                        curve: _isDragging ? Curves.linear : Curves.easeOutBack,
                        top: (constraints.maxHeight - pillHeight) / 2,
                        left: targetLeft,
                        width: pillWidth,
                        height: pillHeight,
                        child: RepaintBoundary(
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 150),
                            scale: _isDragging ? 1.08 : 1.0,
                            curve: Curves.easeInOut,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: isDarkMode
                                      ? [
                                          const Color(0xFF6D52FF).withValues(alpha: 0.42),
                                          const Color(0xFF5B3DF5).withValues(alpha: 0.28),
                                          Colors.white.withValues(alpha: 0.14),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.96),
                                          const Color(0xFFEDE9FE).withValues(alpha: 0.88),
                                          const Color(0xFFE0E7FF).withValues(alpha: 0.84),
                                        ],
                                ),
                                border: Border.all(
                                  color: isDarkMode
                                      ? Colors.white.withValues(alpha: 0.36)
                                      : Colors.white.withValues(alpha: 0.98),
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF5B3DF5).withValues(alpha: isDarkMode ? 0.35 : 0.18),
                                    blurRadius: 14,
                                    spreadRadius: 0.5,
                                    offset: const Offset(0, 3),
                                  ),
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: isDarkMode ? 0.08 : 0.70),
                                    blurRadius: 6,
                                    offset: const Offset(0, -1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Navigation Icons Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Home', itemWidth),
                          _buildNavItem(1, Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Inventory', itemWidth),
                          _buildNavItem(2, Icons.person_outline_rounded, Icons.person_rounded, 'Employee', itemWidth),
                          _buildNavItem(3, Icons.factory_outlined, Icons.factory_rounded, 'Factory', itemWidth),
                          _buildNavItem(4, Icons.settings_outlined, Icons.settings_rounded, 'Settings', itemWidth),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
    double itemWidth,
  ) {
    // If currently dragging, visually highlight the tab closest to the finger
    final int activeIndex;
    if (_isDragging && _dragPositionX != null) {
      activeIndex = (_dragPositionX! / itemWidth).floor().clamp(0, 4);
    } else {
      activeIndex = widget.currentIndex;
    }

    final isSelected = activeIndex == index;
    const primaryColor = Color(0xFF5B3DF5);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        if (widget.onTap != null) widget.onTap!(index);
      },
      child: SizedBox(
        width: itemWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: isSelected ? 1.12 : 1.0,
              curve: Curves.easeOutBack,
              child: Icon(
                isSelected ? activeIcon : icon,
                key: ValueKey<bool>(isSelected),
                color: isSelected ? primaryColor : unselectedColor,
                size: isSelected ? 26 : 24,
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? primaryColor : unselectedColor,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
