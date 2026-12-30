import 'package:flutter/material.dart';
import '../../../../app/constants/app_colors.dart';
import '../../../../core/widgets/erp_header_bar.dart';
import '../../../../core/widgets/glass_container.dart';

class HelpSupportPage extends StatelessWidget {
  final VoidCallback? onBack;

  const HelpSupportPage({
    super.key,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 100.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ErpHeaderBar(
                title: 'Help & Guide',
                onBackTap: onBack ?? () => Navigator.pop(context),
              ),
              const SizedBox(height: 12),

              // Quick Start Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C47FF), Color(0xFF4128C4)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.menu_book_rounded,
                          color: Colors.white, size: 30),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Buoy ERP Quick Guide',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Simple step-by-step instructions to manage stock, staff & factory orders.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Module Guides
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  'How Each Module Works',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    _GuideExpansionTile(
                      icon: Icons.inventory_2_rounded,
                      color: const Color(0xFF5B3DF5),
                      title: 'Inventory (Raw Materials & Stock)',
                      steps: const [
                        'Tap the Inventory tab (second icon in the bottom menu).',
                        'Add each raw material with its current quantity and a minimum alert level.',
                        'Whenever stock falls at or below the minimum level, Buoy flags it in Low Stock & sends an alert.',
                      ],
                    ),
                    const SizedBox(height: 10),
                    _GuideExpansionTile(
                      icon: Icons.precision_manufacturing_rounded,
                      color: const Color(0xFFFF8C00),
                      title: 'Factory (Production & Wastage)',
                      steps: const [
                        'Create a Production Order for the product batch you are manufacturing.',
                        'Tap "Log Process Stage", select the raw material used (only in-stock items appear), and enter input & output quantities.',
                        'Raw material quantity is automatically deducted from Inventory, and wastage is calculated for you.',
                      ],
                    ),
                    const SizedBox(height: 10),
                    _GuideExpansionTile(
                      icon: Icons.people_rounded,
                      color: const Color(0xFF00B039),
                      title: 'Employees (Attendance & Payroll)',
                      steps: const [
                        'Add your workers with their name, role, and salary details.',
                        'Mark daily attendance from the Employee tab—live attendance percentage appears on the Home Dashboard.',
                        'Review monthly salary payments cleanly from the payroll section.',
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Common Questions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  'Common Questions',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: GlassContainer(
                  useGradientBorder: true,
                  borderRadius: 22,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _FaqRow(
                        question: 'Stock is not updating after a stage?',
                        answer:
                            'Pull down to refresh on the Home or Inventory screen, and check your internet connection.',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      const Divider(height: 22),
                      _FaqRow(
                        question: 'Why is an item missing in Raw Material Used?',
                        answer:
                            'Out-of-stock items (quantity 0) are hidden automatically so production cannot use unavailable material.',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      const Divider(height: 22),
                      _FaqRow(
                        question: 'How do I get the latest app update?',
                        answer:
                            'Go to Settings → Check for Updates. If a new build is ready, it downloads and installs right from inside the app.',
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Contact Support Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  'Contact Support',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: GlassContainer(
                  useGradientBorder: true,
                  borderRadius: 22,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _buildContactRow(
                        context,
                        Icons.email_outlined,
                        'kavypatel5323@gmail.com',
                      ),
                      const SizedBox(height: 12),
                      _buildContactRow(
                        context,
                        Icons.phone_in_talk_outlined,
                        '+91-98799-74411, +91-94260-24009',
                      ),
                      const SizedBox(height: 12),
                      _buildContactRow(
                        context,
                        Icons.access_time_rounded,
                        'Mon–Sat, 9:00 AM – 6:00 PM',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactRow(BuildContext context, IconData icon, String detail) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            detail,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? const Color(0xFFE2E8F0)
                  : const Color(0xFF334155),
            ),
          ),
        ),
      ],
    );
  }
}

class _GuideExpansionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final List<String> steps;

  const _GuideExpansionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassContainer(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          children: List.generate(steps.length, (idx) {
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${idx + 1}. ',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      steps[idx],
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _FaqRow extends StatelessWidget {
  final String question;
  final String answer;
  final Color textPrimary;
  final Color textSecondary;

  const _FaqRow({
    required this.question,
    required this.answer,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          answer,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: textSecondary,
          ),
        ),
      ],
    );
  }
}
