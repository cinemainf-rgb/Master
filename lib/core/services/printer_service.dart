import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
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

  // 1. طباعة فاتورة الكاشير (اللي كانت ناقصة)
  static Future<void> printReceipt({required String storeName, required List<Map<String, dynamic>> items, required double total, required String date}) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]); // Init
      bytes.addAll([0x1B, 0x61, 0x01]); // Center
      bytes.addAll([0x1B, 0x45, 0x01]); // Bold
      bytes.addAll(utf8.encode('$storeName\n'));
      bytes.addAll([0x1B, 0x45, 0x00]); // Unbold
      bytes.addAll(utf8.encode('$date\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1B, 0x61, 0x00]); // Left align
      for (var item in items) {
        String line = '${item['name']} x${item['qty']} = ${item['price'] * item['qty']}\n';
        bytes.addAll(utf8.encode(line));
      }
      
      bytes.addAll(utf8.encode('------------------------------\n'));
      bytes.addAll([0x1B, 0x61, 0x01]); // Center
      bytes.addAll([0x1B, 0x45, 0x01]); // Bold
      bytes.addAll(utf8.encode('Total: $total\n'));
      bytes.addAll([0x1B, 0x45, 0x00]); // Unbold
      bytes.addAll(utf8.encode('Thank You!\n\n\n'));
      bytes.addAll([0x1D, 0x56, 0x00]); // Cut
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  // 2. طباعة إيصال المكنة (فودافون، وي، إلخ)
  static Future<void> printMachineReceipt({required String machineName, required String service, required String number, required double amount, required double commission}) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      final total = amount + commission;
      final dateStr = DateTime.now().toString().substring(0, 19);
      final txId = DateTime.now().millisecondsSinceEpoch.toString();

      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]);
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll([0x1B, 0x45, 0x01]);
      bytes.addAll(utf8.encode('FAZLAKA\n'));
      bytes.addAll([0x1B, 0x45, 0x00]);
      bytes.addAll(utf8.encode('$machineName\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      bytes.addAll([0x1B, 0x61, 0x00]);
      bytes.addAll(utf8.encode('الخدمة: $service\n'));
      bytes.addAll(utf8.encode('المبلغ المدفوع: $total ج.م\n'));
      bytes.addAll(utf8.encode('رقم العملية: $txId\n'));
      bytes.addAll(utf8.encode('رقم العميل: $number\n'));
      bytes.addAll(utf8.encode('الوقت: $dateStr\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll(utf8.encode('المبلغ المدفوع يشمل الضريبة\n'));
      bytes.addAll(utf8.encode('Powered by Fazlaka\n\n\n'));
      bytes.addAll([0x1D, 0x56, 0x00]);
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  // 3. طباعة كارت المايكروتيك
  static Future<void> printNetCard(String number, String profile, String quota) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, 384, 220));
      canvas.drawRect(ui.Rect.fromLTWH(0, 0, 384, 220), ui.Paint()..color = const Color(0xFFFFFFFF));
      
      void drawText(String text, double y, double size, bool bold) {
        final builder = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: ui.TextAlign.center, fontSize: size, fontWeight: bold ? ui.FontWeight.bold : ui.FontWeight.normal, textDirection: ui.TextDirection.ltr));
        builder.pushStyle(ui.TextStyle(color: const Color(0xFF000000), fontSize: size, fontWeight: bold ? ui.FontWeight.bold : ui.FontWeight.normal));
        builder.addText(text);
        builder.pop();
        final p = builder.build()..layout(ui.ParagraphConstraints(width: 384));
        canvas.drawParagraph(p, ui.Offset(0, y));
      }
      
      drawText('FAZLAKA', 10, 42, true);
      drawText('01016620065 - 01141418040', 70, 22, false);
      drawText('------------------------------', 105, 22, false);
      drawText(number, 130, 58, true);
      drawText('Price: $profile | Quota: ${quota}GB', 195, 22, false);
      
      final pic = recorder.endRecording();
      final img = await pic.toImage(384, 220);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final rgba = byteData!.buffer.asUint8List();
      final mono = <int>[];
      
      for (int y = 0; y < 220; y++) {
        for (int x = 0; x < 384; x += 8) {
          int b = 0;
          for (int bit = 0; bit < 8; bit++) {
            final idx = (y * 384 + x + bit) * 4;
            final r = rgba[idx]; final g = rgba[idx + 1]; final bl = rgba[idx + 2];
            final gray = (r + g + bl) ~/ 3;
            if (gray < 150) b |= (0x80 >> bit);
          }
          mono.add(b);
        }
      }
      
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]);
      bytes.addAll([0x1B, 0x61, 0x01]);
      bytes.addAll([0x1D, 0x76, 0x30, 0x00, 48, 0, 220, 0]);
      bytes.addAll(mono);
      bytes.addAll([0x0A, 0x0A, 0x0A]);
      bytes.addAll([0x1D, 0x56, 0x00]);
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }
}
