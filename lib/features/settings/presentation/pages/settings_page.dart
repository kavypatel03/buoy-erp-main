import 'package:flutter/material.dart';
import '../../../../app/app.dart';
import '../../../../app/constants/app_colors.dart';
import '../../../../app/constants/app_constants.dart';
import '../../../../core/services/app_update_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/profile_service.dart';
import '../../../../core/widgets/liquid_glass_toggle.dart';
import 'change_password_page.dart';
import 'help_support_page.dart';
import 'my_profile_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => SettingsPageState();
}

class SettingsPageState extends State<SettingsPage>
    with AutomaticKeepAliveClientMixin {
  int _currentSubIndex = 0;
  String _firstName = 'Admin';
  String _email = 'admin@factory.com';
  String _occupation = 'Owner';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final result = await ProfileService.getProfile();
    if (result['success'] && mounted) {
      final data = result['data'];
      setState(() {
        final fName = data['first_name']?.toString();
        final sName = data['surname']?.toString();
        if (fName != null && fName.isNotEmpty) {
          _firstName =
              fName + (sName != null && sName.isNotEmpty ? ' $sName' : '');
        }
        final e = data['email']?.toString();
        if (e != null && e.isNotEmpty) _email = e;
        final o = data['occupation']?.toString();
        if (o != null && o.isNotEmpty) _occupation = o;
      });
    }
  }

  bool get hasSubScreen => _currentSubIndex > 0;

  void popSubScreen() {
    if (_currentSubIndex > 0) setState(() => _currentSubIndex = 0);
  }

  void _navigateToSubIndex(int index) =>
      setState(() => _currentSubIndex = index);

  void _onBackToSettings() => setState(() => _currentSubIndex = 0);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    switch (_currentSubIndex) {
      case 1:
        return MyProfilePage(onBack: _onBackToSettings);
      case 2:
        return ChangePasswordPage(onBack: _onBackToSettings);
      case 3:
        return HelpSupportPage(onBack: _onBackToSettings);
      default:
        return _buildMainSettingsList(context);
    }
  }

  Widget _buildMainSettingsList(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0D1017) : const Color(0xFFF6F7F9);
    final surface = isDark ? const Color(0xFF151923) : Colors.white;
    final border = isDark ? const Color(0xFF232836) : const Color(0xFFE6E8EE);
    final divider = isDark ? const Color(0xFF1F2432) : const Color(0xFFEEEFF3);
    final textPrimary =
        isDark ? const Color(0xFFF1F5F9) : const Color(0xFF111827);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7280);
    final iconColor =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF374151);
    final iconBg =
        isDark ? const Color(0xFF1E2433) : const Color(0xFFF3F4F6);

    final initials = _firstName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0])
        .take(2)
        .join()
        .toUpperCase();

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean Editorial Header
              Text(
                'Settings',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Manage your account, preferences and app updates',
                style: TextStyle(
                  fontSize: 13,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 22),

              // Profile Card (clean solid surface, no loud gradient)
              _SettingsGroupCard(
                surface: surface,
                border: border,
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () => _navigateToSubIndex(1),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF232A3E)
                                    : const Color(0xFFEEF2FF),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF333D58)
                                      : const Color(0xFFDCE4FF),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  initials.isEmpty ? 'A' : initials,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? const Color(0xFFC7D2FE)
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _firstName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _occupation,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? const Color(0xFFA5B4FC)
                                          : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: textSecondary,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Account Section
              _SectionHeading('Account', color: textSecondary),
              const SizedBox(height: 8),
              _SettingsGroupCard(
                surface: surface,
                border: border,
                children: [
                  _SettingsRow(
                    icon: Icons.person_outline_rounded,
                    iconColor: iconColor,
                    iconBg: iconBg,
                    title: 'Personal information',
                    subtitle: 'Name, email and role',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () => _navigateToSubIndex(1),
                  ),
                  Divider(color: divider, height: 1, indent: 62, endIndent: 16),
                  _SettingsRow(
                    icon: Icons.lock_outline_rounded,
                    iconColor: iconColor,
                    iconBg: iconBg,
                    title: 'Password & security',
                    subtitle: 'Change your sign-in password',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () => _navigateToSubIndex(2),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Preferences Section
              _SectionHeading('Preferences', color: textSecondary),
              const SizedBox(height: 8),
              _SettingsGroupCard(
                surface: surface,
                border: border,
                children: [
                  _SettingsRow(
                    icon: Icons.notifications_none_rounded,
                    iconColor: iconColor,
                    iconBg: iconBg,
                    title: 'Notifications',
                    subtitle: 'Low stock and production alerts',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () =>
                        Navigator.pushNamed(context, '/notifications'),
                  ),
                  Divider(color: divider, height: 1, indent: 62, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: iconBg,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            isDark
                                ? Icons.dark_mode_outlined
                                : Icons.light_mode_outlined,
                            color: iconColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dark appearance',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  color: textPrimary,
                                ),
                              ),
                              Text(
                                isDark ? 'On' : 'Off',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        LiquidGlassToggle(
                          value: themeNotifier.value == ThemeMode.dark,
                          onChanged: (val) {
                            themeNotifier.value =
                                val ? ThemeMode.dark : ThemeMode.light;
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Support & App Section
              _SectionHeading('Support & App', color: textSecondary),
              const SizedBox(height: 8),
              _SettingsGroupCard(
                surface: surface,
                border: border,
                children: [
                  _SettingsRow(
                    icon: Icons.help_outline_rounded,
                    iconColor: iconColor,
                    iconBg: iconBg,
                    title: 'Help & quick guide',
                    subtitle: 'How to use Buoy, FAQs and support',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () => _navigateToSubIndex(3),
                  ),
                  Divider(color: divider, height: 1, indent: 62, endIndent: 16),
                  _SettingsRow(
                    icon: Icons.system_update_alt_rounded,
                    iconColor: iconColor,
                    iconBg: iconBg,
                    title: 'Check for updates',
                    subtitle: 'Download latest version',
                    trailingText: 'v${AppConstants.appVersion}',
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    onTap: () =>
                        AppUpdateService.checkForUpdates(context, manual: true),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Sign Out
              _SettingsGroupCard(
                surface: surface,
                border: border,
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _confirmLogout(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.error
                                    .withValues(alpha: isDark ? 0.14 : 0.08),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.logout_rounded,
                                color: AppColors.error,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Text(
                                'Sign out',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 26),

              // Quiet Version Footer
              Center(
                child: Text(
                  '${AppConstants.appName} · ${AppConstants.fullVersionString} · ${AppConstants.buildDate}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: textSecondary.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Sign out?'),
        content: const Text(
          'You will need to sign in again to access your factory data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Sign out',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await AuthService.logout();
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, '/');
      }
    }
  }
}

class _SectionHeading extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionHeading(this.text, {required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  final Color surface;
  final Color border;
  final List<Widget> children;

  const _SettingsGroupCard({
    required this.surface,
    required this.border,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    this.subtitle,
    this.trailingText,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(
                Icons.chevron_right_rounded,
                color: textSecondary.withValues(alpha: 0.7),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
