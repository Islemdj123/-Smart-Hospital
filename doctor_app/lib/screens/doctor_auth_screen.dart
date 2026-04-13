import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/doctor_auth_service.dart';

class DoctorAuthScreen extends StatefulWidget {
  const DoctorAuthScreen({super.key});

  @override
  State<DoctorAuthScreen> createState() => _DoctorAuthScreenState();
}

class _DoctorAuthScreenState extends State<DoctorAuthScreen> {
  final _authService = DoctorAuthService();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _error;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _institutionController = TextEditingController();

  String? _selectedSpecialty;
  final List<String> _specialties = [
    'Médecine Générale',
    'Cardiologie',
    'Pédiatrie',
    'Gynécologie-Obstétrique',
    'Orthopédie',
    'Ophtalmologie',
    'ORL',
    'Dermatologie',
    'Neurologie',
    'Psychiatrie',
    'Gastro-entérologie',
    'Néphrologie',
    'Urologie',
    'Endocrinologie',
    'Hématologie',
    'Oncologie',
    'Pneumologie',
    'Rhumatologie',
    'Radiologie',
    'Anesthésie-Réanimation',
    'Médecine Physique et Réadaptation',
    'Médecine d\'Urgence',
    'Chirurgie Générale',
    'Neurochirurgie',
    'Chirurgie Cardio-Thoracique',
    'Chirurgie Plastique',
  ];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _institutionController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() {
      _error = null;
      _isLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      String? error;
      if (_isLogin) {
        error = await authProvider.login(
          _emailController.text.trim(),
          _passwordController.text,
        );
      } else {
        error = await _authService.registerDoctor(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          fullName: _nameController.text.trim(),
          specialty: _selectedSpecialty ?? 'general',
          institution: _institutionController.text.trim(),
        );
        if (error == null) {
          error = await authProvider.login(
            _emailController.text.trim(),
            _passwordController.text,
          );
        }
      }

      if (mounted) {
        if (error != null) {
          setState(() => _error = error);
        }
        // GoRouter will handle redirection automatically because it's listening to AuthProvider
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'خطأ: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isLogin ? 'دخول الطبيب' : 'تسجيل طبيب جديد'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                // Logo or Icon
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.how_to_reg,
                      size: 64,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  _isLogin ? 'دخول الطبيب' : 'تسجيل طبيب جديد',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                ),
                const SizedBox(height: 32),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: 'البريد الإلكتروني',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: InputDecoration(
                labelText: 'كلمة المرور',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              obscureText: _obscurePassword,
            ),
            if (!_isLogin) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'الاسم الكامل',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedSpecialty,
                decoration: InputDecoration(
                  labelText: 'التخصص',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.badge),
                ),
                items: _specialties
                    .map((spec) => DropdownMenuItem(
                          value: spec,
                          child: Text(spec),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _selectedSpecialty = value),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _institutionController,
                decoration: InputDecoration(
                  labelText: 'اسم المؤسسة',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.business),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade900),
                ),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _handleSubmit,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isLogin ? 'دخول' : 'تسجيل'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(
                _isLogin
                    ? 'ليس لديك حساب؟ سجل الآن'
                    : 'هل لديك حساب؟ ادخل الآن',
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
}
}
