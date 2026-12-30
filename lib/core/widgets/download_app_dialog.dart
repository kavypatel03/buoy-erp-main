import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../app/constants/app_colors.dart';
import '../../app/constants/app_constants.dart';
import '../config/api_config.dart';
import '../utils/download_helper.dart';

class DownloadAppDialog extends StatefulWidget {
  const DownloadAppDialog({super.key});

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const DownloadAppDialog(),
    );
  }

  @override
  State<DownloadAppDialog> createState() => _DownloadAppDialogState();
}

class _DownloadAppDialogState extends State<DownloadAppDialog> {
  String _versionLabel = AppConstants.fullVersionString;
  String _downloadUrl = '/download/buoy-erp.apk';
  String? _releaseNotes;
  bool _loadingMeta = true;

  @override
  void initState() {
    super.initState();
    _fetchLiveVersion();
  }

  Future<void> _fetchLiveVersion() async {
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/app/version'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final v = data['latestVersion']?.toString() ?? AppConstants.appVersion;
        final b = data['buildNumber'] ?? AppConstants.buildNumber;
        final url = data['downloadUrl']?.toString();
        final notes = data['releaseNotes']?.toString();
        setState(() {
          _versionLabel = 'v$v (Build $b)';
          if (url != null && url.startsWith('http')) {
            _downloadUrl = url;
          }
          _releaseNotes = notes;
          _loadingMeta = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingMeta = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCard : Colors.white;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : const Color(0xFF64748B);
    final border = isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.12),
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF10B981).withValues(alpha: 0.2),
                          const Color(0xFF06B6D4).withValues(alpha: 0.2),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.android_rounded,
                      color: Color(0xFF10B981),
                      size: 30,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded,
                        color: textSecondary, size: 22),
                    style: IconButton.styleFrom(
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.04),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Download Buoy Mobile ERP',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_loadingMeta) ...[
                      const SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.6,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      'Android APK • $_versionLabel',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Install the native Android app on factory floor tablets and mobile devices for best performance:',
                style: TextStyle(
                  fontSize: 13.5,
                  color: textSecondary,
                  height: 1.45,
                ),
              ),
              if (_releaseNotes != null && _releaseNotes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    _releaseNotes!,
                    style: TextStyle(
                      fontSize: 12,
                      color: textSecondary,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _buildFeatureRow(
                icon: Icons.speed_rounded,
                text: 'Ultra-smooth 90/120 FPS hardware acceleration',
                textPrimary: textPrimary,
              ),
              const SizedBox(height: 8),
              _buildFeatureRow(
                icon: Icons.notifications_active_rounded,
                text: 'Real-time push alerts for low stocks & production',
                textPrimary: textPrimary,
              ),
              const SizedBox(height: 8),
              _buildFeatureRow(
                icon: Icons.auto_awesome_rounded,
                text: 'Automatic live updates & easy one-tap upgrades',
                textPrimary: textPrimary,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    downloadFileFromUrl(_downloadUrl,
                        filename: 'buoy-erp.apk');
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.download_done_rounded,
                                color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            Text('Downloading Buoy ERP $_versionLabel...'),
                          ],
                        ),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: const Color(0xFF10B981),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  },
                  icon: const Icon(Icons.file_download_rounded,
                      size: 20, color: Colors.white),
                  label: const Text(
                    'Download Latest APK',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow({
    required IconData icon,
    required String text,
    required Color textPrimary,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
