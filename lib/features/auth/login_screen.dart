import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/mikrotik_service.dart';
import '../main_nav/main_nav_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _host = TextEditingController(text: '10.10.10.1');
  final _user = TextEditingController(text: 'admin');
  final _pass = TextEditingController();
  bool _remember = true;
  bool _busy = false;
  String _msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    _user.text = sp.getString('router_user') ?? 'admin';
    _pass.text = sp.getString('router_pass') ?? '';
    _host.text = sp.getString('router_host') ?? '10.10.10.1';
    setState(() {});
  }

  Future<void> _doLogin() async {
    setState(() { _busy = true; _msg = ''; });
    try {
      // محاولة الاتصال
      await MikrotikService().run(_host.text.trim(), _user.text.trim(), _pass.text, '/ip/hotspot/user/print');
      
      final sp = await SharedPreferences.getInstance();
      if (_remember) {
        await sp.setString('router_user', _user.text.trim());
        await sp.setString('router_pass', _pass.text);
        await sp.setString('router_host', _host.text.trim());
      } else {
        await sp.remove('router_user');
        await sp.remove('router_pass');
      }
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainNavScreen(
          host: _host.text.trim(), user: _user.text.trim(), pass: _pass.text,
        )));
      }
    } catch (e) {
      // هنا بنطبع الخطأ الحقيقي
      setState(() => _msg = 'الخطأ: ${e.toString()}');
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              const Text('FAZLAKA', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: AppColors.gold, letterSpacing: 4)),
              const SizedBox(height: 40),
              TextField(controller: _host, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Server IP')),
              const SizedBox(height: 16),
              TextField(controller: _user, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'اسم المستخدم')),
              const SizedBox(height: 16),
              TextField(controller: _pass, obscureText: true, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'كلمة السر')),
              const SizedBox(height: 16),
              Row(
                children: [
                  Checkbox(value: _remember, activeColor: AppColors.gold, onChanged: (v) => setState(() => _remember = v ?? false)),
                  const Text('تذكرني', style: TextStyle(color: Colors.white70)),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: _busy ? null : _doLogin,
                  child: _busy ? const CircularProgressIndicator(color: AppColors.background) : const Text('دخول / CONNECT'),
                ),
              ),
              if (_msg.isNotEmpty) Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_msg, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center,),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
