import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/backup_service.dart';
import '../services/library_store.dart';
import 'liquid_glass.dart';

const _appleRed = Color(0xFFFA243C);

class OnboardingScreen extends StatefulWidget {
  final LibraryStore library;
  final VoidCallback onComplete;

  const OnboardingScreen({
    super.key,
    required this.library,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String? _status;
  bool _restoring = false;

  Future<void> _restoreBackup() async {
    setState(() {
      _restoring = true;
      _status = null;
    });
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) {
        setState(() => _restoring = false);
        return;
      }
      final file = res.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        setState(() => _restoring = false);
        return;
      }
      final isZip = file.name.toLowerCase().endsWith('.zip');
      final backup = BackupService.parseBytes(bytes, isZip: isZip);
      await widget.library.restoreBackup(backup);
      setState(() {
        _status =
            'Restored ${backup.playlists.length} playlists & ${backup.history.length} history tracks.';
      });
    } catch (e) {
      setState(() => _status = 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _finish() async {
    await widget.library.updateSetting('has_completed_onboarding', true);
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.5),
                radius: 1.1,
                colors: [Color(0x55FA243C), Colors.black],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  const Icon(
                    CupertinoIcons.music_note_2,
                    color: _appleRed,
                    size: 54,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Welcome to Sonora',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Clean Apple Music-style listening with Liquid Glass, zero ads, offline downloads, and instant Audio / Video switching.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 28),
                  LiquidGlass(
                    borderRadius: 20,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        _FeatureRow(
                          icon: CupertinoIcons.nosign,
                          title: 'Zero Ads',
                          subtitle: 'Pure playback with no ad SDKs or popups.',
                        ),
                        const SizedBox(height: 14),
                        _FeatureRow(
                          icon: CupertinoIcons.arrow_down_circle_fill,
                          title: 'Offline Downloads',
                          subtitle: 'Save songs locally for instant offline play.',
                        ),
                        const SizedBox(height: 14),
                        _FeatureRow(
                          icon: CupertinoIcons.play_rectangle_fill,
                          title: 'Audio & Video Toggle',
                          subtitle: 'Switch between background audio and video.',
                        ),
                      ],
                    ),
                  ),
                  if (_status != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _status!,
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: const Color(0xFF1C1C1E),
                      borderRadius: BorderRadius.circular(14),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      onPressed: _restoring ? null : _restoreBackup,
                      child: _restoring
                          ? const CupertinoActivityIndicator(color: Colors.white)
                          : const Text(
                              'Restore Apollo Backup (.zip / .json)',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      color: _appleRed,
                      borderRadius: BorderRadius.circular(14),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      onPressed: _finish,
                      child: const Text(
                        'Get Started',
                        style: TextStyle(
                          color: Colors.white,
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
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: _appleRed, size: 24),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
