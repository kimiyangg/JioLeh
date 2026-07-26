import 'package:flutter/material.dart';
 
// The colors used in the app, organized by theme and purpose.
// All colors used in the app should be defined here for consistency and easy maintenance.

class AppColors {
  static const lightBackground = Color(0xfff6e7da);
  static const darkBackground = Color(0xFF1A1212);

  // White surface for raised sections: field boxes, the nav bar pill, cards.
  static const lightSection = Color(0xFFFFFFFF);

  static const lightWidgetBackground = Color(0xFF3E9F6B);
  static const darkWidgetBackground = Color(0xFFE7D5B2);

  static const lightText = Color(0xFF26201E);
  static const darkText = Color(0xFFEDF2E6);

  static const lightWidgetText = Color(0xFF16271B);
  static const darkWidgetText = Color(0xFFFFFFFF);

  static const lightSubtitle = Color(0xFF897568);

  static const disabledButton = Color(0xFF4B443B);

  // Near-black face of the dark buttons (Google sign-in, etc.).
  static const darkButton = Color(0xFF211D18);

  // Destructive action button (e.g. delete account): face + darker shadow.
  static const danger = Color(0xFFD84B3A);
  static const dangerShadow = Color(0xFF9E2F24);

  // Muted greys for secondary text on the auth screens.
  static const taglineText = Color(0xFF776F65);
  static const authBodyText = Color(0xFF7A736A);

  // Fog-of-map overlay fill for unexplored area.
  static const fogFill = Color(0xFF2A2A35);

  // Tinted mint surface for the place preview box on jio cards.
  static const mintSection = Color(0xFFD9EDDC);

  static const sentimentPositive = Color(0xFF2E7D32);
  static const sentimentNegative = Color(0xFFC62828);
  static const sentimentMixed = Color(0xFF616161);

  static const star = Color(0xFFFFC107);
}

class LogoColors {
  static const peachLogo = Color(0xFFEEDACA);
  static const forestLogo = Color(0xFF0B3D2E);
}

class AppRadii {
  static const elements = 16.0;
}

class AppOpacity {
  static const disabled = 0.4;
}

class AppShadows {
  static const field = [
    BoxShadow(color: Color(0x0F1E1B16), blurRadius: 24, offset: Offset(0, 8)),
  ];
}

// Standard height for a single-line input field box.
class AppFieldHeights {
  static const single = 55.0;

  // Taller box used for the profile photo picker.
  static const photo = 150.0;
}

// Height of the main call-to-action buttons.
class AppButtonHeights {
  static const primary = 54.0;
  // Shorter height for secondary / paired actions (e.g. Edit + Share).
  static const compact = 44.0;
}

// Bottom navigation bar dimensions.
class AppNavBar {
  static const height = 64.0;
  static const iconSize = 24.0;
  static const labelSize = 11.0;
  static const gap = 4.0; // icon → label spacing

  // The raised center "+" action button.
  static const addButtonSize = 65.0;
  static const addButtonRadius = 20.0;
  static const addButtonGap = 12.0; // breathing room either side of the "+"

  // The floating pill: inset from the screen edges + rounded + shadow.
  static const margin = 16.0; // gap to screen edges
  static const radius = 20.0; // pill corner radius
  static const elevation = 8.0; // drop shadow
}

// Pill-style segmented selector ([AppSelectionBar]) dimensions. Named AppSelBar
// so it doesn't clash with the widget class — the same way AppNavBar pairs with
// the AppBottomNav widget.
class AppSelBar {
  static const segmentPadH = 18.0; // bubble horizontal padding
  static const segmentPadV = 9.0; // bubble vertical padding
  static const segmentGap = 8.0; // gap between bubbles
  static const segmentRadius = 24.0;
  static const labelGap = 6.0; // label → badge spacing
  static const labelSize = 14.0;
  static const badgePad = 5.0;
  static const badgeMinSize = 20.0;
  static const badgeTextSize = 11.0;
  static const animation = Duration(milliseconds: 200);
}

// The text sizes used in the app, defined as constants for consistency and easy maintenance.
class AppTextSizes {
  static const heading = 28.0; // page titles (AppPageHeader)
  static const onboardingHeading = 26.0;
  static const subtitle = 18.0;
  static const body = 16.0;
  static const textFieldHint = 16.0;
  static const label = 13.0;
  static const button = 17.0;
  static const secButton = 15.0;
  static const caption = 12.0;
}

// The static mini-map preview used to show a chosen location.
class AppMapSnip {
  static const height = 150.0;
  static const zoom = 16.0;
  static const cityZoom = 10.0; // zoomed-out view for the unselected placeholder state
  static const emojiSize = 32.0;
}

// The friend avatar chips used in the OpenJio friend selector.
class AppFriendChip {
  static const avatarRadius = 24.0;
  static const badgeSize = 18.0;
  static const badgeIconSize = 12.0;
  static const chipWidth = 56.0;
  static const spacing = 12.0;
  static const nameGap = 4.0;
}

// The shared place details bottom sheet.
class AppPlaceSheet {
  static const initialExtent = 0.6;
  static const minExtent = 0.4;
  static const maxExtent = 0.95;
  static const handleWidth = 40.0;
  static const handleHeight = 4.0;
  static const photoStripHeight = 180.0;
  static const leadPhotoWidth = 240.0;
  static const photoWidth = 140.0;
  static const photoGap = 8.0;
  static const reviewThumb = 90.0;
}


// Extension on BuildContext to provide responsive text scaling based on screen width.
extension ResponsiveText on BuildContext {
  double scaledFont(double base) {
    final width = MediaQuery.sizeOf(this).width;
    return (width / 390 * base).clamp(base * 0.85, base * 1.15);
  }
}