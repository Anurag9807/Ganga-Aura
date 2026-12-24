import 'dart:math';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const river = Color(0xFF062B2B), aqua = Color(0xFF7FE3D2), marigold = Color(0xFFFFB23F);
const rooms = {'Ganga View Suite': 4500, 'Deluxe Balcony Room': 3000, 'Yogi Standard Room': 1800};
final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;

ThemeData appTheme() => ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(seedColor: aqua, brightness: Brightness.dark, primary: marigold),
    scaffoldBackgroundColor: river);

/// Animated Ganga waves behind every screen.
class RiverBg extends StatefulWidget {
  const RiverBg({super.key, required this.child});
  final Widget child;
  @override
  State<RiverBg> createState() => _RiverBgState();
}

class _RiverBgState extends State<RiverBg> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: CustomPaint(painter: _Waves(c))),
        SafeArea(child: widget.child),
      ]);
}

class _Waves extends CustomPainter {
  _Waves(this.t) : super(repaint: t);
  final Animation<double> t;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawCircle(Offset(s.width * .82, s.height * .14), 70, Paint()..color = marigold.withValues(alpha: .8));
    for (var i = 0; i < 4; i++) {
      final base = s.height * (.5 + i * .12);
      final p = Path()..moveTo(0, s.height);
      for (double x = 0; x <= s.width + 8; x += 8) {
        p.lineTo(x, base + sin(x / 90 + t.value * 2 * pi + i) * 18);
      }
      p..lineTo(s.width, s.height)..close();
      canvas.drawPath(p, Paint()..color = aqua.withValues(alpha: .09 + i * .03));
    }
  }
  @override
  bool shouldRepaint(_Waves old) => false;
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: Colors.white.withValues(alpha: .09),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: Colors.white.withValues(alpha: .22))),
            child: Padding(padding: const EdgeInsets.all(20), child: child),
          ),
        ),
      );
}

/// 3D tilt on touch drag or mouse hover.
class Tilt extends StatefulWidget {
  const Tilt({super.key, required this.child});
  final Widget child;
  @override
  State<Tilt> createState() => _TiltState();
}

class _TiltState extends State<Tilt> {
  Offset o = Offset.zero;
  void move(Offset p) {
    final s = context.size!;
    setState(() => o = Offset(p.dx / s.width - .5, p.dy / s.height - .5));
  }
  void reset() => setState(() => o = Offset.zero);
  @override
  Widget build(BuildContext context) => MouseRegion(
        onHover: (e) => move(e.localPosition),
        onExit: (_) => reset(),
        child: GestureDetector(
          onHorizontalDragUpdate: (d) => move(d.localPosition),
          onHorizontalDragEnd: (_) => reset(),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: o),
            duration: const Duration(milliseconds: 200),
            builder: (_, v, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..setEntry(3, 2, .0012)..rotateX(-v.dy * .25)..rotateY(v.dx * .25),
                child: child),
            child: widget.child,
          ),
        ),
      );
}

/// 3D flipping splash, then login or home.
class Gate extends StatefulWidget {
  const Gate({super.key, required this.home, this.admin = false});
  final Widget home;
  final bool admin;
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  bool splash = true;
  late final users = auth.authStateChanges();
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2600), () { if (mounted) setState(() => splash = false); });
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 700),
          child: splash
              ? RiverBg(key: const ValueKey('s'), child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1800),
                    curve: Curves.easeOutBack,
                    builder: (_, v, child) => Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..setEntry(3, 2, .002)..rotateY((1 - v) * pi),
                        child: child),
                    child: const Glass(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.water, size: 72, color: aqua),
                      Text('Ganga Aura', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w300)),
                      Text('Riverside stay, Rishikesh'),
                    ])),
                  )))
              : StreamBuilder<User?>(
                  stream: users,
                  builder: (_, s) => s.data == null ? Login(admin: widget.admin) : widget.home),
        ),
      );
}

class Login extends StatefulWidget {
  const Login({super.key, required this.admin});
  final bool admin;
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController(), pass = TextEditingController();
  bool isNew = false, busy = false;
  String? error;
  Future<void> submit() async {
    setState(() { busy = true; error = null; });
    try {
      final e = email.text.trim();
      isNew
          ? await auth.createUserWithEmailAndPassword(email: e, password: pass.text)
          : await auth.signInWithEmailAndPassword(email: e, password: pass.text);
    } on FirebaseAuthException catch (x) {
      error = x.message;
    }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => RiverBg(
        child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Tilt(child: Glass(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(widget.admin ? 'Admin sign in' : isNew ? 'Create account' : 'Welcome back',
                  style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 16),
              TextField(controller: email, keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email')),
              TextField(controller: pass, obscureText: true, onSubmitted: (_) => submit(),
                  decoration: const InputDecoration(labelText: 'Password')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!)),
              const SizedBox(height: 20),
              FilledButton(onPressed: busy ? null : submit, child: Text(isNew ? 'Create account' : 'Sign in')),
              if (!widget.admin)
                TextButton(onPressed: () => setState(() => isNew = !isNew),
                    child: Text(isNew ? 'I already have an account' : 'New guest? Create account')),
            ]))),
          ),
        )),
      );
}
