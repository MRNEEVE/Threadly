import '../models/pos_models.dart';
import 'printer_service.dart';

ThermalPrinterBackend createThermalPrinterBackend() => _StubThermalPrinter();

class _StubThermalPrinter implements ThermalPrinterBackend {
  @override
  Future<bool> isBluetoothAvailable() async => false;

  @override
  Future<List<BluetoothPrinterDevice>> getPairedPrinters() async => const [];

  @override
  Future<bool> connect(String macAddress) async => false;

  @override
  Future<bool> isConnected() async => false;

  @override
  Future<bool> disconnect() async => true;

  @override
  Future<bool> printReceipt80mm(ReceiptData receipt) async => false;
}
