import 'package:flutter/material.dart';

class AppColors {
  static const cream = Color(0xFFFBF6EC);
  static const cream2 = Color(0xFFF4ECDC);
  static const ink = Color(0xFF17302D);
  static const muted = Color(0xFF6F7F7B);
  static const line = Color(0xFFECE4D3);
  static const teal = Color(0xFF0F8B7F);
  static const tealDark = Color(0xFF0A6B62);
  static const tealSoft = Color(0xFFDFF3EF);
  static const amber = Color(0xFFFFB627);
  static const orange = Color(0xFFFF8A3D);
  static const amberSoft = Color(0xFFFFF1D4);
  static const red = Color(0xFFD9534F);
}

const softShadow = [
  BoxShadow(color: Color(0x0F2A3C34), blurRadius: 10, offset: Offset(0, 3)),
];

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: AppColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      surface: AppColors.cream,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}

/// White rounded card used across the app.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
        boxShadow: softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

/// The amber microphone button. Turns red and shows a stop icon while listening.
class MicButton extends StatelessWidget {
  const MicButton({super.key, required this.onTap, this.size = 108, this.listening = false, this.enabled = true});
  final VoidCallback onTap;
  final double size;
  final bool listening;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = listening
        ? const [Color(0xFFFF7A59), Color(0xFFE8452F)]
        : const [AppColors.amber, AppColors.orange];
    return Semantics(
      button: true,
      label: listening ? 'Stop and send' : 'Start speaking',
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: GestureDetector(
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
              boxShadow: [
                BoxShadow(color: colors.last.withValues(alpha: 0.42), blurRadius: 28, offset: const Offset(0, 12)),
              ],
            ),
            child: Icon(listening ? Icons.stop_rounded : Icons.mic_none_rounded, color: Colors.white, size: size * 0.42),
          ),
        ),
      ),
    );
  }
}
