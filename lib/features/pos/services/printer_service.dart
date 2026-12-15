import '../models/pos_models.dart';
import 'printer_stub.dart' if (dart.library.io) 'printer_mobile.dart';

class BluetoothPrinterDevice {
  const BluetoothPrinterDevice({required this.name, required this.macAddress});

  final String name;
  final String macAddress;
}

abstract class ThermalPrinterBackend {
  Future<bool> isBluetoothAvailable();
  Future<List<BluetoothPrinterDevice>> getPairedPrinters();
  Future<bool> connect(String macAddress);
  Future<bool> isConnected();
  Future<bool> disconnect();
  Future<bool> printReceipt80mm(ReceiptData receipt);
}

class ThermalPrinterService {
  ThermalPrinterService._();

  static final ThermalPrinterBackend _backend = createThermalPrinterBackend();

  static Future<bool> isBluetoothAvailable() =>
      _backend.isBluetoothAvailable();

  static Future<List<BluetoothPrinterDevice>> getPairedPrinters() =>
      _backend.getPairedPrinters();

  static Future<bool> connect(String macAddress) =>
      _backend.connect(macAddress);

  static Future<bool> isConnected() => _backend.isConnected();

  static Future<bool> disconnect() => _backend.disconnect();

  static Future<bool> printReceipt80mm(ReceiptData receipt) =>
      _backend.printReceipt80mm(receipt);
}
