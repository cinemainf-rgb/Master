import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/product.dart';
import '../../widgets/barcode_scanner.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});
  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _buyCtrl = TextEditingController();
  final _sellCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _serialCtrl = TextEditingController();

  bool _trackSerial = false;
  final List<String> _serials = [];

  void _addSerial() {
    final s = _serialCtrl.text.trim();
    if (s.isEmpty) return;
    if (_serials.contains(s)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('السيريال موجود بالفعل!', 'Serial already added!')), backgroundColor: AppColors.error));
      return;
    }
    setState(() {
      _serials.add(s);
      _serialCtrl.clear();
      _qtyCtrl.text = _serials.length.toString();
    });
  }

  Future<void> _scanSerial() async {
    final code = await Navigator.push(context, MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()));
    if (code != null && code is String) {
      _serialCtrl.text = code;
      _addSerial();
    }
  }

  void _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_trackSerial && _serials.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(LanguageService.tr('أضف سيريال واحد على الأقل', 'Add at least one serial')), backgroundColor: AppColors.error));
      return;
    }

    final newProduct = Product(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(),
      barcode: _barcodeCtrl.text.trim(),
      buyPrice: double.tryParse(_buyCtrl.text) ?? 0,
      sellPrice: double.tryParse(_sellCtrl.text) ?? 0,
      qty: _trackSerial ? _serials.length : (int.tryParse(_qtyCtrl.text) ?? 0),
      trackSerial: _trackSerial,
      serials: _trackSerial ? List.from(_serials) : [],
    );

    await DbService.saveProduct(newProduct);

    if (mounted) {
      HapticFeedback.heavyImpact();
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeService.bg(context),
      appBar: AppBar(
        title: Text(LanguageService.tr('إضافة منتج جديد', 'Add New Product'), style: TextStyle(color: ThemeService.text(context))),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                style: TextStyle(color: ThemeService.text(context)),
                decoration: InputDecoration(labelText: LanguageService.tr('اسم المنتج', 'Product Name')),
                validator: (v) => v!.isEmpty ? LanguageService.tr('مطلوب', 'Required') : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barcodeCtrl,
                      style: TextStyle(color: ThemeService.text(context)),
                      decoration: InputDecoration(labelText: LanguageService.tr('الباركود (اختياري)', 'Barcode (optional)')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary, size: 30),
                    onPressed: () async {
                      final String? scannedCode = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BarcodeScannerScreen())
                      );
                      if (scannedCode != null) _barcodeCtrl.text = scannedCode;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _buyCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: ThemeService.text(context)),
                      decoration: InputDecoration(labelText: LanguageService.tr('سعر الشراء', 'Buy Price')),
                      validator: (v) => v!.isEmpty ? LanguageService.tr('مطلوب', 'Required') : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _sellCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: ThemeService.text(context)),
                      decoration: InputDecoration(labelText: LanguageService.tr('سعر البيع', 'Sell Price')),
                      validator: (v) => v!.isEmpty ? LanguageService.tr('مطلوب', 'Required') : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: Text(LanguageService.tr('يتتبع بالسيريال / الباركود؟', 'Track by serial / barcode?'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                value: _trackSerial,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() {
                  _trackSerial = v;
                  if (!v) _serials.clear();
                }),
              ),
              if (!_trackSerial) ...[
                TextFormField(
                  controller: _qtyCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: ThemeService.text(context)),
                  decoration: InputDecoration(labelText: LanguageService.tr('الكمية الافتتاحية', 'Opening Quantity')),
                  validator: (v) => v!.isEmpty ? LanguageService.tr('مطلوب', 'Required') : null,
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _serialCtrl,
                        style: TextStyle(color: ThemeService.text(context)),
                        decoration: InputDecoration(labelText: LanguageService.tr('السيريال / الباركود', 'Serial / Barcode')),
                        onSubmitted: (_) => _addSerial(),
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.add_circle, color: AppColors.primary), onPressed: _addSerial),
                    IconButton(icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary), onPressed: _scanSerial),
                  ],
                ),
                if (_serials.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: ThemeService.card(context), borderRadius: BorderRadius.circular(12), border: Border.all(color: ThemeService.border(context))),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _serials.map((s) => Chip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        onDeleted: () => setState(() { _serials.remove(s); _qtyCtrl.text = _serials.length.toString(); }),
                      )).toList(),
                    ),
                  ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _saveProduct,
                  child: Text(LanguageService.tr('حفظ المنتج', 'Save Product'), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
