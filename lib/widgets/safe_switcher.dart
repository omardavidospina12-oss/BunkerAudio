import 'package:material_ui/material_ui.dart';

/// [AnimatedSwitcher] que nunca repite claves.
///
/// AnimatedSwitcher deja el hijo anterior desvaneciéndose mientras entra el nuevo. Si el
/// contenido vuelve a uno que todavía se está yendo (A → B → A rápido: cambiar de canción
/// muy seguido, doble toque en Me gusta, adelantar y volver en el karaoke), quedan dos hijos
/// con la misma clave: Flutter lo marca como error y el árbol de widgets queda roto, y más
/// tarde sale la pantalla roja "'_dependents.isEmpty' is not true" al cerrar cualquier cosa.
///
/// Aquí cada cambio de hijo (distinto tipo o clave) recibe un número nuevo como clave.
class SafeSwitcher extends StatefulWidget {
  const SafeSwitcher({
    super.key,
    required this.duration,
    required this.child,
    this.switchInCurve = Curves.linear,
    this.switchOutCurve = Curves.linear,
    this.transitionBuilder = AnimatedSwitcher.defaultTransitionBuilder,
    this.layoutBuilder = AnimatedSwitcher.defaultLayoutBuilder,
  });

  final Duration duration;
  final Widget child;
  final Curve switchInCurve;
  final Curve switchOutCurve;
  final AnimatedSwitcherTransitionBuilder transitionBuilder;
  final AnimatedSwitcherLayoutBuilder layoutBuilder;

  @override
  State<SafeSwitcher> createState() => _SafeSwitcherState();
}

class _SafeSwitcherState extends State<SafeSwitcher> {
  int _generation = 0;

  @override
  void didUpdateWidget(covariant SafeSwitcher old) {
    super.didUpdateWidget(old);
    if (!Widget.canUpdate(old.child, widget.child)) _generation++;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: widget.duration,
        switchInCurve: widget.switchInCurve,
        switchOutCurve: widget.switchOutCurve,
        transitionBuilder: widget.transitionBuilder,
        layoutBuilder: widget.layoutBuilder,
        child: KeyedSubtree(key: ValueKey<int>(_generation), child: widget.child),
      );
}
