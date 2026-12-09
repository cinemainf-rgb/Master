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

  // ============ الاتصال ============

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
        if (n.contains('razytech') || n.contains('5890') || n.contains('printer') || n.contains('pos') || n.contains('thermal')) {
          target = d;
          break;
        }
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
      BluetoothDevice chosen = bonded.first;
      for (final d in bonded) {
        final n = (d.name ?? '').toLowerCase();
        if (n.contains('razytech') || n.contains('5890') || n.contains('printer')) {
          chosen = d;
          break;
        }
      }
      try { _bt?.close(); } catch (_) {}
      _bt = await BluetoothConnection.toAddress(chosen.address);
      if (_bt?.isConnected ?? false) {
        _printerName = chosen.name ?? 'Printer';
        return true;
      }
    } catch (_) {}
    return false;
  }

  // ============ قلب الطباعة - طباعة أي صورة ============

  static Future<void> _sendBitmap(ui.Image image, {bool invert = false}) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final rgba = byteData!.buffer.asUint8List();
    final int w = image.width;
    final int h = image.height;
    final int bytesPerRow = (w + 7) ~/ 8;
    final mono = <int>[];

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x += 8) {
        int b = 0;
        for (int bit = 0; bit < 8; bit++) {
          if (x + bit < w) {
            final idx = (y * w + x + bit) * 4;
            final gray = (rgba[idx] + rgba[idx + 1] + rgba[idx + 2]) ~/ 3;
            final alpha = rgba[idx + 3];

            bool isBlack;
            if (invert) {
              // للوجو بس: حروفه بيضا وخلفيته سودة
              // فبنعكسه: الأبيض يبقى حبر أسود، والأسود يبقى ورق أبيض
              isBlack = alpha < 50 || gray > 100;
            } else {
              // للكلام العادي: الأسود يبقى حبر أسود
              isBlack = alpha > 50 && gray < 150;
            }

            if (isBlack) {
              b |= (0x80 >> bit);
            }
          }
        }
        mono.add(b);
      }
    }

    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]); // Reset
    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll([0x1D, 0x76, 0x30, 0x00, bytesPerRow & 0xFF, 0, h & 0xFF, h >> 8]);
    bytes.addAll(mono);
    bytes.addAll([0x0A]);

    _bt!.output.add(Uint8List.fromList(bytes));
    await _bt!.output.allSent;
  }

  // ============ اللوجو - حروفه بيضا وخلفيته سودة فبنعكسه ============

  static Future<void> _printLogo() async {
    try {
      final ByteData data = await rootBundle.load('assets/images/logo.png');
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 200,
      );
      final ui.FrameInfo fi = await codec.getNextFrame();
      await _sendBitmap(fi.image, invert: true);
    } catch (e) {
      debugPrint('Logo Print Error: $e');
    }
  }

  // ============ تحويل أي سطور لصورة وطباعتها ============
  // دي اللي بتصلح العربي والأرقام والانجليزي

  static Future<void> _printLinesAsImage(List<String> lines) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;

    const double width = 384; // عرض ورقة 58mm
    const double padding = 10;

    double totalHeight = padding;
    final painters = <TextPainter>[];

    for (final line in lines) {
      final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(line);
      final isOnlyNumber = RegExp(r'^[0-9]+$').hasMatch(line.trim());
      final isTitle = line == lines.first && isArabic;

      final painter = TextPainter(
        text: TextSpan(
          text: line,
          style: TextStyle(
            color: Colors.black,
            fontSize: isOnlyNumber ? 48 : (isTitle ? 30 : 26),
            fontWeight: (isOnlyNumber || isTitle) ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        textAlign: TextAlign.center,
      );
      painter.layout(maxWidth: width - padding * 2);
      painters.add(painter);
      totalHeight += painter.height + 8;
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, totalHeight));
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, totalHeight),
      Paint()..color = Colors.white,
    );

    double y = padding;
    for (final p in painters) {
      final double x = (width - p.width) / 2;
      p.paint(canvas, Offset(x, y));
      y += p.height + 8;
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), totalHeight.toInt());
    await _sendBitmap(img); // الكلام من غير عكس
  }

  static Future<void> _cut() async {
    try {
      final bytes = <int>[];
      bytes.addAll([0x0A, 0x0A, 0x0A]);
      bytes.addAll([0x1D, 0x56, 0x00]); // قص
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  // ============ فاتورة الكاشير ============

  static Future<void> printReceipt({
    required String storeName,
    required List<Map<String, dynamic>> items,
    required double total,
    required String date,
  }) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      await _printLogo();

      final lines = <String>[];
      lines.add(storeName);
      lines.add(date);
      lines.add('------------------------------');
      for (var item in items) {
        lines.add('${item['name']} x${item['qty']} = ${item['price'] * item['qty']}');
      }
      lines.add('------------------------------');
      lines.add('Total: $total');
      lines.add('Thank You!');

      await _printLinesAsImage(lines);
      await _cut();
    } catch (_) {}
  }

  // ============ إيصال المكنة ============

  static Future<void> printMachineReceipt({
    required String machineName,
    required String service,
    required String number,
    required double amount,
    required double commission,
    required String paymentMethod,
  }) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      await _printLogo();

      final total = amount + commission;
      final dateStr = DateTime.now().toString().substring(0, 19);
      final txId = DateTime.now().millisecondsSinceEpoch.toString();

      await _printLinesAsImage([
        machineName,
        '------------------------------',
        'الخدمة: $service',
        'المبلغ المدفوع: $total ج.م',
        'طريقة الدفع: $paymentMethod',
        'رقم العملية: $txId',
        'رقم العميل: $number',
        'الوقت: $dateStr',
        '------------------------------',
        'Powered by Fazlaka',
      ]);
      await _cut();
    } catch (_) {}
  }

  // ============ كارت الشبكة ============

  static Future<void> printNetCard(String number, String profile, String quota) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      await _printLogo();
      await _printLinesAsImage([
        'كارت شبكة',
        '------------------------------',
        number,
        'Price: $profile | Quota: ${quota}GB',
        '------------------------------',
        'Thank You!',
      ]);
      await _cut();
    } catch (_) {}
  }
}
