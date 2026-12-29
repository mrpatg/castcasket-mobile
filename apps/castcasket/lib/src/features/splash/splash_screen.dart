import 'package:material_ui/material_ui.dart';

import '../../brand.dart';

/// Shown while the saved session is checked. The intro plays over it, so this is
/// only seen when the check takes longer than that. Same background and logo as
/// the native splash and the intro so the hand-off is seamless.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.background,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Centred on its own, so it stays put when the intro hands over.
          Center(
            child: Image.asset(
              Brand.logoAsset,
              width: Brand.splashLogoSize,
              height: Brand.splashLogoSize,
            ),
          ),
          Transform.translate(
            offset: Offset(0, Brand.splashLogoSize / 2 + 32),
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
