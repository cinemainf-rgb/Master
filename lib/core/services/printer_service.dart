import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bluetooth_serial_plus/flutter_bluetooth_serial_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class PrinterService {
  static BluetoothConnection? _bt;
  static String _printerName = 'غير متصلة';
  static bool _isPrinting = false;

  static String get printerName => _printerName;
  static bool get isConnected => _bt != null && _bt!.isConnected;

  // ═══════ Constants ═══════
  static const double _paperWidth = 384;
  static const double _logoWidth = 180;
  static const double _bodySize = 22;
  static const double _numberSize = 62;
  static const double _dateSize = 20;
  static const double _phoneSize = 22;
  static const double _footerSize = 20;
  static const double _titleSize = 28;
  static const double _lineGap = 2;
  static const double _padding = 10;
  static const double _logoGap = 2;

  // ═══════ Auto Connect ═══════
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
        if (n.contains('razytech') ||
            n.contains('5890') ||
            n.contains('printer') ||
            n.contains('pos') ||
            n.contains('thermal')) {
          target = d;
          break;
        }
      }
      if (target == null) return;
      if (_bt != null && _bt!.isConnected) return;
      try {
        _bt?.close();
      } catch (_) {}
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
        if (n.contains('razytech') ||
            n.contains('5890') ||
            n.contains('printer')) {
          chosen = d;
          break;
        }
      }
      try {
        _bt?.close();
      } catch (_) {}
      _bt = await BluetoothConnection.toAddress(chosen.address);
      if (_bt?.isConnected ?? false) {
        _printerName = chosen.name ?? 'Printer';
        return true;
      }
    } catch (_) {}
    return false;
  }

  // ═══════ Bitmap ═══════
  static Future<void> _sendBitmap(ui.Image image,
      {bool invert = false}) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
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
              isBlack = alpha < 50 || gray > 100;
            } else {
              isBlack = alpha > 50 && gray < 150;
            }
            if (isBlack) b |= (0x80 >> bit);
          }
        }
        mono.add(b);
      }
    }

    final bytes = <int>[];
    bytes.addAll([0x1B, 0x40]);
    bytes.addAll([0x1B, 0x61, 0x01]);
    bytes.addAll([0x1D, 0x76, 0x30, 0x00, bytesPerRow & 0xFF, 0,
      h & 0xFF, h >> 8]);
    bytes.addAll(mono);

    _bt!.output.add(Uint8List.fromList(bytes));
    await _bt!.output.allSent;
  }

  // ═══════ Print with logo ═══════
  static Future<void> _printWithLogo(List<String> lines) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    if (_isPrinting) return;
    _isPrinting = true;
    try {
      ui.Image? logoImg;
      double logoHeight = 0;
      double logoTop = 0;
      double logoLeft = 0;
      double logoWidth = 0;
      double drawWidth = 0;
      double drawHeight = 0;

      try {
        final ByteData data =
            await rootBundle.load('assets/images/logo.png');
        final ui.Codec codec = await ui.instantiateImageCodec(
            data.buffer.asUint8List(),
            targetWidth: _logoWidth.toInt());
        final ui.FrameInfo fi = await codec.getNextFrame();
        logoImg = fi.image;
        final byteData =
            await logoImg.toByteData(format: ui.ImageByteFormat.rawRgba);
        final rgba = byteData!.buffer.asUint8List();
        final w = logoImg.width;
        final h = logoImg.height;
        int minY = h, maxY = 0, minX = w, maxX = 0;
        for (int y = 0; y < h; y++) {
          for (int x = 0; x < w; x++) {
            final idx = (y * w + x) * 4;
            final gray = (rgba[idx] + rgba[idx + 1] + rgba[idx + 2]) ~/ 3;
            if (rgba[idx + 3] > 50 && gray > 100) {
              if (y < minY) minY = y;
              if (y > maxY) maxY = y;
              if (x < minX) minX = x;
              if (x > maxX) maxX = x;
            }
          }
        }
        if (maxY > minY && maxX > minX) {
          logoTop = minY.toDouble();
          logoLeft = minX.toDouble();
          logoHeight = (maxY - minY).toDouble();
          logoWidth = (maxX - minX).toDouble();
          final scale = _logoWidth / logoWidth;
          drawWidth = _logoWidth;
          drawHeight = logoHeight * scale;
        }
      } catch (_) {}

      double totalHeight = _padding * 2;
      if (drawHeight > 0) totalHeight += drawHeight + _logoGap;

      final painters = <TextPainter>[];
      for (final line in lines) {
        final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(line);
        final isOnlyNumber = RegExp(r'^[0-9]+$').hasMatch(line.trim());
        final isTitle = line == lines.first;
        final isFooter = line.toLowerCase().contains('fazlaka');
        final isDivider = line.startsWith('---');

        double fontSize;
        FontWeight weight;
        if (line.contains('التاريخ')) {
          fontSize = _dateSize;
          weight = FontWeight.normal;
        } else if (line.contains('010')) {
          fontSize = _phoneSize;
          weight = FontWeight.normal;
        } else if (isDivider) {
          fontSize = _bodySize;
          weight = FontWeight.normal;
        } else if (isOnlyNumber) {
          fontSize = _numberSize;
          weight = FontWeight.bold;
        } else if (isTitle) {
          fontSize = _titleSize;
          weight = FontWeight.bold;
        } else if (isFooter) {
          fontSize = _footerSize;
          weight = FontWeight.normal;
        } else {
          fontSize = _bodySize;
          weight = FontWeight.normal;
        }

        if (line.contains('|')) {
          fontSize = 16;
        }
        if (line.contains('01016620065') && line.contains('01141418040')) {
          fontSize = 16;
        }

        final painter = TextPainter(
          text: TextSpan(
              text: line,
              style: TextStyle(
                  color: Colors.black, fontSize: fontSize, fontWeight: weight)),
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          textAlign: TextAlign.center,
        );
        painter.layout(maxWidth: _paperWidth - _padding * 2);
        painters.add(painter);
        totalHeight += painter.height + _lineGap;
      }

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
          recorder, Rect.fromLTWH(0, 0, _paperWidth, totalHeight));
      canvas.drawRect(Rect.fromLTWH(0, 0, _paperWidth, totalHeight),
          Paint()..color = Colors.white);

      double y = _padding;
      if (logoImg != null && drawHeight > 0 && logoWidth > 0) {
        final paint = Paint()
          ..colorFilter = const ColorFilter.matrix([
            -1, 0, 0, 0, 255,
            0, -1, 0, 0, 255,
            0, 0, -1, 0, 255,
            0, 0, 0, 1, 0
          ]);
        final double x = (_paperWidth - drawWidth) / 2;
        canvas.drawImageRect(
            logoImg,
            Rect.fromLTWH(logoLeft, logoTop, logoWidth, logoHeight),
            Rect.fromLTWH(x, y, drawWidth, drawHeight),
            paint);
        y += drawHeight + _logoGap;
      }

      for (final p in painters) {
        final double x = (_paperWidth - p.width) / 2;
        p.paint(canvas, Offset(x, y));
        y += p.height + _lineGap;
      }

      final picture = recorder.endRecording();
      final img =
          await picture.toImage(_paperWidth.toInt(), totalHeight.ceil());
      await _sendBitmap(img);
    } finally {
      _isPrinting = false;
    }
  }

  static Future<void> _cut() async {
    try {
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x64, 0x03]);
      bytes.addAll([0x1D, 0x56, 0x00]);
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  // ═══════ Public: Print Receipt ═══════
  static Future<void> printReceipt({
    required String storeName,
    required List<Map<String, dynamic>> items,
    required double total,
    required String date,
  }) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      final lines = <String>[];
      lines.add(storeName);
      lines.add(date);
      lines.add('------------------------------');
      for (var item in items) {
        lines.add(
            '${item['name']} x${item['qty']} = ${item['price'] * item['qty']}');
      }
      lines.add('------------------------------');
      lines.add('Total: $total');
      lines.add('Fazlaka Center');
      await _printWithLogo(lines);
      await _cut();
    } catch (_) {}
  }

  // ═══════ Public: Print Machine Receipt ═══════
  static Future<void> printMachineReceipt({
    required String service,
    required String number,
    required double amount,
    double tax = 0,
    required double commission,
    String? machineName,
    String? paymentMethod,
  }) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      final total = amount + tax + commission;
      final now = DateTime.now();
      final dateStr =
          '${now.day}/${now.month}/${now.year} - ${now.hour > 12 ? now.hour - 12 : now.hour == 0 ? 12 : now.hour}:${now.minute.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'م' : 'ص'}';
      final txId =
          (now.millisecondsSinceEpoch % 1000000).toString().padLeft(6, '0');

      final lines = <String>[];
      lines.add('FAZLAKA');
      lines.add('------------------------------');
      lines.add('الخدمة: $service');
      lines.add('الرقم: $number');
      lines.add('المبلغ الصافي: ${_fmt(amount)} ج');
      if (tax > 0) lines.add('الضريبة: ${_fmt(tax)} ج');
      lines.add('العمولة: ${_fmt(commission)} ج');
      lines.add('الاجمالي: ${_fmt(total)} ج');
      lines.add('التاريخ: $dateStr');
      lines.add('رقم العملية: $txId');
      lines.add('------------------------------');
      lines.add('Fazlaka Pay');

      await _printWithLogo(lines);
      await _cut();
    } catch (_) {}
  }

  static String _fmt(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  // ═══════ Public: Print Net Card ═══════
  static Future<void> printNetCard(
    String number,
    String price,
    String quota, [
    String? validity,
  ]) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      String finalValidity = validity ?? '';
      if (finalValidity.isEmpty) {
        if (price == '20') {
          finalValidity = '3 ايام';
        } else if (price == '50') {
          finalValidity = '15 يوم';
        } else if (price == '100') {
          finalValidity = '30 يوم';
        } else if (price == '200') {
          finalValidity = '30 يوم';
        }
      }

      String quotaText = quota;
      if (!quotaText.contains('GB') && !quotaText.contains('جيجا')) {
        quotaText = '${quotaText}GB';
      }

      final now = DateTime.now();
      final dateStr = '${now.day}/${now.month}/${now.year}';
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      await _printWithLogo([
        '01016620065 - 01141418040',
        number,
        'السعر: $price  |  الباقة: $quotaText  |  الصلاحية: $finalValidity',
        'التاريخ: $dateStr | الوقت: $timeStr',
        'Fazlaka Wifi',
      ]);
      await _cut();
    } catch (_) {}
  }
}
