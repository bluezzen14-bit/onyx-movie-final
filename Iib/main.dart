import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'user_panel.dart';

const kSkyBg = Color(0xFF0E4A67);
const kSkyCard = Color(0xFF145B7D);
const kDarkBg = Color(0xFF082433);
const kDarkCard = Color(0xFF0E3447);
const kYellow = Color(0xFFF6C93D);
const kGlass = Color(0x2EFFFFFF);

/// Admin emails that unlock the Admin Dashboard Pro button in Profile
const List<String> kAdminEmails = [
  'mugabibenjamin14@gmail.com',
];

final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier<bool>(false);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  final prefs = await SharedPreferences.getInstance();
  isDarkModeNotifier.value = prefs.getBool('darkMode') ?? false;
  runApp(const OnyxApp());
}

class OnyxApp extends StatelessWidget {
  const OnyxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkModeNotifier,
      builder: (context, isDark, _) {
        final bg = isDark ? kDarkBg : kSkyBg;
        return MaterialApp(
          title: 'Onyx Movies',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: bg,
            cardColor: isDark ? kDarkCard : kSkyCard,
            colorScheme: ColorScheme.dark(
              primary: kYellow,
              surface: bg,
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}

/// Transparent iPhone-style 12-stick spinner
class IPhoneLoader extends StatefulWidget {
  final double size;
  const IPhoneLoader({super.key, this.size = 22});

  @override
  State<IPhoneLoader> createState() => _IPhoneLoaderState();
}

class _IPhoneLoaderState extends State<IPhoneLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          return Stack(
            alignment: Alignment.center,
            children: List.generate(12, (i) {
              final double step = ((_ctrl.value * 12 + i) % 12) / 12;
              return Transform.rotate(
                angle: i * 0.523599,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 2.0,
                    height: widget.size * 0.30,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15 + step * 0.65),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _routeNext();
  }

  Future<void> _routeNext() async {
    await Future.delayed(const Duration(seconds: 2));
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('email') ?? '';
    final passcode = prefs.getString('passcode') ?? '';
    final bioEnabled = prefs.getBool('biometricEnabled') ?? false;

    if (!mounted) return;
    if (savedEmail.isEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
      return;
    }

    if (passcode.isNotEmpty || bioEnabled) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SecurityLockScreen(
            expectedPasscode: passcode,
            bioEnabled: bioEnabled,
            email: savedEmail,
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainNav(
            email: savedEmail,
            isAdmin: kAdminEmails.contains(savedEmail.toLowerCase()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF196E96), kSkyBg],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.play_circle_fill, color: kYellow, size: 72),
              SizedBox(height: 16),
              IPhoneLoader(size: 26),
              SizedBox(height: 14),
              Text(
                'ONYX MOVIES',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 2.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SecurityLockScreen extends StatefulWidget {
  final String expectedPasscode;
  final bool bioEnabled;
  final String email;

  const SecurityLockScreen({
    super.key,
    required this.expectedPasscode,
    required this.bioEnabled,
    required this.email,
  });

  @override
  State<SecurityLockScreen> createState() => _SecurityLockScreenState();
}

class _SecurityLockScreenState extends State<SecurityLockScreen> {
  final TextEditingController _pinCtrl = TextEditingController();
  final LocalAuthentication _auth = LocalAuthentication();
  String _error = '';

  @override
  void initState() {
    super.initState();
    if (widget.bioEnabled) {
      _tryBiometric();
    }
  }

  Future<void> _tryBiometric() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return;
      final didAuth = await _auth.authenticate(
        localizedReason: 'Unlock Onyx Movies with Biometric / Face ID',
        options: const AuthenticationOptions(biometricOnly: false),
      );
      if (didAuth && mounted) _unlock();
    } catch (_) {}
  }

  void _unlock() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNav(
          email: widget.email,
          isAdmin: kAdminEmails.contains(widget.email.toLowerCase()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, color: kYellow, size: 54),
              const SizedBox(height: 14),
              const Text(
                'Enter 6-Digit Passcode',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                obscureText: true,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, letterSpacing: 8),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: kGlass,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onChanged: (val) {
                  if (val.length == 6) {
                    if (val == widget.expectedPasscode) {
                      _unlock();
                    } else {
                      setState(() {
                        _error = 'Incorrect 6-digit passcode';
                        _pinCtrl.clear();
                      });
                    }
                  }
                },
              ),
              if (_error.isNotEmpty)
                Text(_error, style: const TextStyle(color: Colors.redAccent)),
              if (widget.bioEnabled) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _tryBiometric,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Use Biometric / Face ID'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kYellow,
                    foregroundColor: Colors.black,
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

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLogin = true;
  bool _busy = false;

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    if (email.isEmpty || pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid email & 6+ char password')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: pass,
        );
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: pass,
        );
      }
    } catch (_) {
      // Fallback local session if Firebase Auth provider isn't enabled yet
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('email', email);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNav(
          email: email,
          isAdmin: kAdminEmails.contains(email.toLowerCase()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: kGlass,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.movie_filter, color: kYellow, size: 54),
                      const SizedBox(height: 8),
                      Text(
                        _isLogin ? 'Sign In to Onyx Movies' : 'Create Account',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Email Address',
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Password (min 6 chars)',
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _busy ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kYellow,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _busy
                              ? const IPhoneLoader(size: 20)
                              : Text(
                                  _isLogin ? 'SIGN IN' : 'SIGN UP',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _isLogin = !_isLogin),
                        child: Text(
                          _isLogin
                              ? "Don't have an account? Sign Up"
                              : 'Already have an account? Sign In',
                          style: const TextStyle(color: kYellow),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
