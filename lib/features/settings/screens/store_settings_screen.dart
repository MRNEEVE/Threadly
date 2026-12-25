import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/pakistani_phone_validator.dart';
import '../../auth/providers/auth_provider.dart';

class StoreSettingsScreen extends ConsumerStatefulWidget {
  const StoreSettingsScreen({super.key});

  @override
  ConsumerState<StoreSettingsScreen> createState() =>
      _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends ConsumerState<StoreSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _businessNameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _taxNumberCtrl;

  String _businessType = 'Retail Clothing';
  String _outfitGender = 'UNISEX';
  String _currency = 'PKR';
  bool _isLoading = false;

  static const List<String> _businessTypes = [
    'Retail Clothing',
    'Boutique',
    'Wholesale & Distribution',
    'Wholesale',
    'Online Store',
    'Multi-Brand Store',
    'Tailor Shop',
    'Custom Tailoring',
  ];

  static const List<String> _currencies = ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR'];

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
  void initState() {
    super.initState();
    final biz = ref.read(authProvider).business;
    _businessNameCtrl =
        TextEditingController(text: biz?.businessName ?? '');
    _cityCtrl = TextEditingController(text: biz?.city ?? '');
    _phoneCtrl = TextEditingController(text: biz?.phone ?? '');
    _addressCtrl = TextEditingController(text: biz?.address ?? '');
    _taxNumberCtrl = TextEditingController(text: biz?.taxNumber ?? '');
    _businessType = biz?.businessType ?? 'Retail Clothing';
    _outfitGender = biz?.outfitGender ?? 'UNISEX';
    _currency = biz?.currency ?? 'PKR';
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _taxNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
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
          isSetup: false,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.danger),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Store settings saved.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Settings'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _isLoading ? null : _save,
              child: _isLoading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save',
                      style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Business Name
              TextFormField(
                controller: _businessNameCtrl,
                textCapitalization: TextCapitalization.words,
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

              // Business Type
              DropdownButtonFormField<String>(
                initialValue: _businessType,
                decoration: const InputDecoration(
                  labelText: 'Business Type *',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: {
                  ..._businessTypes,
                  if (_businessType.isNotEmpty) _businessType,
                }
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _businessType = v);
                },
              ),
              const SizedBox(height: 16),

              // City
              TextFormField(
                controller: _cityCtrl,
                textCapitalization: TextCapitalization.words,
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
              const SizedBox(height: 20),

              // Gender/Collection selector
              const Text('Collection Type',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 10),
              Row(
                children: _genderOptions.map((opt) {
                  final code = opt['code'] as String;
                  final label = opt['label'] as String;
                  final icon = opt['icon'] as IconData;
                  final color = opt['color'] as Color;
                  final selected = _outfitGender == code;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _outfitGender = code),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(right: 6),
                        padding:
                            const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: selected
                              ? color.withValues(alpha: 0.1)
                              : Theme.of(context).cardTheme.color,
                          border: Border.all(
                            color:
                                selected ? color : AppColors.borderLight,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon,
                                color: selected
                                    ? color
                                    : AppColors.textSecondaryLight,
                                size: 20),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? color
                                      : AppColors.textSecondaryLight),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Phone
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Store Phone (optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                  hintText: '03001234567',
                ),
                validator: (v) =>
                    PakistaniPhoneValidator.validateOptional(v),
              ),
              const SizedBox(height: 16),

              // Currency
              DropdownButtonFormField<String>(
                initialValue: _currencies.contains(_currency) ? _currency : 'PKR',
                decoration: const InputDecoration(
                  labelText: 'Currency',
                  prefixIcon: Icon(Icons.attach_money_outlined),
                ),
                items: _currencies
                    .map((c) =>
                        DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _currency = v);
                },
              ),
              const SizedBox(height: 16),

              // Address
              TextFormField(
                controller: _addressCtrl,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Store Address (optional)',
                  prefixIcon: Icon(Icons.place_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),

              // Tax number
              TextFormField(
                controller: _taxNumberCtrl,
                decoration: const InputDecoration(
                  labelText: 'NTN / Tax Number (optional)',
                  prefixIcon: Icon(Icons.receipt_long_outlined),
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Save Store Settings'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
