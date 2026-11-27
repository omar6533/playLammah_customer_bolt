import 'package:trivia_game/l10n/app_language.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'red_pill_button.dart';

class HomeHeroSection extends StatelessWidget {
  final bool isDesktop;
  final VoidCallback onCtaTap;

  const HomeHeroSection({
    super.key,
    required this.isDesktop,
    required this.onCtaTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 80 : 24,
        vertical: isDesktop ? 80 : 48,
      ),
      child: Directionality(
        textDirection: AppLanguage.dir,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryRed.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: AppColors.primaryRed.withValues(alpha: 0.25)),
              ),
              child: Text(
                'لعبة ثقافية جماعية من شخصين فأكثر'.tr,
                style: AppTextStyles.mediumRegular
                    .copyWith(color: AppColors.primaryRed, fontSize: 13),
              ),
            ),
            const SizedBox(height: 28),
            RichText(
              textAlign: TextAlign.center,
              textDirection: AppLanguage.dir,
              text: TextSpan(
                style: AppTextStyles.xlargeTvExtraBold.copyWith(
                  color: AppColors.primaryRed,
                  fontSize: isDesktop ? 72 : 40,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: 'لمّة'.tr,
                    style: AppTextStyles.xlargeTvExtraBold.copyWith(
                      color: AppColors.primaryRed,
                      fontSize: isDesktop ? 72 : 40,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(text: ' وتحدي وين تبي'.tr),
                ],
              ),
            ),
            const SizedBox(height: 36),
            RedPillButton(label: 'ألعب الآن'.tr, onTap: onCtaTap),
          ],
        ),
      ),
    );
  }
}
