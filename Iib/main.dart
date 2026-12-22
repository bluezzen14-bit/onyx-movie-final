import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'user_panel.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Runs safely if Firebase isn't configured yet
  }
  runApp(const OnyxMoviesApp());
}

class OnyxMoviesApp extends StatelessWidget {
  const OnyxMoviesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Onyx Movies',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF041428),
        primaryColor: const Color(0xFF38BDF8),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          secondary: Color(0xFF0EA5E9),
          surface: Color(0xFF071E38),
        ),
        useMaterial3: true,
      ),
      home: const OnyxSplashGate(),
    );
  }
}

/// Reusable Frosted Sky-Blue Glass Container
class SkyGlassBox extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final double opacity;
  final Color? borderColor;

  const SkyGlassBox({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.padding,
    this.blur = 14,
    this.opacity = 0.14,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF38BDF8).withValues(alpha: opacity + 0.06),
                const Color(0xFF0284C7).withValues(alpha: opacity * 0.7),
              ],
            ),
            border: Border.all(
              color: borderColor ?? const Color(0xFF7DD3FC).withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Reusable Transparent iPhone Stick Spinner Overlay
class IPhoneLoadingOverlay extends StatelessWidget {
  final String? message;
  const IPhoneLoadingOverlay({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF031122).withValues(alpha: 0.45),
      child: Center(
        child: SkyGlassBox(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
          blur: 18,
          opacity: 0.22,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CupertinoActivityIndicator(
                radius: 16,
                color: Colors.white,
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class OnyxSplashGate extends StatefulWidget {
  const OnyxSplashGate({super.key});

  @override
  State<OnyxSplashGate> createState() => _OnyxSplashGateState();
}

class _OnyxSplashGateState extends State<OnyxSplashGate> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const OnyxUserPanel()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A2A4A),
              Color(0xFF051830),
              Color(0xFF030D1C),
            ],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SkyGlassBox(
                    borderRadius: 26,
                    padding: const EdgeInsets.all(20),
                    child: const Icon(
                      Icons.play_circle_fill_rounded,
                      size: 56,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ONYX MOVIES',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.2,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              bottom: 72,
              left: 0,
              right: 0,
              child: Center(
                child: CupertinoActivityIndicator(
                  radius: 15,
                  color: Color(0xFF7DD3FC),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
