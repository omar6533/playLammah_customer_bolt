import 'package:trivia_game/l10n/app_language.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:trivia_game/widgets/lammah_logo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/auth/auth_state.dart';
import '../routes/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

@RoutePage()
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Links from Firebase emails land here as ?mode=...&oobCode=...
    final params = Uri.base.queryParameters;
    final mode = params['mode'];
    final oobCode = params['oobCode'];
    if (mode != null && oobCode != null) {
      context.router.replace(AuthActionRoute(mode: mode, oobCode: oobCode));
      return;
    }

    final authBloc = context.read<AuthBloc>();
    bool resolved(AuthState s) => s is! AuthInitial && s is! AuthLoading;
    await Future.wait([
      Future.delayed(const Duration(seconds: 2)),
      if (!resolved(authBloc.state))
        authBloc.stream
            .firstWhere(resolved)
            .timeout(const Duration(seconds: 8), onTimeout: () => const Unauthenticated()),
    ]);
    if (!mounted) return;
    context.router.replace(
      authBloc.state is EmailVerificationRequired ? const VerifyEmailRoute() : const HomeRoute(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.8, end: 1.0),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Opacity(
                      opacity: value,
                      child: child,
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: const LammhLogo(size: 140),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'لمة وتحدي'.tr,
                style: AppTextStyles.xlargeTvExtraBold.copyWith(
                  color: AppColors.white,
                  fontSize: 32,
                ),
              ),
              const SizedBox(height: 48),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                strokeWidth: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
