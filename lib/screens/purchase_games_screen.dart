import 'package:trivia_game/l10n/app_language.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';

class GamePackage {
  final String title;
  final String price;
  final Color color;

  GamePackage({
    required this.title,
    required this.price,
    required this.color,
  });
}

@RoutePage()
class PurchaseGamesScreen extends StatefulWidget {
  const PurchaseGamesScreen({Key? key}) : super(key: key);

  @override
  State<PurchaseGamesScreen> createState() => _PurchaseGamesScreenState();
}

class _PurchaseGamesScreenState extends State<PurchaseGamesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPurchaseDialog();
    });
  }

  List<GamePackage> _getPackages() {
    return [
      GamePackage(
        title: '10 ألعاب'.tr,
        price: 'SAR 230',
        color: AppColors.primaryRed,
      ),
      GamePackage(
        title: '5 العاب'.tr,
        price: 'SAR 122',
        color: const Color(0xFF9C27B0),
      ),
      GamePackage(
        title: '2 لعاب'.tr,
        price: 'SAR 55',
        color: const Color(0xFF4CAF50),
      ),
      GamePackage(
        title: '1 لعاب'.tr,
        price: 'SAR 30',
        color: const Color(0xFFE91E63),
      ),
    ];
  }

  void _showPurchaseDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(AppSpacing.lg),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacing.lg),
                decoration: const BoxDecoration(
                  color: AppColors.primaryRed,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 40),
                    Text(
                      'إنشاء لعبة'.tr,
                      style: AppTextStyles.extraLargeTvBold.copyWith(
                        color: AppColors.white,
                        fontSize: 28,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.white, size: 28),
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        context.router.pop();
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    Text(
                      'لعبة جماعية تفاعلية يختار فيها معرفتكم و ثقافتكم'.tr,
                      style: AppTextStyles.largeTvBold.copyWith(
                        color: const Color(0xFF333333),
                        fontSize: 18,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'لإنشاء لعبة جديدة اضغط على ( لعبة جديدة )'.tr,
                            style: AppTextStyles.mediumRegular.copyWith(
                              color: const Color(0xFF666666),
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: AppSpacing.xs),
                          Text(
                            'و لاسترجاع الألعاب السابقة، اضغط على ( ألعابي )'.tr,
                            style: AppTextStyles.mediumRegular.copyWith(
                              color: const Color(0xFF666666),
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: AppSpacing.xl),
                    ..._getPackages().map((package) => Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.md),
                          child: _buildPackageButton(package),
                        )),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      if (mounted && Navigator.of(context).canPop()) {
        context.router.pop();
      }
    });
  }

  Widget _buildPackageButton(GamePackage package) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        decoration: BoxDecoration(
          color: package.color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: package.color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              package.price,
              style: AppTextStyles.extraLargeTvBold.copyWith(
                color: AppColors.white,
                fontSize: 24,
              ),
            ),
            Text(
              package.title,
              style: AppTextStyles.extraLargeTvBold.copyWith(
                color: AppColors.white,
                fontSize: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('شراء ألعاب'.tr, style: AppTextStyles.largeTvBold),
        backgroundColor: AppColors.primaryRed,
        foregroundColor: AppColors.white,
      ),
      body: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
