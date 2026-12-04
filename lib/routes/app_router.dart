import 'package:auto_route/auto_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:trivia_game/screens/payment_failure_screen.dart';
import 'package:trivia_game/screens/payment_webview_screen.dart';
import '../screens/home_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/landing_screen.dart';
import '../screens/category_selection_screen.dart';
import '../screens/game_setup_screen.dart';
import '../screens/question_grid_screen.dart';
import '../screens/question_display_screen.dart';
import '../screens/my_games_screen.dart';
import '../screens/purchase_games_screen.dart';
import '../screens/game_over_screen.dart';
import '../screens/payment_success_screen.dart';
import '../screens/verify_email_screen.dart';
import '../screens/auth_action_screen.dart';

import '../config/store_flags.dart';

part 'app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(page: SplashRoute.page, initial: true),
        AutoRoute(page: HomeRoute.page),
        AutoRoute(page: LoginRoute.page),
        AutoRoute(page: RegisterRoute.page),
        AutoRoute(page: LandingRoute.page),
        AutoRoute(page: CategorySelectionRoute.page),
        AutoRoute(page: GameSetupRoute.page),
        AutoRoute(page: QuestionGridRoute.page),
        AutoRoute(page: QuestionDisplayRoute.page),
        AutoRoute(page: MyGamesRoute.page),
        AutoRoute(page: GameOverRoute.page),
        AutoRoute(page: PaymentSuccessRoute.page),
        // Moyasar checkout: website only, left out of the App Store binary.
        if (!kAppleStoreBuild) ...[
          AutoRoute(page: PurchaseGamesRoute.page),
          AutoRoute(page: PaymentFailureRoute.page),
          AutoRoute(page: PaymentWebviewRoute.page),
        ],
        AutoRoute(page: VerifyEmailRoute.page),
        AutoRoute(page: AuthActionRoute.page),
      ];
}
