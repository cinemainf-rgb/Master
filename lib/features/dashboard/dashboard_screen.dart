import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // هنستخدم أرقام تجريبية عشان نشوف الشكل بس، وبعدين نربطها بالداتابيز الحقيقية
  double netProfit = 2350;
  double todayExpenses = 850;
  double todayIncome = 3200;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(symbol: 'ج', decimalDigits: 0, locale: 'ar_EG');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. الشريط العلوي (التصنيفات)
              _buildTopTabs(),
              const SizedBox(height: 20),
              
              // 2. كروت الملخص (الصافي والدخل والمصاريف)
              _buildSummaryCards(formatter),
              const SizedBox(height: 24),
              
              // 3. حركة سريعة
              const Row(
                children: [
                  Icon(Icons.bolt, color: AppColors.gold, size: 20),
                  SizedBox(width: 8),
                  Text('حركة سريعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 12),
              _buildQuickMovements(),
              
              const SizedBox(height: 24),
              
              // 4. التنبيهات
              const Text('تنبيهات محتاجة انتباهك', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
              const SizedBox(height: 12),
              _buildAlerts(),
              const SizedBox(height: 80), // مسافة للأسفل عشان الشريط السفلي
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTopTabs() {
    final tabs = ['اليوم', 'خزنتي', 'الزباين', 'بيع', 'واي فاي'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((t) {
          bool isSelected = t == 'اليوم';
          return Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isSelected ? AppColors.primary : Colors.black12),
            ),
            child: Text(
              t,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.primary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSummaryCards(NumberFormat formatter) {
    return Row(
      children: [
        // الصافي
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الصافي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 8),
                Text(formatter.format(netProfit), style: const TextStyle(color: AppColors.gold, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        // مصروف اليوم
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('مصروف اليوم', style: TextStyle(color: AppColors.textLight, fontSize: 11)),
                const SizedBox(height: 8),
                Text(formatter.format(todayExpenses), style: const TextStyle(color: AppColors.error, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        // دخل اليوم
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('دخل اليوم', style: TextStyle(color: AppColors.textLight, fontSize: 11)),
                const SizedBox(height: 8),
                Text(formatter.format(todayIncome), style: const TextStyle(color: AppColors.success, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickMovements() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
      child: Column(
        children: [
          _buildMovementRow('بيع شاحن + سماعة', '+ 400 ج', true),
          _buildMovementRow('كارت واي فاي 2GB', '+ 50 ج', true),
          _buildMovementRow('فاتورة فوري - أحمد', '+ 320 ج', true),
          _buildMovementRow('مصاريف تشغيل', '- 130 ج', false),
        ],
      ),
    );
  }

  Widget _buildMovementRow(String title, String amount, bool isIncome) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
          Text(amount, style: TextStyle(color: isIncome ? AppColors.success : AppColors.error, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAlerts() {
    return Column(
      children: [
        // تنبيه الديون
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFFF0F0), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.error.withOpacity(0.3))),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.error),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('2 ديون متأخرة\nأحمد عليه 200 ج + دين تاني', style: TextStyle(color: AppColors.primary, fontSize: 13)),
              ),
              IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textLight), onPressed: () {}),
            ],
          ),
        ),
        // تنبيه الواي فاي
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFFF9E6), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.gold.withOpacity(0.5))),
          child: Row(
            children: [
              const Icon(Icons.wifi, color: AppColors.gold),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('كارت واي فاي هينتهي بعد ساعتين\nكارت 4829105 - باقة 2GB', style: TextStyle(color: AppColors.primary, fontSize: 13)),
              ),
              IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textLight), onPressed: () {}),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.receipt_long, 'تفصيل', () {}),
          _buildNavItem(Icons.wifi, 'واي فاي', () {}),
          _buildNavItem(Icons.shopping_cart, 'بيع', () {}),
          _buildNavItem(Icons.people, 'الزباين', () {}),
          _buildNavItem(Icons.account_balance_wallet, 'خزنتي', () {}),
          _buildNavItem(Icons.home, 'اليوم', () {}, isActive: true),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, VoidCallback onTap, {bool isActive = false}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isActive ? AppColors.gold : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: isActive ? AppColors.primary : Colors.white70, size: 24),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: isActive ? AppColors.gold : Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }
}
