import '../../../core/mock/fake_delay.dart';
import '../domain/legal.dart';

/// Sample admin content. `TODO(backend)`: the real text comes from the CMS.
class MockLegalRepository implements LegalRepository {
  const MockLegalRepository({this.simulateError = false});

  final bool simulateError;

  @override
  Future<LegalDocument> load(LegalDoc doc) async {
    await fakeDelay(300);
    if (simulateError) throw Exception('Mock error');
    return switch (doc) {
      LegalDoc.terms => LegalDocument(
        title: 'Terms & Conditions',
        updatedAt: DateTime(2026, 9, 1),
        sections: const [
          (
            heading: '1. Using DesignHub',
            body:
                'DesignHub connects customers with independent fashion '
                'designers. You must be 18 or older, give true details and '
                'keep your password private.',
          ),
          (
            heading: '2. Bookings',
            body:
                'A booking reserves a consultation slot with a designer. '
                'Prices shown are starting prices; the final price is agreed '
                'with the designer and paid at the studio.',
          ),
          (
            heading: '3. Designers',
            body:
                'Designers are responsible for their store details, services, '
                'prices and the work they deliver. Stores are verified before '
                'they go live.',
          ),
          (
            heading: '4. Content',
            body:
                'Posts and reels belong to the designers who publish them. Do '
                'not copy or resell them without permission. Report anything '
                'that breaks these rules from the post or reel menu.',
          ),
          (
            heading: '5. Changes',
            body:
                'We may update these terms. We will tell you in the app '
                'before important changes take effect.',
          ),
        ],
      ),
      LegalDoc.privacy => LegalDocument(
        title: 'Privacy Policy',
        updatedAt: DateTime(2026, 9, 1),
        sections: const [
          (
            heading: 'What we collect',
            body:
                'Your name, email, phone number, city, the designers you '
                'follow, your bookings and, if you allow it, your location to '
                'show designers near you.',
          ),
          (
            heading: 'How we use it',
            body:
                'To run your account and bookings, show nearby designers, '
                'send the notifications you turned on and keep the app safe.',
          ),
          (
            heading: 'Who sees it',
            body:
                'A designer you book sees your name, the time you chose and '
                'your note. We never sell your data.',
          ),
          (
            heading: 'Your choices',
            body:
                'Change notifications, location and privacy settings any '
                'time, download a copy of your data from Data & Privacy, or '
                'delete your account from Account Settings.',
          ),
        ],
      ),
    };
  }
}
