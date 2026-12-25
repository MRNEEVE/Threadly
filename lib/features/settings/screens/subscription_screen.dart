import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/subscription_provider.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() =>
      _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen>
    with WidgetsBindingObserver {
  bool _pendingExternalCheckout = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(subscriptionProvider.notifier).loadSubscription();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingExternalCheckout) {
      _pendingExternalCheckout = false;
      ref.read(subscriptionProvider.notifier).loadSubscription();
      ref.read(authProvider.notifier).refreshProfile();
    }
  }

  Future<void> _upgrade(String chargePeriod) async {
    final url = await ref
        .read(subscriptionProvider.notifier)
        .createCheckoutSession(chargePeriod);
    if (!mounted) return;

    if (url != null) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        _pendingExternalCheckout = true;
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open checkout browser window.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } else {
      final error = ref.read(subscriptionProvider).error;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<void> _switchToFree() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Switch to Free Plan'),
        content: const Text(
            'You will lose access to Premium features immediately. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Switch to Free',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final err =
          await ref.read(subscriptionProvider.notifier).switchToFree();
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(subscriptionProvider);
    final isPaid =
        state.tier == 'Premium' || state.tier == 'Annual';
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscription & Billing'),
        actions: [
          IconButton(
            tooltip: 'Refresh Status',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () async {
              await ref.read(subscriptionProvider.notifier).loadSubscription();
              await ref.read(authProvider.notifier).refreshProfile();
            },
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Current Plan Card ───────────────────────────────
                  _CurrentPlanCard(state: state, onSwitchToFree: _switchToFree),
                  const SizedBox(height: 20),

                  // ── Upgrade Cards ───────────────────────────────────
                  if (!isPaid || state.tier == 'Premium') ...[
                    Text('Available Plans',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _UpgradePlanCard(
                      name: 'Free',
                      price: '\$0/month',
                      features: const [
                        'Up to 50 clothing products',
                        'Core POS billing & receipts',
                        'Basic sales & inventory tracking',
                      ],
                      isCurrentPlan: state.tier == 'Free',
                      color: AppColors.textSecondaryLight,
                      onUpgrade: state.isUpgrading ? null : _switchToFree,
                      isUpgrading: state.isUpgrading,
                    ),
                    const SizedBox(height: 12),
                    if (isWide)
                      Row(
                        children: [
                          Expanded(
                            child: _UpgradePlanCard(
                              name: 'Premium',
                              price: '\$5/month',
                              features: const [
                                'Unlimited products',
                                'Full POS features',
                                'AI Store Assistant',
                                'Advanced analytics',
                                'Priority support',
                              ],
                              isCurrentPlan: state.tier == 'Premium',
                              color: const Color(0xFFD97706),
                              onUpgrade: state.isUpgrading
                                  ? null
                                  : () => _upgrade('MONTHLY'),
                              isUpgrading: state.isUpgrading,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _UpgradePlanCard(
                              name: 'Annual',
                              price: '\$52/year',
                              savingLabel: 'Save ~13%',
                              features: const [
                                'Everything in Premium',
                                '2 months free',
                                'Early access features',
                                'Dedicated support',
                                'Unlimited everything',
                              ],
                              isCurrentPlan: state.tier == 'Annual',
                              color: const Color(0xFF7C3AED),
                              onUpgrade: state.isUpgrading
                                  ? null
                                  : () => _upgrade('YEARLY'),
                              isUpgrading: state.isUpgrading,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _UpgradePlanCard(
                        name: 'Premium',
                        price: '\$5/month',
                        features: const [
                          'Unlimited products',
                          'Full POS features',
                          'AI Store Assistant',
                          'Advanced analytics',
                          'Priority support',
                        ],
                        isCurrentPlan: state.tier == 'Premium',
                        color: const Color(0xFFD97706),
                        onUpgrade: state.isUpgrading
                            ? null
                            : () => _upgrade('MONTHLY'),
                        isUpgrading: state.isUpgrading,
                      ),
                      const SizedBox(height: 12),
                      _UpgradePlanCard(
                        name: 'Annual',
                        price: '\$52/year',
                        savingLabel: 'Save ~13%',
                        features: const [
                          'Everything in Premium',
                          '2 months free',
                          'Early access features',
                          'Dedicated support',
                          'Unlimited everything',
                        ],
                        isCurrentPlan: state.tier == 'Annual',
                        color: const Color(0xFF7C3AED),
                        onUpgrade: state.isUpgrading
                            ? null
                            : () => _upgrade('YEARLY'),
                        isUpgrading: state.isUpgrading,
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],

                  // ── Billing History ─────────────────────────────────
                  Text('Billing History',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  if (state.billingHistory.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('No billing history yet.',
                            style: TextStyle(
                                color: AppColors.textSecondaryLight)),
                      ),
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.billingHistory.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final rec = state.billingHistory[i];
                          return ListTile(
                            title: Text(rec.planName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13)),
                            subtitle: Text(
                              '${rec.paymentMethod}  •  ${DateFormat('dd MMM yyyy').format(rec.date)}',
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${rec.currency} ${rec.amount.toStringAsFixed(rec.amount.truncateToDouble() == rec.amount ? 0 : 2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: (rec.status.toLowerCase() == 'failed'
                                            ? AppColors.danger
                                            : AppColors.success)
                                        .withValues(alpha: 0.1),
                                    borderRadius:
                                        BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                      rec.status.isNotEmpty
                                          ? rec.status
                                          : 'Paid',
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              rec.status.toLowerCase() == 'failed'
                                                  ? AppColors.danger
                                                  : AppColors.success)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _CurrentPlanCard extends StatelessWidget {
  const _CurrentPlanCard({required this.state, required this.onSwitchToFree});
  final SubscriptionState state;
  final VoidCallback onSwitchToFree;

  static const Map<String, List<String>> _planFeatures = {
    'Free': [
      '50 products limit',
      'Basic POS',
      'Standard analytics',
      '1 store',
    ],
    'Premium': [
      'Unlimited products',
      'Full POS features',
      'AI Store Assistant',
      'Advanced analytics',
      'Priority support',
    ],
    'Annual': [
      'Everything in Premium',
      '2 months free',
      'Early access features',
      'Dedicated support',
      'Unlimited everything',
    ],
  };

  Color get _color {
    switch (state.tier) {
      case 'Annual':
        return const Color(0xFF7C3AED);
      case 'Premium':
        return const Color(0xFFD97706);
      default:
        return AppColors.textSecondaryLight;
    }
  }

  String get _priceStr {
    switch (state.tier) {
      case 'Annual':
        return '\$52/year';
      case 'Premium':
        return '\$5/month';
      default:
        return '\$0/month (Free)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final features = _planFeatures[state.tier] ?? _planFeatures['Free']!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Current Plan',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: _color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    state.tier,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _color,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(_priceStr,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _color)),
            if (state.expiresAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Renews on ${DateFormat('dd MMM yyyy').format(state.expiresAt!)}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondaryLight),
              ),
            ],
            const SizedBox(height: 12),
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded,
                        size: 16, color: _color),
                    const SizedBox(width: 8),
                    Text(f,
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ),
            if (state.tier != 'Free') ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onSwitchToFree,
                child: const Text('Switch to Free Plan',
                    style: TextStyle(
                        color: AppColors.danger, fontSize: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UpgradePlanCard extends StatelessWidget {
  const _UpgradePlanCard({
    required this.name,
    required this.price,
    this.savingLabel,
    required this.features,
    required this.isCurrentPlan,
    required this.color,
    required this.onUpgrade,
    required this.isUpgrading,
  });

  final String name;
  final String price;
  final String? savingLabel;
  final List<String> features;
  final bool isCurrentPlan;
  final Color color;
  final VoidCallback? onUpgrade;
  final bool isUpgrading;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(name,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: color)),
                const Spacer(),
                if (savingLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(savingLabel!,
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(price,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: color)),
            const SizedBox(height: 10),
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(Icons.check_rounded, size: 14, color: color),
                    const SizedBox(width: 6),
                    Text(f, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isCurrentPlan ? null : onUpgrade,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCurrentPlan ? null : color,
                  foregroundColor: Colors.white,
                ),
                child: isUpgrading && !isCurrentPlan
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(isCurrentPlan ? 'Current Plan' : 'Upgrade to $name'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
