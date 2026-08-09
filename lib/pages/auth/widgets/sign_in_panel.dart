import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:jio_leh/pages/profile/community_guidelines_page.dart';
import 'package:jio_leh/theme.dart';
import 'package:jio_leh/widgets/app_primary_button.dart';

class SignInPanel extends StatelessWidget {
  const SignInPanel({
    super.key,
    required this.isGoogleSigningIn,
    required this.isAppleSigningIn,
    required this.onGooglePressed,
    this.onApplePressed,
  });

  final bool isGoogleSigningIn;
  final bool isAppleSigningIn;
  final VoidCallback? onGooglePressed;
  final VoidCallback? onApplePressed;

  @override
  Widget build(BuildContext context) {
    final headingSize = context.scaledFont(AppTextSizes.caption);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 25, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 30,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              "Sign in to explore your friends' favourite spots",
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.authBodyText,
                fontSize: headingSize,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onApplePressed != null) ...[
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Continue with Apple',
              onPressed: onApplePressed,
              icon: Icons.apple,
              isLoading: isAppleSigningIn,
              backgroundColor: AppColors.darkButton,
              liftColor: Colors.black,
            ),
          ],
          if (onGooglePressed != null) ...[
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Continue with Google',
              onPressed: onGooglePressed,
              leading: const _GoogleLogoDisc(),
              isLoading: isGoogleSigningIn,
              backgroundColor: AppColors.darkButton,
              liftColor: Colors.black,
            ),
          ],
          const SizedBox(height: 16),
          const _TermsText(),
        ],
      ),
    );
  }
}

class _TermsText extends StatefulWidget {
  const _TermsText();

  @override
  State<_TermsText> createState() => _TermsTextState();
}

class _TermsTextState extends State<_TermsText> {
  late final TapGestureRecognizer _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => launchUrl(
      Uri.parse('https://jio-leh-website.vercel.app/privacy'),
      mode: LaunchMode.inAppBrowserView,
    );

  // Signing in is where the user agrees to the zero-tolerance rule on
  // objectionable content, so the guidelines have to be readable from here.
  late final TapGestureRecognizer _guidelinesRecognizer = TapGestureRecognizer()
    ..onTap = () {
      if (!mounted) return;
      Navigator.of(context).push(CommunityGuidelinesPage.route());
    };

  @override
  void dispose() {
    _privacyRecognizer.dispose();
    _guidelinesRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termsSize = context.scaledFont(AppTextSizes.caption);

    return Text.rich(
      TextSpan(
        text: "By continuing you agree to our ",
        style: TextStyle(
          color: AppColors.authBodyText,
          fontSize: termsSize,
          fontWeight: FontWeight.w500,
        ),
        children: [
          TextSpan(
            text: "Terms & Privacy",
            style: TextStyle(
              color: AppColors.authBodyText,
              fontSize: termsSize,
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
            ),
            recognizer: _privacyRecognizer,
          ),
          const TextSpan(text: " and "),
          TextSpan(
            text: "Community Guidelines",
            style: TextStyle(
              color: AppColors.authBodyText,
              fontSize: termsSize,
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
            ),
            recognizer: _guidelinesRecognizer,
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _GoogleLogoDisc extends StatelessWidget {
  const _GoogleLogoDisc();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Image(
        image: AssetImage('assets/google_logo.png'),
        width: 14,
        height: 14,
      ),
    );
  }
}
