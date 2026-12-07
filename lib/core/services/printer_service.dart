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

  // طباعة الإيصال مع اللوجو
  static Future<void> printMachineReceipt({
    required String machineName,
    required String service,
    required String number,
    required String customerPhone,
    required double amount,
    required double commission,
  }) async {
    if (_bt == null || !(_bt?.isConnected ?? false)) return;
    try {
      final total = amount + commission;
      final dateStr = DateTime.now().toString().substring(0, 19);
      final txId = DateTime.now().millisecondsSinceEpoch.toString();

      // طباعة اللوجو كصورة (اختياري لو عايز تطبعه، بس حالياً هنطبعه نص)
      final bytes = <int>[];
      bytes.addAll([0x1B, 0x40]); // Init
      bytes.addAll([0x1B, 0x61, 0x01]); // Center
      
      // اللوجو (ممكن نطبع صورة أو نحط اسم المحل)
      bytes.addAll([0x1B, 0x45, 0x01]); // Bold
      bytes.addAll(utf8.encode('FAZLAKA\n'));
      bytes.addAll([0x1B, 0x45, 0x00]); // Bold off
      bytes.addAll(utf8.encode('$machineName\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1B, 0x61, 0x00]); // Left align
      bytes.addAll(utf8.encode('الخدمة: $service\n'));
      bytes.addAll(utf8.encode('المبلغ المدفوع: $total ج.م\n'));
      bytes.addAll(utf8.encode('رقم العملية: $txId\n'));
      bytes.addAll(utf8.encode('رقم العميل: $number\n'));
      if (customerPhone.isNotEmpty) bytes.addAll(utf8.encode('رقم الموبايل: $customerPhone\n'));
      bytes.addAll(utf8.encode('الوقت: $dateStr\n'));
      bytes.addAll(utf8.encode('------------------------------\n'));
      
      bytes.addAll([0x1B, 0x61, 0x01]); // Center
      bytes.addAll(utf8.encode('المبلغ المدفوع يشمل الضريبة\n'));
      bytes.addAll(utf8.encode('للاستفسار برجى الاتصال على 16233\n'));
      bytes.addAll(utf8.encode('Powered by Fazlaka\n\n\n'));
      bytes.addAll([0x1D, 0x56, 0x00]); // Cut
      
      _bt!.output.add(Uint8List.fromList(bytes));
      await _bt!.output.allSent;
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (_) {}
  }
}
