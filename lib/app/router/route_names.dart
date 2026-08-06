/// Centralized route names for ONEID.
///
/// Never hardcode route strings anywhere else in the project.
final class RouteNames {
  RouteNames._();

  // ---------------------------------------------------------------------------
  // Authentication
  // ---------------------------------------------------------------------------

  static const String splash = '/';

  static const String onboarding = '/onboarding';

  static const String login = '/login';

  static const String otp = '/otp';

  static const String profileSetup = '/profile-setup';

  static const String pinSetup = '/pin-setup';

  static const String pinLock = '/pin-lock';

  // ---------------------------------------------------------------------------
  // Main Navigation
  // ---------------------------------------------------------------------------

  static const String home = '/home';

  static const String documents = '/documents';

  static const String scanner = '/scanner';

  static const String family = '/family';

  static const String notifications = '/notifications';

  static const String settings = '/settings';

  // ---------------------------------------------------------------------------
  // Document Module
  // ---------------------------------------------------------------------------

  static const String uploadDocument = '/upload-document';

  static const String documentDetails = '/document-details';

  static const String categories = '/categories';

  static const String search = '/search';

  // ---------------------------------------------------------------------------
  // Profile
  // ---------------------------------------------------------------------------

  static const String profile = '/profile';
}
