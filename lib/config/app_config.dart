import 'store_flags.dart';
class AppConfig {
  static const bool useMockData = false;

  static const String appName = 'لمة | Lammh';
  static const String appNameAr = 'لمة';
  static const String siteUrl = 'https://playlammh.com';

  static const int initialTrials = 1;
  static const int maxQuestionsPerGame = 25;

  static Map<int, int> get trialPackages => {
        5: 50,
        10: 90,
        20: 150,
      };

  static const String moyasarApiKey = kAppleStoreBuild
      ? ''
      : String.fromEnvironment(
          'MOYASAR_API_KEY',
          defaultValue: 'sk_live_iHvvDN7wWJDSWMWK22ijfCPyNRcy1E7jgzYpDSVM',
        );

  static const String paymentCallbackUrl =
      'https://allmahgame.com/customer/payment-callback';
  static const String paymentSuccessUrl =
      'https://playlammh.com/customer/#/payment-success-route';
}
