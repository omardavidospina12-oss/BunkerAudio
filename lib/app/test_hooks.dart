import 'package:material_ui/material_ui.dart';

/// Solo para pruebas automáticas (lib/dev): simula letra grande sin tocar los ajustes del
/// celular. En uso normal es null y no cambia nada.
final debugTextScale = ValueNotifier<double?>(null);

/// Aplica [debugTextScale] a toda la app.
Widget applyDebugTextScale(BuildContext context, Widget? child) => ValueListenableBuilder<double?>(
      valueListenable: debugTextScale,
      builder: (context, scale, _) => scale == null
          ? child!
          : MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
    );
