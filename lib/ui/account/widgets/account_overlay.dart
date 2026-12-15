import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/profile/profile_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../core/themes/app_colors.dart';
import '../../core/widgets/arsita_button.dart';
import '../../core/widgets/arsita_card.dart';
import '../../core/widgets/arsita_confirm_dialog.dart';
import '../../core/widgets/arsita_dialog.dart';

/// Account menu overlay reachable from the bottom navigation bar (`Akun`).
class AccountOverlay extends StatefulWidget {
  const AccountOverlay({super.key});

  @override
  State<AccountOverlay> createState() => _AccountOverlayState();
}

class _AccountOverlayState extends State<AccountOverlay> {
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileRepository>().loadProfile();
      }
    });
  }

  Future<void> _confirmAndLogout() async {
    if (_loggingOut) return;
    final confirmed = await ArsitaConfirmDialog.show(
      context,
      title: 'Konfirmasi Logout',
      message: 'Anda akan keluar dari akun ini.',
      confirmLabel: 'Ya, Logout',
      cancelLabel: 'Batal',
      icon: Icons.logout,
      cancelAboveConfirm: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _loggingOut = true);
    final profileRepo = context.read<ProfileRepository>();
    final sessionRepo = context.read<SessionRepository>();
    await sessionRepo.logout();
    profileRepo.clear();
  }

  Future<void> _showContactSdmDialog(String title, String message) async {
    await showDialog<void>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (dialogContext) => ArsitaDialog(
        title: title,
        onClose: () => Navigator.of(dialogContext).pop(),
        body: Text(
          message,
          style: const TextStyle(fontSize: 14, color: AppColors.bodyInk),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileRepo = context.watch<ProfileRepository>();
    final sessionRepo = context.watch<SessionRepository>();
    final profile = profileRepo.profile;
    final displayName = profile?.name ?? 'Akun Pegawai';

    return ArsitaDialog(
      title: 'Pengaturan Akun',
      subtitle: 'Kelola profil dan keamanan akun Anda.',
      onClose: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ArsitaCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                if (profile != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'NIP: ${profile.nip}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedWarm,
                    ),
                  ),
                  Text(
                    'Divisi: ${profile.divisionName}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedWarm,
                    ),
                  ),
                ] else if (profileRepo.isLoading) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Memuat data pegawai...',
                    style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                  ),
                ],
                if (sessionRepo.deviceId != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'ID Perangkat: ${sessionRepo.deviceId}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _AccountActionTile(
            icon: FontAwesomeIcons.userPen,
            title: 'Data Pegawai',
            description: 'Profil dibaca dari server kepegawaian',
            onTap: () => _showContactSdmDialog(
              'Data Pegawai',
              'Perubahan data pegawai dan SIP dilakukan melalui bagian SDM.',
            ),
          ),
          const SizedBox(height: 10),
          _AccountActionTile(
            icon: FontAwesomeIcons.key,
            title: 'Reset PIN',
            description: 'Lupa atau ingin mengubah PIN masuk',
            onTap: () => _showContactSdmDialog(
              'Reset PIN',
              'Tidak ada reset PIN mandiri. Silakan hubungi SDM untuk mengatur ulang PIN Anda.',
            ),
          ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArsitaButton(
            label: _loggingOut ? 'Keluar...' : 'Logout',
            icon: const FaIcon(FontAwesomeIcons.rightFromBracket),
            variant: ArsitaButtonVariant.dismiss,
            isLoading: _loggingOut,
            onPressed: _loggingOut ? null : _confirmAndLogout,
          ),
          const SizedBox(height: 10),
          ArsitaButton(
            label: 'Tutup',
            variant: ArsitaButtonVariant.dismissSoft,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}

class _AccountActionTile extends StatelessWidget {
  const _AccountActionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              FaIcon(icon, color: Colors.white, size: 19),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(
                        color: AppColors.softFill,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
