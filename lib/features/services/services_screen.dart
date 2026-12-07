import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('كل الخدمات')),
      body: const Center(child: Text('هنا هنحط كل الأزرار', style: TextStyle(color: AppColors.textLight))),
    );
  }
}
