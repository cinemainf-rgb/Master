import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bluetooth_serial_plus/flutter_bluetooth_serial_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class PrinterService {
  static BluetoothConnection? _bt;
  static String _printerName = 'غير متصلة';

  static String get printerName => _printerName;
  static bool get isConnected => _bt != null && _bt!.isConnected;

  static Future<void> autoConnect() async {
    try {
      await Permission.bluetoothConnect.request();
      await Permission.bluetoothScan.request();
      await Permission.locationWhenInUse.request();
      final enabled = await FlutterBluetoothSerial.instance.isEnabled ?? false;
      if (!enabled) return;
      final bonded = await FlutterBluetoothSerial.instance.getBondedDevices();
      BluetoothDevice? target;
      for (final d in bonded) {
        final n = (d.name ?? '').toLowerCase();
        if (n.contains('razytech') || n.contains('5890') || n.contains('printer')) { target = d; break; }
      }
      if (target == null) return;
      if (_bt != null && _bt!.isConnected) return;
      try { _bt?.close(); } catch (_) {}
      _bt = await BluetoothConnection.toAddress(target.address);
      if (_bt?.isConnected ?? false) {
        _printerName = target.name ?? 'Printer';
      }
    } catch (_) {}
  }

  static Future<bool> pickAndConnect() async {
    try {
      final bonded = await FlutterBluetoothSerial.instance.getBondedDevices();
      if (bonded.isEmpty) return false;
      BluetoothDevice? chosen = bonded.first;
      try { _bt?.close(); } catch (_) {}
      _bt = await BluetoothConnection.toAddress(chosen.address);
      if (_bt?.isConnected ?? false) {
        _printerName = chosen.name ?? 'Printer';
        return true;
      }
    } catch (_) {}
    return false;
  }

  // 🌟 دالة طباعة اللوجو (الحروف سودا والخلفية بيضا)
  static Future<void> _printLogo() async {
    try {
      final ByteData data = await rootBundle.load('assets/images/logo.png');
      final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: 200);
      final ui.FrameInfo fi = await codec.getNextFrame();
      final ui.Image image = fi.image;
      
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final rgba = byteData!.buffer.asUint8List();
      final int width = image.width;
      final int height = image.height;
      final mono = <int>[];

      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x += 8) {
          int b = 0;
          for (int bit = 0; bit < 8; bit++) {
            if (x + bit < width) {
              final idx = (y * width + x + bit) * 4;
              final r = rgba[idx]; final g = rgba[idx + 1]; final bl = rgba[idx + 2];
              final alpha = rgba[idx + 3];
              final gray = (r + g + bl) ~/ 3;
              
              // عكس الألوان: لو اللون فاتح (حروف بيضا) نطبعه أسود، ولو غامق (خلفية) نسيبه أبيض
              if (alpha < 50 || gray > 100) {
                b |= (0x80 >> bit); // حبر أسود
              }
            }
          }
          mono.add(b);
        }
      }
      
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x61, 0x01]); // Center
      bytes.addAll([0x1D, 0x76, 0x30, 0x00, width ~/ 8, 0, height & 0xFF, height >> 8]);
      bytes.addAll(mono);
      bytes.addAll([0x0A]); 
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
    } catch (e) {
      debugPrint('Logo Print Error: $e');
    }
  }

  // فاتورة الكاشير
  static Future<void> printReceipt({required String storeName, required List<Map<String, dynamic>> items, required double total, required String date}) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      await _printLogo();
      
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]);
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll([0x1B, 0x45, 0x01]);
      bytes.addAll(utf8.encode('$storeName\n'));
      bytes.addAll([0x1B, 0x45, 0x00]);
      bytes.addAll(utf8.encode('$date\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1B, 0x61, 0x00]);
      for (var item in items) {
        String line = '${item['name']} x${item['qty']} = ${item['price'] * item['qty']}\n';
        bytes.addAll(utf8.encode(line));
      }
      
      bytes.addAll(utf8.encode('------------------------------\n'));
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll([0x1B, 0x45, 0x01]);
      bytes.addAll(utf8.encode('Total: $total\n'));
      bytes.addAll([0x1B, 0x45, 0x00]);
      bytes.addAll(utf8.encode('Thank You!\n\n\n'));
      bytes.addAll([0x1D, 0x56, 0x00]);
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  // إيصال المكنة
  static Future<void> printMachineReceipt({required String machineName, required String service, required String number, required double amount, required double commission, required String paymentMethod}) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      await _printLogo();
      
      final total = amount + commission;
      final dateStr = DateTime.now().toString().substring(0, 19);
      final txId = DateTime.now().millisecondsSinceEpoch.toString();

      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]);
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll([0x1B, 0x45, 0x01]);
      bytes.addAll(utf8.encode('$machineName\n'));
      bytes.addAll([0x1B, 0x45, 0x00]);
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1B, 0x61, 0x00]);
      bytes.addAll(utf8.encode('الخدمة: $service\n'));
      bytes.addAll(utf8.encode('المبلغ المدفوع: $total ج.م\n'));
      bytes.addAll(utf8.encode('طريقة الدفع: $paymentMethod\n'));
      bytes.addAll(utf8.encode('رقم العملية: $txId\n'));
      bytes.addAll(utf8.encode('رقم العميل: $number\n'));
      bytes.addAll(utf8.encode('الوقت: $dateStr\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll(utf8.encode('Powered by Fazlaka\n\n\n'));
      bytes.addAll([0x1D, 0x56, 0x00]);
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  // كارت الشبكة
  static Future<void> printNetCard(String number, String profile, String quota) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      await _printLogo();
      
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]);
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll([0x1B, 0x45, 0x01]);
      bytes.addAll(utf8.encode('كارت شبكة\n'));
      bytes.addAll([0x1B, 0x45, 0x00]);
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1D, 0x21, 0x11]); 
      bytes.addAll(utf8.encode('$number\n'));
      bytes.addAll([0x1D, 0x21, 0x00]); 
      
      bytes.addAll(utf8.encode('Price: $profile | Quota: ${quota}GB\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      bytes.addAll(utf8.encode('Thank You!\n\n\n'));
      bytes.addAll([0x1D, 0x56, 0x00]);
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }
}
