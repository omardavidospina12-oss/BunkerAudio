import 'package:material_ui/material_ui.dart';

/// Hoja inferior de la app. Siempre:
/// - se abre en el navegador raíz, por encima del mini reproductor y de la barra inferior
///   (si se abre dentro de una pestaña, ellos la tapan y no se puede tocar);
/// - usa la altura disponible y se desplaza si no cabe (letra grande, celular acostado);
/// - sube con el teclado.
///
/// [scroll] = false para las hojas que ya tienen su propia lista desplazable
/// (DraggableScrollableSheet, ListView, SingleChildScrollView).
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool scroll = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final child = builder(ctx);
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: scroll ? SingleChildScrollView(child: child) : child,
        );
      },
    );
