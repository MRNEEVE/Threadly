import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../models/pos_models.dart';
import '../services/printer_service.dart';
import '../services/receipt_service.dart';

class ReceiptScreen extends ConsumerStatefulWidget {
  const ReceiptScreen({super.key, required this.receipt});

  final ReceiptData receipt;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  bool _isPrinting = false;

  ReceiptData get receipt => widget.receipt;

  String _buildShareText() {
    final buf = StringBuffer();
    buf.writeln('═══════════════════════════');
    buf.writeln(receipt.storeName.toUpperCase());
    if (receipt.storeAddress.isNotEmpty) buf.writeln(receipt.storeAddress);
    if (receipt.storePhone.isNotEmpty) buf.writeln('Tel: ${receipt.storePhone}');
    buf.writeln('═══════════════════════════');
    buf.writeln('Receipt #: ${receipt.receiptNumber}');
    buf.writeln(
        'Date: ${DateFormat('dd MMM yyyy, hh:mm a').format(receipt.date)}');
    buf.writeln('Cashier: ${receipt.cashierName}');
    buf.writeln('Customer: ${receipt.customerName}');
    if (receipt.customerPhone.isNotEmpty) {
      buf.writeln('Phone: ${receipt.customerPhone}');
    }
    buf.writeln('───────────────────────────');
    for (final item in receipt.items) {
      buf.writeln(item.productName);
      if (item.size.isNotEmpty) buf.write('  Size: ${item.size}');
      if (item.color.isNotEmpty) buf.write('  Color: ${item.color}');
      buf.writeln();
      buf.writeln(
          '  ${item.qty} x ${ApparelConstants.formatCurrency(item.price, currency: receipt.currency)} = ${ApparelConstants.formatCurrency(item.subtotal, currency: receipt.currency)}');
    }
    buf.writeln('───────────────────────────');
    buf.writeln(
        'Subtotal:  ${ApparelConstants.formatCurrency(receipt.subtotal, currency: receipt.currency)}');
    if (receipt.discount > 0) {
      buf.writeln(
          'Discount:  -${ApparelConstants.formatCurrency(receipt.discount, currency: receipt.currency)}');
    }
    if (receipt.tax > 0) {
      buf.writeln(
          'Tax (${receipt.taxRate.toInt()}%): +${ApparelConstants.formatCurrency(receipt.tax, currency: receipt.currency)}');
    }
    buf.writeln(
        'TOTAL:     ${ApparelConstants.formatCurrency(receipt.totalAmount, currency: receipt.currency)}');
    buf.writeln('───────────────────────────');
    buf.writeln('Payment: ${receipt.paymentMethod}');
    if (receipt.easypaisaMobile.isNotEmpty) {
      buf.writeln('Mobile: ${receipt.easypaisaMobile}');
    }
    if (receipt.easypaisaTrxId.isNotEmpty) {
      buf.writeln('Txn ID: ${receipt.easypaisaTrxId}');
    }
    buf.writeln('═══════════════════════════');
    buf.writeln('Thank you for shopping!');
    buf.writeln('Powered by Threadly');
    return buf.toString();
  }

  Future<void> _shareReceipt() async {
    try {
      await ReceiptService.shareDigitalReceipt(receipt);
    } catch (_) {
      await Share.share(
        _buildShareText(),
        subject: 'Receipt ${receipt.receiptNumber}',
      );
    }
  }

  Future<void> _printPdf() async {
    setState(() => _isPrinting = true);
    try {
      await ReceiptService.printOrSavePdf(receipt);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not export PDF: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _printThermal80mm() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Bluetooth thermal printing is available on Android & iOS. Use PDF Print on Web.'),
        ),
      );
      return;
    }

    final available = await ThermalPrinterService.isBluetoothAvailable();
    if (!mounted) return;
    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Enable Bluetooth and grant Bluetooth permissions to print to an 80mm thermal printer.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final alreadyConnected = await ThermalPrinterService.isConnected();
    if (alreadyConnected) {
      setState(() => _isPrinting = true);
      final ok = await ThermalPrinterService.printReceipt80mm(receipt);
      if (!mounted) return;
      setState(() => _isPrinting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              ok ? '80mm receipt sent to printer.' : 'Thermal print failed.'),
          backgroundColor: ok ? AppColors.success : AppColors.danger,
        ),
      );
      return;
    }

    final devices = await ThermalPrinterService.getPairedPrinters();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select 80mm Bluetooth Printer',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (devices.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No paired Bluetooth printers found. Pair your 80mm ESC/POS printer in device settings first.',
                    style: TextStyle(color: AppColors.textSecondaryLight),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: devices.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final d = devices[i];
                      return ListTile(
                        leading: const Icon(Icons.print_rounded,
                            color: AppColors.forestDark),
                        title: Text(d.name.isNotEmpty ? d.name : d.macAddress),
                        subtitle: Text(d.macAddress,
                            style: const TextStyle(fontSize: 11)),
                        onTap: () async {
                          Navigator.pop(ctx);
                          setState(() => _isPrinting = true);
                          final connected =
                              await ThermalPrinterService.connect(d.macAddress);
                          final printed = connected
                              ? await ThermalPrinterService.printReceipt80mm(
                                  receipt)
                              : false;
                          if (!mounted) return;
                          setState(() => _isPrinting = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(printed
                                  ? 'Printed to ${d.name}'
                                  : 'Failed to connect or print to ${d.name}'),
                              backgroundColor: printed
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Print / Export PDF',
            onPressed: _isPrinting ? null : _printPdf,
          ),
          IconButton(
            icon: const Icon(Icons.print_outlined),
            tooltip: '80mm Thermal Print',
            onPressed: _isPrinting ? null : _printThermal80mm,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share',
            onPressed: _shareReceipt,
          ),
          if (receipt.isOfflineDraft)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Tooltip(
                message: 'Queued offline — will sync when online',
                child: Icon(Icons.cloud_queue_rounded,
                    color: AppColors.warning.withValues(alpha: 0.9)),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  if (receipt.isOfflineDraft)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.wifi_off_rounded,
                              color: AppColors.warning, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'This receipt is queued for sync when you\'re back online.',
                              style: TextStyle(
                                  color: AppColors.warning, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            receipt.storeName.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.forestDark,
                                letterSpacing: 1),
                            textAlign: TextAlign.center,
                          ),
                          if (receipt.storeAddress.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(receipt.storeAddress,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondaryLight)),
                            ),
                          if (receipt.storePhone.isNotEmpty)
                            Text('Tel: ${receipt.storePhone}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondaryLight)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: receipt.isOfflineDraft
                                  ? AppColors.warning.withValues(alpha: 0.1)
                                  : AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              receipt.isOfflineDraft ? 'OFFLINE DRAFT' : 'PAID',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                                fontSize: 11,
                                color: receipt.isOfflineDraft
                                    ? AppColors.warning
                                    : AppColors.success,
                              ),
                            ),
                          ),
                          const _Divider(),
                          _ReceiptRow('Receipt #', receipt.receiptNumber),
                          _ReceiptRow(
                              'Date',
                              DateFormat('dd MMM yyyy, hh:mm a')
                                  .format(receipt.date)),
                          _ReceiptRow('Cashier', receipt.cashierName),
                          _ReceiptRow('Customer', receipt.customerName),
                          if (receipt.customerPhone.isNotEmpty)
                            _ReceiptRow('Phone', receipt.customerPhone),
                          if (receipt.taxNumber.isNotEmpty)
                            _ReceiptRow('NTN', receipt.taxNumber),
                          const _Divider(),
                          ...receipt.items.map((item) => _ItemRow(
                                item: item,
                                currency: receipt.currency,
                              )),
                          const _Divider(),
                          _ReceiptRow(
                              'Subtotal',
                              ApparelConstants.formatCurrency(receipt.subtotal,
                                  currency: receipt.currency)),
                          if (receipt.discount > 0)
                            _ReceiptRow(
                              'Discount',
                              '- ${ApparelConstants.formatCurrency(receipt.discount, currency: receipt.currency)}',
                              valueStyle: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w600),
                            ),
                          if (receipt.tax > 0)
                            _ReceiptRow(
                                'Tax (${receipt.taxRate.toInt()}%)',
                                '+ ${ApparelConstants.formatCurrency(receipt.tax, currency: receipt.currency)}'),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('TOTAL',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                              Text(
                                ApparelConstants.formatCurrency(
                                    receipt.totalAmount,
                                    currency: receipt.currency),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: AppColors.forestDark),
                              ),
                            ],
                          ),
                          const _Divider(),
                          _ReceiptRow('Payment', receipt.paymentMethod),
                          if (receipt.easypaisaMobile.isNotEmpty)
                            _ReceiptRow('Mobile', receipt.easypaisaMobile),
                          if (receipt.easypaisaTrxId.isNotEmpty)
                            _ReceiptRow('Txn ID', receipt.easypaisaTrxId),
                          if (receipt.note.isNotEmpty)
                            _ReceiptRow('Note', receipt.note),
                          const _Divider(),
                          const Text(
                            'Thank you for shopping!',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondaryLight),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Powered by Threadly',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondaryLight),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPrinting ? null : _printPdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined,
                              size: 18),
                          label: const Text('PDF'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPrinting ? null : _printThermal80mm,
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: const Text('80mm'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _shareReceipt,
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: const Text('Share'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.popUntil(
                            context,
                            (route) =>
                                route.isFirst ||
                                route.settings.name == '/home');
                      },
                      icon: const Icon(Icons.add_shopping_cart_rounded,
                          size: 18),
                      label: const Text('New Sale'),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow(this.label, this.value, {this.valueStyle});
  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondaryLight)),
          ),
          Expanded(
            child: Text(value,
                style: valueStyle ??
                    const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.currency});
  final ReceiptItem item;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.productName,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              maxLines: 2),
          Row(
            children: [
              if (item.size.isNotEmpty)
                Text('Size: ${item.size}  ',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondaryLight)),
              if (item.color.isNotEmpty)
                Text('Color: ${item.color}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondaryLight)),
              const Spacer(),
              Text(
                '${item.qty} × ${ApparelConstants.formatCurrency(item.price, currency: currency)} = ${ApparelConstants.formatCurrency(item.subtotal, currency: currency)}',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
