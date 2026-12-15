import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/pakistani_phone_validator.dart';
import '../../../core/widgets/threadly_logo.dart';
import '../providers/auth_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentStep = 0;
  static const int _totalSteps = 3;

  // Step 1 — Store Identity
  final _step1Key = GlobalKey<FormState>();
  final _businessNameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  String _businessType = 'Retail Clothing';

  // Step 2 — Collection / Gender
  String _outfitGender = 'UNISEX';

  // Step 3 — Contact & Currency
  final _step3Key = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _taxNumberCtrl = TextEditingController();
  String _currency = 'PKR';

  bool _isLoading = false;

  static const List<String> _businessTypes = [
    'Retail Clothing',
    'Boutique',
    'Online Store',
    'Wholesale',
    'Multi-Brand Store',
    'Tailor Shop',
  ];

  static const List<String> _currencies = ['PKR', 'USD', 'EUR', 'GBP'];

  static const List<Map<String, dynamic>> _genderOptions = [
    {
      'code': 'MEN',
      'label': "Men's",
      'icon': Icons.man_rounded,
      'color': Color(0xFF3B82F6),
    },
    {
      'code': 'WOMEN',
      'label': "Women's",
      'icon': Icons.woman_rounded,
      'color': Color(0xFFEC4899),
    },
    {
      'code': 'KIDS',
      'label': "Kids'",
      'icon': Icons.child_care_rounded,
      'color': Color(0xFFF59E0B),
    },
    {
      'code': 'UNISEX',
      'label': 'Unisex',
      'icon': Icons.all_inclusive_rounded,
      'color': Color(0xFF10B981),
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _businessNameCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _taxNumberCtrl.dispose();
    super.dispose();
  }

  void _goNext() {
    if (_currentStep == 0) {
      if (!_step1Key.currentState!.validate()) return;
    }
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _save();
    }
  }

  void _goBack() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _save() async {
    if (!_step3Key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final error = await ref.read(authProvider.notifier).saveBusiness(
          businessName: _businessNameCtrl.text.trim(),
          businessType: _businessType,
          outfitGender: _outfitGender,
          city: _cityCtrl.text.trim(),
          currency: _currency,
          address: _addressCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          taxNumber: _taxNumberCtrl.text.trim(),
          isSetup: true,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.danger),
      );
    } else {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    }
  }

  void _skip() {
    ref.read(authProvider.notifier).skipBusinessSetup();
    Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 540;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Row(
                    children: [
                      ThreadlyLogo(
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Threadly',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _skip,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),

                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    children: List.generate(_totalSteps, (i) {
                      return Expanded(
                        child: Container(
                          margin: EdgeInsets.only(right: i < _totalSteps - 1 ? 6 : 0),
                          height: 4,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: i <= _currentStep
                                ? Theme.of(context).colorScheme.primary
                                : AppColors.borderLight,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Text(
                  'Step ${_currentStep + 1} of $_totalSteps',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                ),

                // Pages
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _currentStep = i),
                    children: [
                      _buildStep1(isWide),
                      _buildStep2(),
                      _buildStep3(isWide),
                    ],
                  ),
                ),

                // Bottom navigation
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Row(
                    children: [
                      if (_currentStep > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _goBack,
                            child: const Text('Back'),
                          ),
                        ),
                      if (_currentStep > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _goNext,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : Text(_currentStep == _totalSteps - 1
                                  ? 'Save & Launch'
                                  : 'Continue'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(bool isWide) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Form(
        key: _step1Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Store Identity',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Tell us about your business',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondaryLight,
                    )),
            const SizedBox(height: 24),
            TextFormField(
              controller: _businessNameCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Store / Business Name *',
                prefixIcon: Icon(Icons.store_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().length < 2) {
                  return 'Business name must be at least 2 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _businessType,
              decoration: const InputDecoration(
                labelText: 'Business Type *',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: _businessTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _businessType = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cityCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'City *',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter your city';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your Collection',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('What type of clothing do you sell?',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondaryLight,
                  )),
          const SizedBox(height: 24),
          ...(_genderOptions.map((opt) {
            final code = opt['code'] as String;
            final label = opt['label'] as String;
            final icon = opt['icon'] as IconData;
            final color = opt['color'] as Color;
            final selected = _outfitGender == code;
            return GestureDetector(
              onTap: () => setState(() => _outfitGender = code),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 12),
                height: 72,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: selected
                      ? color.withValues(alpha: 0.08)
                      : Theme.of(context).cardTheme.color,
                  border: Border.all(
                    color: selected ? color : AppColors.borderLight,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: selected ? color : AppColors.textSecondaryLight, size: 28),
                    const SizedBox(width: 16),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? color
                            : Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(Icons.check_circle_rounded, color: color),
                  ],
                ),
              ),
            );
          })),
        ],
      ),
    );
  }

  Widget _buildStep3(bool isWide) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Form(
        key: _step3Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Contact & Currency',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Optional — you can update these later.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondaryLight,
                    )),
            const SizedBox(height: 24),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Store Phone (optional)',
                prefixIcon: Icon(Icons.phone_outlined),
                hintText: '03001234567 or +923001234567',
              ),
              validator: (v) => PakistaniPhoneValidator.validateOptional(v),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: const InputDecoration(
                labelText: 'Currency',
                prefixIcon: Icon(Icons.attach_money_outlined),
              ),
              items: _currencies
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _currency = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressCtrl,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Store Address (optional)',
                prefixIcon: Icon(Icons.place_outlined),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _taxNumberCtrl,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'NTN / Tax Number (optional)',
                prefixIcon: Icon(Icons.receipt_long_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
