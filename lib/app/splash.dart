import 'package:material_ui/material_ui.dart';

import '../widgets/app_logo.dart';
import 'theme.dart';

/// Pantalla de inicio mientras carga la app: el logo en el mismo tamaño y lugar que la
/// pantalla de inicio de Android (cuadro redondeado de 192 dp en el centro: 2/3 del lienzo
/// de 288 dp de res/drawable/splash_icon.xml) y un círculo de carga debajo.
class SplashApp extends StatelessWidget {
  const SplashApp({super.key});

  static const logoSize = 192.0;

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: AppColors.bg,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(child: AppLogo(size: logoSize)),
              // Debajo del logo (el Padding mueve el centro la mitad de su alto).
              Center(
                child: Padding(
                  padding: EdgeInsets.only(top: (logoSize / 2 + 56) * 2),
                  child: SizedBox.square(
                    dimension: 30,
                    child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
