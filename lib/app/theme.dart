import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/pixel_text.dart';

ThemeData buildTheme() {
  final bg = pc(P.navy);
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    canvasColor: bg,
    fontFamily: kPixelFont,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    colorScheme: ColorScheme.dark(surface: bg, primary: pc(P.blue), secondary: pc(P.yellow), onSurface: pc(P.white)),
    textTheme: TextTheme(bodyMedium: pixelStyle()),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: _NoTransition(), TargetPlatform.iOS: _NoTransition()},
    ),
  );
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
