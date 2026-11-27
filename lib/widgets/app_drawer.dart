import 'package:trivia_game/l10n/app_language.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trivia_game/config/app_config.dart';
import 'package:trivia_game/routes/app_router.dart';
import 'package:trivia_game/widgets/purchase_dialog.dart';
import 'balance_chip.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/auth/auth_event.dart';
import '../bloc/auth/auth_state.dart';
import '../bloc/user/user_state.dart';
import '../bloc/user/user_bloc.dart';
import '../services/app_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AppDrawer extends StatelessWidget {
  final VoidCallback? onLoginTap;

  const AppDrawer({super.key, this.onLoginTap});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLanguage.dir,
      child: Drawer(
        backgroundColor: AppColors.white,
        child: SafeArea(
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              final isAuthenticated = authState is Authenticated;
              return BlocBuilder<UserBloc, UserState>(
                builder: (context, userState) {
                  final userLoaded = userState is UserLoaded ? userState : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Image.asset(
                              'assets/images/logo_full.png',
                              height: 44,
                              fit: BoxFit.contain,
                            ),
                            GestureDetector(
                              onTap: () => Navigator.of(context).pop(),
                              child: const Icon(Icons.close,
                                  color: AppColors.navbarDark, size: 24),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFEEEEEE)),
                      // Profile section (authenticated only)
                      if (isAuthenticated && userLoaded != null) ...[
                        _profileSection(userLoaded),
                        const Divider(height: 1, color: Color(0xFFEEEEEE)),
                      ],
                      // Nav links — scrollable so landscape phones don't overflow
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 8),
                              if (isAuthenticated) ...[
                                _drawerActionLink(
                                  context,
                                  Icons.add_circle_outline,
                                  'إنشاء لعبة'.tr,
                                  () => context.router
                                      .push(const CategorySelectionRoute()),
                                ),
                                _drawerActionLink(
                                  context,
                                  Icons.emoji_events_outlined,
                                  'ألعابي'.tr,
                                  () =>
                                      context.router.push(const MyGamesRoute()),
                                ),
                                _drawerActionLink(
                                  context,
                                  Icons.card_giftcard_outlined,
                                  'الباقات'.tr,
                                  () => PurchaseDialog.show(
                                    context: context,
                                    moyasarApiKey: AppConfig.moyasarApiKey,
                                    callbackUrl: AppConfig.paymentCallbackUrl,
                                    successUrl: AppConfig.paymentSuccessUrl,
                                    onPackageSelected: (package) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'تم اختيار: {a}'.trf({'a': package.title}))),
                                      );
                                    },
                                  ),
                                ),
                              ] else
                                _drawerActionLink(
                                  context,
                                  Icons.play_circle_outline,
                                  'ابدأ اللعب'.tr,
                                  () => context.router.push(const LoginRoute()),
                                ),
                              // Shown in the other language so it's findable either way.
                              _drawerActionLink(
                                context,
                                Icons.language,
                                AppLanguage.isEnglish ? 'العربية' : 'English',
                                () => AppLanguage.setEnglish(!AppLanguage.isEnglish),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFEEEEEE)),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: isAuthenticated
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _logoutButton(context),
                                  TextButton(
                                    onPressed: () => _confirmDeleteAccount(context),
                                    child: Text(
                                      'حذف الحساب'.tr,
                                      style: AppTextStyles.mediumRegular.copyWith(
                                        color: const Color(0xFF999999),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : _loginButton(context),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _profileSection(UserLoaded userState) {
    final balance = userState.userProfile.trialsRemaining +
        userState.userProfile.availableGames;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryRed, width: 1.5),
            ),
            child:
                const Icon(Icons.person, color: AppColors.primaryRed, size: 26),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                userState.userProfile.name,
                style: AppTextStyles.mediumBold.copyWith(
                  color: AppColors.navbarDark,
                  fontSize: 15,
                ),
                textDirection: AppLanguage.dir,
              ),
              const SizedBox(height: 2),
              const SizedBox(height: 4),
              BalanceChip(balance: balance),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final router = context.router;
    final messenger = ScaffoldMessenger.of(context);
    final authBloc = context.read<AuthBloc>();
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: AppLanguage.dir,
        child: AlertDialog(
          title: Text('حذف الحساب'.tr),
          content: Text(
            'سيتم حذف حسابك وألعابك ورصيدك نهائياً، ولا يمكن التراجع عن ذلك. هل أنت متأكد؟'.tr,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء'.tr)),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('حذف نهائياً'.tr, style: TextStyle(color: AppColors.primaryRed)),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    showDialog(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.white)),
    );
    try {
      await AppService().deleteAccount();
      navigator.pop(); // loader
      navigator.pop(); // drawer
      authBloc.add(const LogoutEvent());
      router.replaceAll([const HomeRoute()]);
      messenger.showSnackBar(SnackBar(
        content: Text('تم حذف حسابك'.tr, textDirection: AppLanguage.dir),
      ));
    } catch (e) {
      navigator.pop(); // loader
      messenger.showSnackBar(SnackBar(
        content: Text('تعذر حذف الحساب، حاول مرة أخرى'.tr, textDirection: AppLanguage.dir),
        backgroundColor: AppColors.primaryRed,
      ));
    }
  }

  Widget _logoutButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).pop();
        context.read<AuthBloc>().add(const LogoutEvent());
        context.router.replace(const HomeRoute());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primaryRed,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout, color: AppColors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              'الخروج'.tr,
              style: AppTextStyles.mediumBold.copyWith(
                color: AppColors.white,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loginButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).pop();
        context.router.push(const LoginRoute());
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primaryRed,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          'تسجيل الدخول'.tr,
          style: AppTextStyles.mediumBold.copyWith(
            color: AppColors.white,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _drawerActionLink(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryRed, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTextStyles.mediumRegular.copyWith(
                color: AppColors.navbarDark,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
