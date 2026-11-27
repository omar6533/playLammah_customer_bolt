import 'package:trivia_game/l10n/app_language.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/auth/auth_event.dart';
import '../bloc/auth/auth_state.dart';
import '../routes/app_router.dart';
import '../services/app_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_footer.dart';
import '../widgets/app_navbar.dart';
import '../widgets/app_text_link.dart';
import '../widgets/auth_form_field.dart';
import '../widgets/auth_heading.dart';
import '../widgets/primary_button.dart';

@RoutePage()
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
            LoginEvent(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            ),
          );
    }
  }

  Future<void> _showForgotPassword() async {
    final emailController = TextEditingController(text: _emailController.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: AppLanguage.dir,
        child: AlertDialog(
          title: Text('استعادة كلمة المرور'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('أدخل بريدك الإلكتروني وبنرسل لك رابط لتعيين كلمة مرور جديدة.'.tr),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(hintText: 'example@email.com'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء'.tr)),
            TextButton(
              onPressed: () => Navigator.pop(ctx, emailController.text.trim()),
              child: Text('إرسال'.tr, style: TextStyle(color: AppColors.primaryRed)),
            ),
          ],
        ),
      ),
    );
    emailController.dispose();
    if (email == null || email.isEmpty || !mounted) return;
    try {
      await AppService().sendPasswordResetEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('إذا كان البريد مسجلاً لدينا، فستصلك رسالة لإعادة تعيين كلمة المرور'.tr),
        backgroundColor: AppColors.success,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(authErrorMessage(e)),
        backgroundColor: AppColors.error,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      backgroundColor: AppColors.white,
      drawer: const AppDrawer(),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            context.router.replace(const HomeRoute());
          } else if (state is EmailVerificationRequired) {
            context.router.replace(const VerifyEmailRoute());
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        child: Column(
          children: [
            const AppNavbar(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.xxl),
                    _buildLoginCard(context, isDesktop),
                    const SizedBox(height: AppSpacing.xxl),
                    const AppFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginCard(BuildContext context, bool isDesktop) {
    final cardWidth =
        isDesktop ? 480.0 : MediaQuery.of(context).size.width - 32.0;

    return Center(
      child: Container(
        width: cardWidth,
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Form(
          key: _formKey,
          child: Directionality(
            textDirection: AppLanguage.dir,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextLink(
                  'العودة إلى الرئيسية'.tr,
                  onTap: () => context.router.replace(const HomeRoute()),
                  trailingIcon: AppLanguage.isEnglish ? Icons.arrow_back : Icons.arrow_forward,
                ),
                const SizedBox(height: 12),
                AuthTitle('تسجيل الدخول'.tr),
                const SizedBox(height: 4),
                AuthSubtitle('سجّل دخولك وابدأ التحدي'.tr),
                const SizedBox(height: AppSpacing.xl),
                AuthFormField(
                  label: 'البريد الإلكتروني *'.tr,
                  hint: 'يرجى إدخال البريد الإلكتروني'.tr,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال البريد الإلكتروني'.tr;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                AuthFormField(
                  label: 'كلمة المرور *'.tr,
                  hint: 'يرجى إدخال كلمة المرور'.tr,
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onToggleObscure: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال كلمة المرور'.tr;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppTextLink(
                    'نسيت كلمة المرور'.tr,
                    onTap: _showForgotPassword,
                    underline: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    return PrimaryButton(
                      label: '← تسجيل الدخول'.tr,
                      onPressed: _handleLogin,
                      isLoading: state is AuthLoading,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: AppTextLink(
                    'إنشاء حساب جديد'.tr,
                    onTap: () => context.router.push(const RegisterRoute()),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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
