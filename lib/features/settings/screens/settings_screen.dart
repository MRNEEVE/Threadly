import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/pakistani_phone_validator.dart';
import '../../admin/screens/admin_dashboard_screen.dart';
import '../../auth/providers/auth_provider.dart';
import 'subscription_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Tab 1: Profile
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  String _avatar = '';
  bool _savingProfile = false;

  // Tab 2: Business Info
  late final TextEditingController _bizNameCtrl;
  late final TextEditingController _bizTypeCtrl;
  late final TextEditingController _bizCityCtrl;
  late final TextEditingController _bizAddressCtrl;
  late final TextEditingController _bizPhoneCtrl;
  late final TextEditingController _bizTaxCtrl;
  String _outfitGender = 'UNISEX';
  String _currency = 'PKR';
  bool _savingBiz = false;

  // Tab 3: Account (Password)
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _savingPass = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    final auth = ref.read(authProvider);
    final user = auth.user;
    final biz = auth.business;

    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
    _avatar = user?.avatar ?? '';

    _bizNameCtrl = TextEditingController(text: biz?.businessName ?? '');
    _bizTypeCtrl =
        TextEditingController(text: biz?.businessType ?? 'Retail Clothing');
    _bizCityCtrl = TextEditingController(text: biz?.city ?? '');
    _bizAddressCtrl = TextEditingController(text: biz?.address ?? '');
    _bizPhoneCtrl = TextEditingController(text: biz?.phone ?? '');
    _bizTaxCtrl = TextEditingController(text: biz?.taxNumber ?? '');
    _outfitGender = biz?.outfitGender ?? 'UNISEX';
    _currency = biz?.currency ?? 'PKR';

    ref.listenManual<AuthState>(authProvider, (prev, next) {
      if (!mounted) return;
      final nextUser = next.user;
      if (nextUser != null && prev?.user != nextUser) {
        if (_nameCtrl.text.isEmpty && nextUser.name.isNotEmpty) {
          _nameCtrl.text = nextUser.name;
        }
        if (_emailCtrl.text.isEmpty && nextUser.email.isNotEmpty) {
          _emailCtrl.text = nextUser.email;
        }
        if (_phoneCtrl.text.isEmpty && nextUser.phone.isNotEmpty) {
          _phoneCtrl.text = nextUser.phone;
        }
        if (_avatar.isEmpty && nextUser.avatar.isNotEmpty) {
          setState(() => _avatar = nextUser.avatar);
        }
      }
      final nextBiz = next.business;
      if (nextBiz != null && prev?.business != nextBiz) {
        if (_bizNameCtrl.text.isEmpty && nextBiz.businessName.isNotEmpty) {
          _bizNameCtrl.text = nextBiz.businessName;
        }
        if (_bizCityCtrl.text.isEmpty && nextBiz.city.isNotEmpty) {
          _bizCityCtrl.text = nextBiz.city;
        }
        if (_bizAddressCtrl.text.isEmpty && nextBiz.address.isNotEmpty) {
          _bizAddressCtrl.text = nextBiz.address;
        }
        if (_bizPhoneCtrl.text.isEmpty && nextBiz.phone.isNotEmpty) {
          _bizPhoneCtrl.text = nextBiz.phone;
        }
        if (_bizTaxCtrl.text.isEmpty && nextBiz.taxNumber.isNotEmpty) {
          _bizTaxCtrl.text = nextBiz.taxNumber;
        }
        setState(() {
          if (nextBiz.businessType.isNotEmpty) {
            _bizTypeCtrl.text = nextBiz.businessType;
          }
          _outfitGender = nextBiz.outfitGender;
          _currency = nextBiz.currency;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _bizNameCtrl.dispose();
    _bizTypeCtrl.dispose();
    _bizCityCtrl.dispose();
    _bizAddressCtrl.dispose();
    _bizPhoneCtrl.dispose();
    _bizTaxCtrl.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final mime =
          picked.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      setState(() => _avatar = 'data:$mime;base64,${base64Encode(bytes)}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Could not pick photo: $e'),
              backgroundColor: AppColors.danger),
        );
      }
    }
  }

  ImageProvider? _avatarImageProvider(String src) {
    if (src.isEmpty) return null;
    if (src.startsWith('data:image')) {
      try {
        final idx = src.indexOf('base64,');
        if (idx != -1) {
          return MemoryImage(base64Decode(src.substring(idx + 7)));
        }
      } catch (_) {
        return null;
      }
    }
    return NetworkImage(src);
  }

  Future<void> _saveProfile() async {
    final phoneErr = PakistaniPhoneValidator.validateOptional(_phoneCtrl.text);
    if (phoneErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(phoneErr), backgroundColor: AppColors.danger),
      );
      return;
    }
    setState(() => _savingProfile = true);
    final err = await ref.read(authProvider.notifier).updateProfile(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          avatar: _avatar,
        );
    if (!mounted) return;
    setState(() => _savingProfile = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Profile updated successfully.'),
        backgroundColor: err == null ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _saveBusiness() async {
    if (_bizNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Store name is required.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    setState(() => _savingBiz = true);
    final err = await ref.read(authProvider.notifier).saveBusiness(
          businessName: _bizNameCtrl.text,
          businessType: _bizTypeCtrl.text,
          outfitGender: _outfitGender,
          city: _bizCityCtrl.text,
          currency: _currency,
          address: _bizAddressCtrl.text,
          phone: _bizPhoneCtrl.text,
          taxNumber: _bizTaxCtrl.text,
          isSetup: ref.read(authProvider).business?.isConfigured != true,
        );
    if (!mounted) return;
    setState(() => _savingBiz = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Business information saved.'),
        backgroundColor: err == null ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _updatePassword() async {
    if (_currentPassCtrl.text.isEmpty || _newPassCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter current password & new password (6+ chars).'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    setState(() => _savingPass = true);
    final err = await ref.read(authProvider.notifier).updateProfile(
          currentPassword: _currentPassCtrl.text,
          newPassword: _newPassCtrl.text,
        );
    if (!mounted) return;
    setState(() => _savingPass = false);
    if (err == null) {
      _currentPassCtrl.clear();
      _newPassCtrl.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Password updated.'),
        backgroundColor: err == null ? AppColors.success : AppColors.danger,
      ),
    );
  }

  Future<void> _launchLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Column(
      children: [
        Material(
          color: Theme.of(context).appBarTheme.backgroundColor,
          child: TabBar(
            controller: _tabCtrl,
            labelColor: Theme.of(context).colorScheme.primary,
            indicatorColor: Theme.of(context).colorScheme.primary,
            tabs: const [
              Tab(text: 'Profile'),
              Tab(text: 'Business Info'),
              Tab(text: 'Account Settings'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // ── Tab 1: Profile ─────────────────────────────────────────
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 34,
                                backgroundColor: AppColors.forestDark,
                                backgroundImage: _avatarImageProvider(_avatar),
                                child: _avatarImageProvider(_avatar) == null
                                    ? Text(
                                        (user?.name.isNotEmpty ?? false)
                                            ? user!.name[0].toUpperCase()
                                            : 'U',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user?.name ?? 'Store Owner',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user?.email ?? '',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondaryLight,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: _pickAvatar,
                                          icon: const Icon(
                                              Icons.camera_alt_outlined,
                                              size: 15),
                                          label: const Text('Change Photo',
                                              style: TextStyle(fontSize: 12)),
                                        ),
                                        if (_avatar.isNotEmpty)
                                          TextButton(
                                            onPressed: () =>
                                                setState(() => _avatar = ''),
                                            child: const Text('Remove',
                                                style: TextStyle(
                                                    color: AppColors.danger,
                                                    fontSize: 12)),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _phoneCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number',
                              hintText: '+92 300 1234567',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _savingProfile ? null : _saveProfile,
                              icon: _savingProfile
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.check_rounded),
                              label: const Text('Save Changes'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // ── Tab 2: Business Information ────────────────────────────
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          TextField(
                            controller: _bizNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Store / Boutique Name *',
                              prefixIcon: Icon(Icons.storefront_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _bizTypeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Business Type',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: ['MEN', 'WOMEN', 'KIDS', 'UNISEX']
                                          .contains(_outfitGender)
                                      ? _outfitGender
                                      : 'UNISEX',
                                  decoration: const InputDecoration(
                                      labelText: 'Outfit Gender'),
                                  items: ['UNISEX', 'WOMEN', 'MEN', 'KIDS']
                                      .map((g) => DropdownMenuItem(
                                          value: g, child: Text(g)))
                                      .toList(),
                                  onChanged: (v) => setState(
                                      () => _outfitGender = v ?? 'UNISEX'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR']
                                          .contains(_currency)
                                      ? _currency
                                      : 'PKR',
                                  decoration: const InputDecoration(
                                      labelText: 'Currency'),
                                  items: ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR']
                                      .map((c) => DropdownMenuItem(
                                          value: c, child: Text(c)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _currency = v ?? 'PKR'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _bizCityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'City',
                              prefixIcon: Icon(Icons.location_city_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _bizAddressCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Boutique Address (for receipts)',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _bizPhoneCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Store Phone (for receipts)',
                              prefixIcon: Icon(Icons.call_outlined),
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _bizTaxCtrl,
                            decoration: const InputDecoration(
                              labelText: 'NTN / Tax Number (optional)',
                              prefixIcon: Icon(Icons.receipt_outlined),
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _savingBiz ? null : _saveBusiness,
                              icon: _savingBiz
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.save_outlined),
                              label: const Text('Save Business Information'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // ── Tab 3: Account Settings ────────────────────────────────
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Subscription Card
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.workspace_premium_outlined,
                          color: AppColors.forestDark),
                      title: const Text('Subscription & Billing',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${user?.subscriptionTier ?? 'Free'} Plan',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SubscriptionScreen()),
                      ),
                    ),
                  ),
                  if (user?.hasAdminAccess == true) ...[
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.shield_outlined,
                            color: AppColors.forestDark),
                        title: const Text('Super Admin Console',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: const Text(
                            'Platform users, revenue & transactions'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AdminDashboardScreen()),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Security & Appearance
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          secondary: const Icon(Icons.dark_mode_outlined),
                          title: const Text('Dark Mode',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          value: user?.themeMode == 'dark',
                          onChanged: (v) => ref
                              .read(authProvider.notifier)
                              .updateProfile(
                                  appearance: {'theme': v ? 'dark' : 'light'}),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.security_outlined),
                          title: const Text('Two-Factor Auth',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          value: user?.twoFactorEnabled ?? false,
                          onChanged: (v) => ref
                              .read(authProvider.notifier)
                              .updateProfile(twoFactorEnabled: v),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.pin_outlined),
                          title: const Text('Quick-Lock PIN',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(authState.hasPinConfigured
                              ? 'PIN enabled'
                              : 'Not configured'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showSetPinSheet(context),
                        ),
                        if (authState.biometricSupported) ...[
                          const Divider(height: 1),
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
                  const SizedBox(height: 12),

                  // Change Password
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Change Password',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _currentPassCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                                labelText: 'Current Password'),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _newPassCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                                labelText: 'New Password (min 6 chars)'),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _savingPass ? null : _updatePassword,
                              child: const Text('Update Password'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Legal & Server Env
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.gavel_outlined),
                          title: const Text('Terms of Service'),
                          trailing:
                              const Icon(Icons.open_in_new_rounded, size: 16),
                          onTap: () => _launchLink(AppConfig.termsUrl),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.privacy_tip_outlined),
                          title: const Text('Privacy Policy'),
                          trailing:
                              const Icon(Icons.open_in_new_rounded, size: 16),
                          onTap: () => _launchLink(AppConfig.privacyUrl),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.dns_outlined),
                          title: const Text('API Server'),
                          subtitle: Text(AppConfig.environmentLabel,
                              style: const TextStyle(fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  OutlinedButton.icon(
                    onPressed: _signOut,
                    icon: const Icon(Icons.logout_rounded,
                        color: AppColors.danger),
                    label: const Text('Sign Out',
                        style: TextStyle(color: AppColors.danger)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.danger),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSetPinSheet(BuildContext context) {
    final pinCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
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

  Future<void> _signOut() async {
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
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, '/login', (route) => false);
      }
    }
  }
}
