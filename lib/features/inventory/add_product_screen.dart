import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/db_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/theme_service.dart';
import '../../data/models/product.dart';
import '../../widgets/barcode_scanner.dart';

class AddProductScreen extends StatefulWidget {
  final Product? existingProduct;
  const AddProductScreen({super.key, this.existingProduct});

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
  final _paidCtrl = TextEditingController();

  bool _trackSerial = false;
  final List<String> _serials = [];
  bool get _isEdit => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    if (p != null) {
      _nameCtrl.text = p.name;
      _barcodeCtrl.text = p.barcode;
      _buyCtrl.text = p.buyPrice.toString();
      _sellCtrl.text = p.sellPrice.toString();
      _qtyCtrl.text = p.qty.toString();
      _trackSerial = p.trackSerial;
      _serials.addAll(p.serials);
    }
    _buyCtrl.addListener(_updatePaid);
    _qtyCtrl.addListener(_updatePaid);
  }

  void _updatePaid() {
    if (_isEdit) return;
    final qty = int.tryParse(_qtyCtrl.text) ?? 0;
    final buy = double.tryParse(_buyCtrl.text) ?? 0;
    final total = (qty * buy).toStringAsFixed(0);
    if (_paidCtrl.text != total) {
      _paidCtrl.text = total;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _buyCtrl.dispose();
    _sellCtrl.dispose();
    _qtyCtrl.dispose();
    _serialCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  void _addSerial() {
    final s = _serialCtrl.text.trim();
    if (s.isEmpty) return;
    if (_serials.contains(s)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(LanguageService.tr(
            'السيريال موجود بالفعل!', 'Serial already added!')),
        backgroundColor: AppColors.error,
      ));
      return;
    }
    setState(() {
      _serials.add(s);
      _serialCtrl.clear();
      _qtyCtrl.text = _serials.length.toString();
    });
  }

  Future<void> _scanSerial() async {
    final code = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (code != null && code is String) {
      _serialCtrl.text = code;
      _addSerial();
    }
  }

  void _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_trackSerial && _serials.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(LanguageService.tr(
            'أضف سيريال واحد على الأقل', 'Add at least one serial')),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    final totalQty =
        _trackSerial ? _serials.length : (int.tryParse(_qtyCtrl.text) ?? 0);
    final buyPrice = double.tryParse(_buyCtrl.text) ?? 0;

    // ═══════ Calculate deduction ═══════
    double deductAmount = 0;
    if (!_isEdit) {
      final paid = double.tryParse(_paidCtrl.text.trim());
      deductAmount = paid ?? (buyPrice * totalQty);
    } else {
      final oldQty = widget.existingProduct!.qty;
      final diff = totalQty - oldQty;
      if (diff > 0) deductAmount = buyPrice * diff;
    }

    if (deductAmount > 0 && deductAmount > DbService.getCash()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(LanguageService.tr(
          'الخزنة لا تكفي (المتاح: ${DbService.getCash().toStringAsFixed(0)})',
          'Cash insufficient (available: ${DbService.getCash().toStringAsFixed(0)})',
        )),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    final product = Product(
      id: _isEdit
          ? widget.existingProduct!.id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(),
      barcode: _barcodeCtrl.text.trim(),
      buyPrice: buyPrice,
      sellPrice: double.tryParse(_sellCtrl.text) ?? 0,
      qty: _trackSerial ? _serials.length : totalQty,
      trackSerial: _trackSerial,
      serials: _trackSerial ? List.from(_serials) : [],
    );

    await DbService.saveProduct(product);

    if (deductAmount > 0) {
      await DbService.setCash(DbService.getCash() - deductAmount);
      await DbService.addAuditLog(
        'شراء بضاعة',
        '${_isEdit ? 'زيادة كمية' : 'شراء'} ${product.name} بـ $deductAmount (الكمية: $totalQty)',
      );
    }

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
        title: Text(
          _isEdit
              ? LanguageService.tr('تعديل منتج', 'Edit Product')
              : LanguageService.tr('إضافة منتج جديد', 'Add New Product'),
          style: TextStyle(
            color: ThemeService.text(context),
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _sectionLabel(
                  context, LanguageService.tr('بيانات المنتج', 'Product Info')),
              _textField(
                controller: _nameCtrl,
                label: LanguageService.tr('اسم المنتج', 'Product Name'),
                validator: (v) =>
                    v!.isEmpty ? LanguageService.tr('مطلوب', 'Required') : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _textField(
                      controller: _barcodeCtrl,
                      label: LanguageService.tr(
                          'الباركود (اختياري)', 'Barcode (optional)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _scanButton(
                    onTap: () async {
                      final code = await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BarcodeScannerScreen()),
                      );
                      if (code != null) _barcodeCtrl.text = code;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _sectionLabel(
                  context, LanguageService.tr('الأسعار', 'Pricing')),
              Row(
                children: [
                  Expanded(
                    child: _textField(
                      controller: _buyCtrl,
                      label: LanguageService.tr('سعر الشراء', 'Buy Price'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty
                          ? LanguageService.tr('مطلوب', 'Required')
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _textField(
                      controller: _sellCtrl,
                      label: LanguageService.tr('سعر البيع', 'Sell Price'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty
                          ? LanguageService.tr('مطلوب', 'Required')
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _sectionLabel(
                  context, LanguageService.tr('الكمية', 'Quantity')),
              Container(
                decoration: BoxDecoration(
                  color: ThemeService.surface(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ThemeService.border(context)),
                ),
                child: SwitchListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  title: Text(
                    LanguageService.tr(
                      'يتتبع بالسيريال / الباركود',
                      'Track by serial / barcode',
                    ),
                    style: TextStyle(
                      color: ThemeService.text(context),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  value: _trackSerial,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _trackSerial = v),
                ),
              ),
              const SizedBox(height: 12),
              if (!_trackSerial)
                _textField(
                  controller: _qtyCtrl,
                  label: _isEdit
                      ? LanguageService.tr('الكمية الجديدة', 'New Quantity')
                      : LanguageService.tr(
                          'الكمية الافتتاحية', 'Opening Quantity'),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      v!.isEmpty ? LanguageService.tr('مطلوب', 'Required') : null,
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _textField(
                        controller: _serialCtrl,
                        label: LanguageService.tr(
                            'أضف سيريال جديد', 'Add new serial'),
                        onSubmitted: (_) => _addSerial(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _scanButton(onTap: _addSerial),
                    const SizedBox(width: 6),
                    _scanButton(onTap: _scanSerial, isQr: true),
                  ],
                ),
                if (_serials.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ThemeService.surface(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ThemeService.border(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${LanguageService.tr('السيريالات', 'Serials')} (${_serials.length})',
                          style: TextStyle(
                            color: ThemeService.textMuted(context),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _serials
                              .map((s) => Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.primary
                                            .withOpacity(0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          s,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        GestureDetector(
                                          onTap: () => setState(() {
                                            _serials.remove(s);
                                            _qtyCtrl.text =
                                                _serials.length.toString();
                                          }),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
              ],
              if (!_isEdit) ...[
                const SizedBox(height: 20),
                _sectionLabel(context,
                    LanguageService.tr('الدفع', 'Payment')),
                _textField(
                  controller: _paidCtrl,
                  label: LanguageService.tr(
                      'دفعت كام؟ (إجمالي)', 'Paid Total?'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 12, color: AppColors.warning),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          LanguageService.tr(
                            'هيتم خصم المبلغ من الخزنة (بدون تسجيله كمصروف — الربح هيتحسب عند البيع)',
                            'Amount will be deducted from cash (not recorded as expense — profit is calculated on sale)',
                          ),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: ThemeService.textMuted(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _saveProduct,
                  child: Text(
                    _isEdit
                        ? LanguageService.tr('حفظ التعديل', 'Save Changes')
                        : LanguageService.tr('حفظ المنتج', 'Save Product'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    void Function(String)? onSubmitted,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      style: TextStyle(color: ThemeService.text(context), fontSize: 14),
      decoration: InputDecoration(labelText: label),
    );
  }

  Widget _scanButton({required VoidCallback onTap, bool isQr = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withOpacity(0.4)),
        ),
        child: Icon(
          isQr ? Icons.qr_code_scanner_rounded : Icons.add_circle_rounded,
          color: AppColors.primary,
          size: 24,
        ),
      ),
    );
  }
}
