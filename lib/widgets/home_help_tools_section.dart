import 'package:trivia_game/l10n/app_language.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class _HelpTool {
  final String emoji;
  final String title;
  final String body;
  final bool beforeQuestion;
  _HelpTool(this.emoji, this.title, this.body,
      {this.beforeQuestion = false});
}

class HomeHelpToolsSection extends StatelessWidget {
  final bool isDesktop;

  HomeHelpToolsSection({super.key, required this.isDesktop});

  static List<_HelpTool> get _helpTools => [
    _HelpTool('😴', 'الصمت حكمة'.tr,
        'تختارون واحد من الفريق المنافس يسكت ولا يشارك في الجواب'.tr,
        beforeQuestion: true),
    _HelpTool('✌️', 'جاوب جوابين'.tr, 'محتارين بين جوابين؟ اختر هالمساعدة'.tr),
    _HelpTool('🎩', 'انكبهم'.tr,
        'جاوب صح وتجبيك النقاط وتخصم زيها من المنافس'.tr),
    _HelpTool('📞', 'نأخذ مكالمة ونقول ألو'.tr,
        'اتصلوا على الصديق اللي ينقد الموقف'.tr),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFFF5F7),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 24,
        vertical: isDesktop ? 56 : 40,
      ),
      child: Directionality(
        textDirection: AppLanguage.dir,
        child: Column(
          children: [
            Text('وسائل المساعدة'.tr,
                style: AppTextStyles.xlargeTvExtraBold
                    .copyWith(color: AppColors.primaryRed, fontSize: 28)),
            const SizedBox(height: 8),
            Text('كل فريق يختار ٣ وسائل قبل بدء اللعبة'.tr,
                style: AppTextStyles.mediumRegular
                    .copyWith(color: AppColors.darkGray, fontSize: 14)),
            const SizedBox(height: 32),
            if (isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _helpToolCard(_helpTools[0])),
                  const SizedBox(width: 16),
                  Expanded(child: _helpToolCard(_helpTools[1])),
                  const SizedBox(width: 16),
                  Expanded(child: _helpToolCard(_helpTools[2])),
                  const SizedBox(width: 16),
                  Expanded(child: _helpToolCard(_helpTools[3])),
                ],
              )
            else
              Column(
                children: _helpTools
                    .map((t) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _helpToolCard(t),
                        ))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _helpToolCard(_HelpTool tool) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primaryRed.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Center(
                child: Text(tool.emoji, style: const TextStyle(fontSize: 32))),
          ),
          const SizedBox(height: 16),
          Text(tool.title,
              style: AppTextStyles.mediumBold
                  .copyWith(color: AppColors.primaryRed, fontSize: 16),
              textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(tool.body,
              style: AppTextStyles.mediumRegular
                  .copyWith(color: AppColors.darkGray, fontSize: 13),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: tool.beforeQuestion
                  ? const Color(0xFFB5D9E8)
                  : AppColors.primaryRed.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              tool.beforeQuestion ? 'تُستخدم قبل السؤال'.tr : 'تُستخدم بعد السؤال'.tr,
              style: AppTextStyles.mediumRegular.copyWith(
                color: tool.beforeQuestion
                    ? const Color(0xFF1A5C75)
                    : AppColors.primaryRed,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
