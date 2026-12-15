import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../models/pos_models.dart';
import 'printer_service.dart';

ThermalPrinterBackend createThermalPrinterBackend() => _MobileThermalPrinter();

class _MobileThermalPrinter implements ThermalPrinterBackend {
  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<bool> isBluetoothAvailable() async {
    if (!_isMobilePlatform) return false;
    try {
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      return enabled && granted;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<BluetoothPrinterDevice>> getPairedPrinters() async {
    if (!_isMobilePlatform) return const [];
    try {
      final list = await PrintBluetoothThermal.pairedBluetooths;
      return list
          .map((e) => BluetoothPrinterDevice(name: e.name, macAddress: e.macAdress))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<bool> connect(String macAddress) async {
    if (!_isMobilePlatform) return false;
    try {
      return await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isConnected() async {
    if (!_isMobilePlatform) return false;
    try {
      return await PrintBluetoothThermal.connectionStatus;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> disconnect() async {
    if (!_isMobilePlatform) return true;
    try {
      return await PrintBluetoothThermal.disconnect;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> printReceipt80mm(ReceiptData receipt) async {
    if (!_isMobilePlatform) return false;
    final connected = await isConnected();
    if (!connected) return false;

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    final bytes = <int>[];

    bytes.addAll(generator.reset());
    bytes.addAll(
      generator.text(
        receipt.storeName.toUpperCase(),
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      ),
    );
    bytes.addAll(
      generator.text(
        receipt.storeAddress,
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    if (receipt.storePhone.isNotEmpty) {
      bytes.addAll(
        generator.text(
          receipt.storePhone,
          styles: const PosStyles(align: PosAlign.center),
        ),
      );
    }
    bytes.addAll(generator.hr());
    bytes.addAll(
      generator.text('Receipt: ${receipt.receiptNumber}'),
    );
    bytes.addAll(
      generator.text(
        'Date: ${DateFormat('dd MMM yyyy, hh:mm a').format(receipt.date)}',
      ),
    );
    bytes.addAll(generator.text('Customer: ${receipt.customerName}'));
    bytes.addAll(generator.text('Cashier: ${receipt.cashierName}'));
    bytes.addAll(generator.hr());

    for (final item in receipt.items) {
      final variant = [
        if (item.size.isNotEmpty) 'Sz:${item.size}',
        if (item.color.isNotEmpty && item.color != 'Default') item.color,
      ].join(' ');
      bytes.addAll(
        generator.text(
          variant.isEmpty ? item.productName : '${item.productName} ($variant)',
          styles: const PosStyles(bold: true),
        ),
      );
      bytes.addAll(
        generator.row([
          PosColumn(text: '${item.qty} x ${item.price.round()}', width: 6),
          PosColumn(
            text: '${receipt.currency} ${item.subtotal.round()}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      );
    }

    bytes.addAll(generator.hr());
    bytes.addAll(
      generator.row([
        PosColumn(text: 'Subtotal', width: 6),
        PosColumn(
          text: '${receipt.currency} ${receipt.subtotal.round()}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]),
    );
    if (receipt.discount > 0) {
      bytes.addAll(
        generator.row([
          PosColumn(text: 'Discount', width: 6),
          PosColumn(
            text: '-${receipt.currency} ${receipt.discount.round()}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      );
    }
    if (receipt.tax > 0) {
      bytes.addAll(
        generator.row([
          PosColumn(text: 'Tax (${receipt.taxRate.round()}%)', width: 6),
          PosColumn(
            text: '+${receipt.currency} ${receipt.tax.round()}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]),
      );
    }
    bytes.addAll(
      generator.row([
        PosColumn(
          text: 'TOTAL',
          width: 6,
          styles: const PosStyles(bold: true, height: PosTextSize.size2),
        ),
        PosColumn(
          text: '${receipt.currency} ${receipt.totalAmount.round()}',
          width: 6,
          styles: const PosStyles(
            bold: true,
            align: PosAlign.right,
            height: PosTextSize.size2,
          ),
        ),
      ]),
    );
    bytes.addAll(generator.hr());
    bytes.addAll(
      generator.text(
        'Payment: ${receipt.paymentMethod}',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
    );
    bytes.addAll(generator.feed(1));
    bytes.addAll(
      generator.text(
        'Thank you for shopping with us!',
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(
      generator.text(
        'Powered by Threadly POS',
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());

    return PrintBluetoothThermal.writeBytes(bytes);
  }
}
