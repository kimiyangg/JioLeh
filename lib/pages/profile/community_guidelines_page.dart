import 'package:flutter/material.dart';

import 'package:jio_leh/config/support_contact.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_page_header.dart';

/// The community guidelines: what is not allowed on JioLeh!, what happens to
/// content that breaks the rules, and how to reach a human about it.
///
/// Reachable from Settings and from the sign-in screen, so a user agrees to it
/// before posting anything and can find it again afterwards.
class CommunityGuidelinesPage extends StatelessWidget {
  const CommunityGuidelinesPage({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const CommunityGuidelinesPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppPageHeader(title: 'Community Guidelines'),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      _Paragraph(
                        'JioLeh! is for sharing places with friends. There is '
                        'zero tolerance for objectionable content or abusive '
                        'behaviour on this app.',
                      ),
                      _Heading('What is not allowed'),
                      _Bullet(
                        'Hate speech, slurs, or attacks on anyone for '
                        'who they are',
                      ),
                      _Bullet('Harassment, bullying, threats, or violence'),
                      _Bullet('Sexual, explicit, or otherwise obscene content'),
                      _Bullet('Content that sexualises or endangers minors'),
                      _Bullet('Spam, scams, and impersonating other people'),
                      _Bullet(
                        'Illegal activity, or photos of other people '
                        'posted without their agreement',
                      ),
                      _Heading('How we enforce this'),
                      _Paragraph(
                        'Reviews, place names, captions, chat messages, and '
                        'profiles are screened for offensive language before '
                        'they are saved. Anything that gets past that can be '
                        'reported from the ••• menu next to it.',
                      ),
                      _Paragraph(
                        'Reported content is hidden from you straight away and '
                        'reviewed within ${SupportContact.responseWindow}. '
                        'Content that breaks these guidelines is removed, and '
                        'accounts that keep breaking them are removed too.',
                      ),
                      _Heading('Blocking'),
                      _Paragraph(
                        'You can block anyone from their profile. Blocking is '
                        'immediate and private: their pins, reviews, and '
                        'messages disappear for you, yours disappear for them, '
                        'and they are not told about it. Manage your blocked '
                        'accounts in Settings.',
                      ),
                      _Heading('Your content and your account'),
                      _Paragraph(
                        'You can delete any review, pin, or photo you have '
                        'posted at any time, and you can delete your whole '
                        'account from Settings. Deleting your account removes '
                        'your profile, pins, reviews, photos, OpenJios, and '
                        'messages for good.',
                      ),
                      _Heading('Contact us'),
                      _Paragraph(
                        'Questions, appeals, or something urgent? Email '
                        '${SupportContact.email} and a person will get back '
                        'to you.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.scaledFont(AppTextSizes.body),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.scaledFont(AppTextSizes.label),
          height: 1.4,
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: context.scaledFont(AppTextSizes.label),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
