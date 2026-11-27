import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trivia_game/bloc/auth/auth_event.dart';
import 'package:trivia_game/bloc/auth/auth_state.dart';
import 'package:trivia_game/bloc/user/user_event.dart';
import 'firebase_options.dart';
import 'config/app_config.dart';
import 'bloc/auth/auth_bloc.dart';
import 'bloc/category/category_bloc.dart';
import 'bloc/game/game_bloc.dart';
import 'bloc/user/user_bloc.dart';
import 'bloc/question/question_bloc.dart';
import 'routes/app_router.dart';
import 'theme/app_theme.dart';
import 'services/apple_iap_service.dart';
import 'dart:async';
import 'l10n/app_language.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AppLanguage.init();
  AppleIapService.instance.init();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(const TriviaGameApp());
}

class TriviaGameApp extends StatefulWidget {
  const TriviaGameApp({Key? key}) : super(key: key);

  @override
  State<TriviaGameApp> createState() => _TriviaGameAppState();
}

class _TriviaGameAppState extends State<TriviaGameApp> {
  // Kept across rebuilds so switching language doesn't reset navigation.
  final appRouter = AppRouter();

  @override
  void initState() {
    super.initState();
    AppLanguage.english.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    AppLanguage.english.removeListener(_onLanguageChanged);
    super.dispose();
  }

  /// Strings are translated at build time, so every widget has to rebuild.
  void _onLanguageChanged() {
    setState(() {});
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (context as Element).visitChildren(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc()..add(const CheckAuthEvent()),
        ),
        BlocProvider<CategoryBloc>(
          create: (context) => CategoryBloc(),
        ),
        BlocProvider<GameBloc>(
          create: (context) => GameBloc(userId: ''),
        ),
        BlocProvider<UserBloc>(
          create: (context) => UserBloc(),
        ),
        BlocProvider<QuestionBloc>(
          create: (context) => QuestionBloc(),
        ),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            context.read<UserBloc>().add(LoadUserEvent(userId: state.userId));
          }
        },
        child: _ApplePurchaseRefresher(
          child: MaterialApp.router(
            title: AppConfig.appName,
            theme: AppTheme.lightTheme(),
            routerConfig: appRouter.config(),
            debugShowCheckedModeBanner: false,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaleFactor:
                      MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
                ),
                child: child!,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Refreshes the balance when StoreKit redelivers a purchase that was
/// credited outside the store dialog (e.g. after an interrupted payment).
class _ApplePurchaseRefresher extends StatefulWidget {
  final Widget child;
  const _ApplePurchaseRefresher({required this.child});

  @override
  State<_ApplePurchaseRefresher> createState() =>
      _ApplePurchaseRefresherState();
}

class _ApplePurchaseRefresherState extends State<_ApplePurchaseRefresher> {
  StreamSubscription<ApplePurchaseEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = AppleIapService.instance.events.listen((event) {
      final auth = context.read<AuthBloc>().state;
      if (event is ApplePurchaseSucceeded && auth is Authenticated) {
        context.read<UserBloc>().add(LoadUserEvent(userId: auth.userId));
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
