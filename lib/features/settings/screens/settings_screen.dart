import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import 'profile_edit_screen.dart';
import 'store_settings_screen.dart';
import 'subscription_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final business = authState.business;

    Future<void> launchLink(String url) async {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // ── Profile Section ────────────────────────────────────────────
        _SectionHeader('Profile'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.forestMuted,
              backgroundImage: (user?.avatar.isNotEmpty ?? false)
                  ? NetworkImage(user!.avatar)
                  : null,
              child: (user?.avatar.isEmpty ?? true)
                  ? Text(
                      (user?.name.isNotEmpty ?? false)
                          ? user!.name[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700),
                    )
                  : null,
            ),
            title: Text(user?.name ?? 'Store Owner',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 16)),
            subtitle: Text(user?.email ?? '',
                style: const TextStyle(
                    color: AppColors.textSecondaryLight, fontSize: 13)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const ProfileEditScreen()),
            ),
          ),
        ),

        const SizedBox(height: 8),

        // ── Store Section ──────────────────────────────────────────────
        _SectionHeader('Store'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.store_outlined),
                title: Text(
                    business?.businessName.isNotEmpty == true
                        ? business!.businessName
                        : 'Configure your store',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: business?.isConfigured == true
                    ? Text(
                        '${business!.businessType}  •  ${business.city}',
                        style: const TextStyle(fontSize: 12))
                    : const Text('Tap to set up your store'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (business?.outfitGender.isNotEmpty == true)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.mintSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(business!.outfitGender,
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forestMuted)),
                      ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const StoreSettingsScreen()),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Subscription Section ────────────────────────────────────────
        _SectionHeader('Subscription'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: const Text('Manage Plan',
                style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              user?.subscriptionTier == 'Free'
                  ? 'Free Plan — Upgrade for unlimited features'
                  : '${user?.subscriptionTier ?? 'Premium'} Plan',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PlanBadge(user?.subscriptionTier ?? 'Free'),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const SubscriptionScreen()),
            ),
          ),
        ),

        const SizedBox(height: 8),

        // ── App Settings Section ────────────────────────────────────────
        _SectionHeader('App Settings'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark Mode',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                value: user?.themeMode == 'dark',
                onChanged: (v) => ref.read(authProvider.notifier).updateProfile(
                      appearance: {'theme': v ? 'dark' : 'light'},
                    ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: const Text('Language',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(user?.language ?? 'English',
                    style: const TextStyle(fontSize: 12)),
                trailing: const Text('English only',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryLight)),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              SwitchListTile(
                secondary: const Icon(Icons.security_outlined),
                title: const Text('Two-Factor Auth',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Extra security for login',
                    style: TextStyle(fontSize: 12)),
                value: user?.twoFactorEnabled ?? false,
                onChanged: (v) => ref
                    .read(authProvider.notifier)
                    .updateProfile(twoFactorEnabled: v),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Security Section ────────────────────────────────────────────
        _SectionHeader('Security'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.pin_outlined),
                title: const Text('PIN Lock',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  authState.hasPinConfigured
                      ? 'PIN is set'
                      : 'No PIN configured',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showSetPinSheet(context, ref),
              ),
              if (authState.biometricSupported) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded),
                  title: const Text('Biometric Unlock',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  value: authState.biometricEnabled,
                  onChanged: (v) => ref
                      .read(authProvider.notifier)
                      .setBiometricEnabled(v),
                ),
              ],
            ],
          ),
        ),

        // ── Optional Admin Overview (when role == 'admin' or isAdmin) ────
        if (user?.hasAdminAccess == true) ...[
          const SizedBox(height: 8),
          _SectionHeader('Super Admin'),
          const Card(
            margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: _AdminOverviewCard(),
          ),
        ],

        // ── Environment Config Toggle ───────────────────────────────────
        const SizedBox(height: 8),
        _SectionHeader('Server Environment'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: _DeveloperSection(),
        ),

        const SizedBox(height: 8),

        // ── Legal Section ───────────────────────────────────────────────
        _SectionHeader('Legal & Support'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.gavel_outlined),
                title: const Text('Terms of Service',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 16),
                onTap: () => launchLink(AppConfig.termsUrl),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 16),
                onTap: () => launchLink(AppConfig.privacyUrl),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('Refund Policy',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.open_in_new_rounded, size: 16),
                onTap: () => launchLink(AppConfig.refundUrl),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              const ListTile(
                leading: Icon(Icons.info_outline_rounded),
                title: Text('App Version',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: Text('Threadly v1.0.0',
                    style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryLight)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Sign Out ────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
            onPressed: () => _signOut(context, ref),
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
            label: const Text('Sign Out',
                style: TextStyle(color: AppColors.danger)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.danger),
            ),
          ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  void _showSetPinSheet(BuildContext context, WidgetRef ref) {
    final pinCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Set PIN Lock',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '4-6 digit PIN',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ref.read(authProvider.notifier).setQuickLockPin(null);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Remove PIN',
                        style: TextStyle(color: AppColors.danger)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (pinCtrl.text.length >= 4) {
                        ref
                            .read(authProvider.notifier)
                            .setQuickLockPin(pinCtrl.text);
                        Navigator.pop(ctx);
                      }
                    },
                    child: const Text('Save PIN'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sign Out',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, '/login', (route) => false);
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondaryLight,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _PlanBadge extends StatelessWidget {
  const _PlanBadge(this.tier);
  final String tier;

  @override
  Widget build(BuildContext context) {
    final color = tier == 'Annual'
        ? const Color(0xFF7C3AED)
        : tier == 'Premium'
            ? const Color(0xFFD97706)
            : AppColors.textSecondaryLight;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        tier,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _DeveloperSection extends ConsumerStatefulWidget {
  @override
  ConsumerState<_DeveloperSection> createState() => _DeveloperSectionState();
}

class _DeveloperSectionState extends ConsumerState<_DeveloperSection> {
  final _customUrlCtrl = TextEditingController();
  AppEnvironment _env = AppConfig.currentEnvironment;

  @override
  void initState() {
    super.initState();
    _customUrlCtrl.text = AppConfig.customUrl ?? '';
    _env = AppConfig.currentEnvironment;
  }

  @override
  void dispose() {
    _customUrlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('API Environment',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          DropdownButtonFormField<AppEnvironment>(
            initialValue: _env,
            items: AppEnvironment.values
                .map((e) => DropdownMenuItem(
                      value: e,
                      child: Text(switch (e) {
                        AppEnvironment.production =>
                          'Production (usethreadly.com)',
                        AppEnvironment.localWeb =>
                          'Local Dev (localhost:5000)',
                        AppEnvironment.localAndroidEmulator =>
                          'Android Emulator (10.0.2.2:5000)',
                      }),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _env = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _customUrlCtrl,
            decoration: const InputDecoration(
              labelText: 'Custom Base URL (overrides env)',
              hintText: 'https://my-dev-server.com',
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (_customUrlCtrl.text.trim().isNotEmpty) {
                  await AppConfig.setCustomUrl(_customUrlCtrl.text.trim());
                } else {
                  await AppConfig.setEnvironment(_env);
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('API: ${AppConfig.environmentLabel}'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
              child: const Text('Apply'),
            ),
          ),
          const SizedBox(height: 4),
          Text('Current: ${AppConfig.environmentLabel}',
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondaryLight)),
        ],
      ),
    );
  }
}

class _AdminOverviewCard extends StatefulWidget {
  const _AdminOverviewCard();

  @override
  State<_AdminOverviewCard> createState() => _AdminOverviewCardState();
}

class _AdminOverviewCardState extends State<_AdminOverviewCard> {
  bool _loading = true;
  Map<String, dynamic>? _overview;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.get('/api/admin/overview');
      if (mounted) {
        setState(() {
          _overview = res is Map<String, dynamic> ? res : null;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.admin_panel_settings_outlined,
                  color: AppColors.forestDark, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Platform Admin Overview',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (_error != null)
            Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            )
          else if (_overview == null || _overview!.isEmpty)
            const Text(
              'No admin metrics available.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: _overview!.entries
                  .take(6)
                  .map(
                    (e) => Chip(
                      label: Text('${e.key}: ${e.value}',
                          style: const TextStyle(fontSize: 11)),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}
