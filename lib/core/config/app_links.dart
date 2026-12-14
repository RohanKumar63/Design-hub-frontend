import '../../features/legal/domain/legal.dart';

/// Official public web URLs and support contact details for Flaunze.
abstract final class AppLinks {
  static const String websiteUrl = 'https://flaunze.com';
  static const String privacyPolicyUrl = 'https://flaunze.com/privacy-policy/';
  static const String termsUrl = 'https://flaunze.com/terms-and-conditions/';
  static const String designerPrivacyPolicyUrl =
      'https://flaunze.com/privacy-policy/?for=designers';
  static const String designerTermsUrl =
      'https://flaunze.com/terms-and-conditions?for=designers';
  static const String supportUrl = 'https://flaunze.com/support';
  static const String supportEmail = 'help@flaunze.com';

  static String legalUrl(LegalDoc doc) => switch (doc) {
    LegalDoc.terms => termsUrl,
    LegalDoc.privacy => privacyPolicyUrl,
    LegalDoc.designerTerms => designerTermsUrl,
    LegalDoc.designerPrivacy => designerPrivacyPolicyUrl,
  };
}
