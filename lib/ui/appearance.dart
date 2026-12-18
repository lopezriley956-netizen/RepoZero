import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const accent = Color(0xFFA8C3A0);
const onAccent = Color(0xFF1D1D1F);
final lightTheme = _theme(Brightness.light);
final darkTheme = _theme(Brightness.dark);

ThemeData _theme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final page = dark ? const Color(0xFF101210) : const Color(0xFFFAFAF8);
  final ink = dark ? const Color(0xFFF6F7F3) : onAccent;
  final muted = dark ? const Color(0xFFB6BEB5) : const Color(0xFF555D56);
  final colors = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    primary: dark ? const Color(0xFFB9D9AD) : const Color(0xFF466B40),
    onPrimary: dark ? const Color(0xFF182A18) : Colors.white,
    primaryContainer: dark ? const Color(0xFF2D412C) : const Color(0xFFE4EDDF),
    onPrimaryContainer: ink,
    surface: dark ? const Color(0xFF1C1F1D) : Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: dark ? const Color(0xFF899487) : const Color(0xFF798376),
    outlineVariant: dark ? const Color(0xFF373C37) : const Color(0xFFDFE3DC),
    error: dark ? const Color(0xFFFFB4AA) : const Color(0xFFA82F29),
  );
  final base = ThemeData(colorScheme: colors, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: page,
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(
          headlineLarge: TextStyle(
            fontSize: 32,
            height: 1.28,
            fontWeight: FontWeight.w700,
            letterSpacing: -.8,
            color: ink,
          ),
          titleLarge: TextStyle(
            fontSize: 24,
            height: 1.28,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          titleMedium: TextStyle(
            fontSize: 18,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          bodyMedium: TextStyle(fontSize: 16, height: 1.45, color: ink),
          bodySmall: TextStyle(fontSize: 14, height: 1.45, color: muted),
        ),
    dividerColor: colors.outlineVariant,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        backgroundColor: accent,
        foregroundColor: onAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: colors.surface,
      elevation: 0,
      indicatorColor: colors.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? colors.primary : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected) ? colors.primary : muted,
        ),
      ),
    ),
  );
}

class BrandScreen extends StatelessWidget {
  const BrandScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overlay = theme.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        key: const Key('launch-screen'),
        color: theme.scaffoldBackgroundColor,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/brand/purerep-brand.png',
                    width: 88,
                    height: 88,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 16),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'PureRep',
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
  });

  final Widget child;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Material(
      color: selected ? c.primaryContainer : c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: selected ? c.primary : c.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: onTap == null ? child : InkWell(onTap: onTap, child: child),
    );
  }
}

class Equipment extends StatelessWidget {
  const Equipment(this.name, {super.key, this.width = 96});
  final String name;
  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/equipment/$name.png',
    width: width,
    height: width * .7,
    excludeFromSemantics: true,
  );
}
