import 'package:trivia_game/l10n/app_language.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trivia_game/routes/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../bloc/game/game_bloc.dart';
import '../bloc/game/game_event.dart';
import '../bloc/game/game_state.dart';
import '../services/app_service.dart';
import '../utils/responsive_helper.dart';
import '../widgets/primary_button.dart';

@RoutePage()
class GameSetupScreen extends StatefulWidget {
  final List<String> selectedSubcategories;

  const GameSetupScreen({
    Key? key,
    required this.selectedSubcategories,
  }) : super(key: key);

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _gameNameController = TextEditingController();
  final _leftTeamController = TextEditingController();
  final _rightTeamController = TextEditingController();
  final _scrollController = ScrollController();
  final _gameNameKey = GlobalKey();
  final _leftTeamKey = GlobalKey();
  final _rightTeamKey = GlobalKey();

  @override
  void dispose() {
    _gameNameController.dispose();
    _leftTeamController.dispose();
    _rightTeamController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenPadding = ResponsiveHelper.getScreenPadding(context);
    final isLandscape = ResponsiveHelper.isLandscape(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('إعداد اللعبة'.tr, style: AppTextStyles.largeTvBold),
        backgroundColor: AppColors.primaryRed,
        foregroundColor: AppColors.white,
      ),
      body: BlocListener<GameBloc, GameState>(
        listenWhen: (previous, current) =>
            previous is! GameInProgress && current is GameInProgress,
        listener: (context, state) {
          if (state is GameInProgress) {
            context.router.replace(
              QuestionGridRoute(gameId: state.gameId),
            );
          } else if (state is GameError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.primaryRed,
              ),
            );
          }
        },
        child: BlocBuilder<GameBloc, GameState>(
          builder: (context, state) {
            return SingleChildScrollView(
              controller: _scrollController,
              padding: screenPadding,
              child: Form(
                key: _formKey,
                child: isLandscape
                    ? _buildLandscapeLayout(state)
                    : _buildPortraitLayout(state),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(GameState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        SizedBox(height: AppSpacing.xl),
        _buildGameNameField(),
        SizedBox(height: AppSpacing.xl),
        _buildTeamsSection(),
        SizedBox(height: AppSpacing.xxl),
        _buildStartButton(state),
        SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _buildLandscapeLayout(GameState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        SizedBox(height: AppSpacing.lg),
        _buildGameNameField(),
        SizedBox(height: AppSpacing.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildLeftTeamCard()),
            SizedBox(width: AppSpacing.lg),
            Expanded(child: _buildRightTeamCard()),
          ],
        ),
        SizedBox(height: AppSpacing.xl),
        _buildStartButton(state),
        SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryYellow.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryYellow,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.sports_esports,
            size: 48,
            color: AppColors.primaryRed,
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            'أدخل تفاصيل اللعبة'.tr,
            style: AppTextStyles.largeTvBold,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.xs),
          Text(
            'عدد الفئات المختارة: {a}'.trf({'a': widget.selectedSubcategories.length}),
            style: AppTextStyles.mediumRegular.copyWith(
              color: AppColors.darkGray,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildGameNameField() {
    return Column(
      key: _gameNameKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'اسم اللعبة'.tr,
          style: AppTextStyles.largeTvBold,
        ),
        SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _gameNameController,
          textAlign: TextAlign.start,
          style: AppTextStyles.mediumRegular,
          decoration: InputDecoration(
            hintText: 'مثال: مباراة الأصدقاء'.tr,
            hintStyle: AppTextStyles.mediumRegular.copyWith(
              color: AppColors.darkGray.withOpacity(0.5),
            ),
            filled: true,
            fillColor: AppColors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.lightGray, width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.lightGray, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primaryRed, width: 2),
            ),
            contentPadding: EdgeInsets.all(AppSpacing.md),
            prefixIcon: Icon(Icons.games, color: AppColors.primaryRed),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'الرجاء إدخال اسم اللعبة'.tr;
            }
            if (value.trim().length < 3) {
              return 'يجب أن يكون الاسم 3 أحرف على الأقل'.tr;
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTeamsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الفرق المتنافسة'.tr,
          style: AppTextStyles.largeTvBold,
        ),
        SizedBox(height: AppSpacing.md),
        _buildLeftTeamCard(),
        SizedBox(height: AppSpacing.md),
        _buildRightTeamCard(),
      ],
    );
  }

  Widget _buildLeftTeamCard() {
    return Container(
      key: _leftTeamKey,
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryRed,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primaryRed,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.group,
                  color: AppColors.white,
                  size: 24,
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Text(
                'الفريق الأيسر'.tr,
                style: AppTextStyles.mediumBold.copyWith(
                  color: AppColors.primaryRed,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _leftTeamController,
            textAlign: TextAlign.start,
            style: AppTextStyles.mediumRegular,
            decoration: InputDecoration(
              hintText: 'اسم الفريق الأيسر'.tr,
              hintStyle: AppTextStyles.mediumRegular.copyWith(
                color: AppColors.darkGray.withOpacity(0.5),
              ),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.lightGray),
              ),
              contentPadding: EdgeInsets.all(AppSpacing.sm),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'الرجاء إدخال اسم الفريق'.tr;
              }
              if (value.trim().length < 2) {
                return 'يجب أن يكون الاسم حرفين على الأقل'.tr;
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRightTeamCard() {
    return Container(
      key: _rightTeamKey,
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryYellow.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryYellow,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primaryYellow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.group,
                  color: AppColors.white,
                  size: 24,
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Text(
                'الفريق الأيمن'.tr,
                style: AppTextStyles.mediumBold.copyWith(
                  color: AppColors.primaryYellow,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _rightTeamController,
            textAlign: TextAlign.start,
            style: AppTextStyles.mediumRegular,
            decoration: InputDecoration(
              hintText: 'اسم الفريق الأيمن'.tr,
              hintStyle: AppTextStyles.mediumRegular.copyWith(
                color: AppColors.darkGray.withOpacity(0.5),
              ),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.lightGray),
              ),
              contentPadding: EdgeInsets.all(AppSpacing.sm),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'الرجاء إدخال اسم الفريق'.tr;
              }
              if (value.trim().length < 2) {
                return 'يجب أن يكون الاسم حرفين على الأقل'.tr;
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton(GameState state) {
    final isLoading = state is GameLoading;

    return PrimaryButton(
      text: isLoading ? 'جاري الإنشاء...'.tr : 'ابدأ اللعبة'.tr,
      onPressed: isLoading ? null : _startGame,
      icon: isLoading ? null : Icons.play_arrow,
    );
  }

  void _startGame() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (isValid) {
      final userId = AppService().getCurrentUserId() ?? '';
      context.read<GameBloc>().add(
            CreateGameEvent(
              userId: userId,
              gameName: _gameNameController.text.trim(),
              leftTeamName: _leftTeamController.text.trim(),
              rightTeamName: _rightTeamController.text.trim(),
              selectedSubcategories: widget.selectedSubcategories,
            ),
          );
      return;
    }

    // Find the first empty field and scroll to it
    GlobalKey? firstInvalidKey;
    String missingFieldMessage;

    if (_gameNameController.text.trim().isEmpty) {
      firstInvalidKey = _gameNameKey;
      missingFieldMessage = 'يرجى إدخال اسم اللعبة'.tr;
    } else if (_leftTeamController.text.trim().isEmpty) {
      firstInvalidKey = _leftTeamKey;
      missingFieldMessage = 'يرجى إدخال اسم الفريق الأيسر'.tr;
    } else if (_rightTeamController.text.trim().isEmpty) {
      firstInvalidKey = _rightTeamKey;
      missingFieldMessage = 'يرجى إدخال اسم الفريق الأيمن'.tr;
    } else {
      missingFieldMessage = 'يرجى التحقق من البيانات المدخلة'.tr;
    }

    if (firstInvalidKey?.currentContext != null) {
      Scrollable.ensureVisible(
        firstInvalidKey!.currentContext!,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.1,
      );
    }

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                missingFieldMessage,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                textDirection: AppLanguage.dir,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        duration: const Duration(seconds: 3),
        elevation: 6,
      ),
    );
  }
}
