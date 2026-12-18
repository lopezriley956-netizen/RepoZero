import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(const PureRepApp());

class PureRepApp extends StatelessWidget {
  const PureRepApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'PureRep',
      color: const Color(0xFF466B40),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => const _LaunchScreen(),
    );
  }
}

class _LaunchScreen extends StatelessWidget {
  const _LaunchScreen();

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final background = dark ? const Color(0xFF101210) : const Color(0xFFFAFAF8);
    final ink = dark ? const Color(0xFFF6F7F3) : const Color(0xFF1D1D1F);
    final overlay = dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(statusBarColor: const Color(0x00000000)),
      child: ColoredBox(
        color: background,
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
                      style: TextStyle(
                        inherit: false,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                        color: ink,
                      ),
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
