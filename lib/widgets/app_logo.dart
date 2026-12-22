import 'package:material_ui/material_ui.dart';

/// El logo en un cuadro sin esquinas redondeadas (lo genera tool/make_icons.py).
const logoAsset = 'assets/logo/logo.png';

/// Logo de BunkerAudio, igual que el ícono de Android.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * .22),
        child: Image.asset(logoAsset, width: size, height: size, fit: BoxFit.cover),
      );
}
