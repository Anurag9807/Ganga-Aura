import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const river = Color(0xFF062B2B), aqua = Color(0xFF0E7C73), marigold = Color(0xFFFFB23F);
const rooms = {'Ganga View Suite': 4500, 'Deluxe Balcony Room': 3000, 'Yogi Standard Room': 1800};
final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;

const mist = Color(0xFFF2F8F7);

ThemeData appTheme() {
  final base = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: aqua, primary: aqua, surface: mist));
  return base.copyWith(
      scaffoldBackgroundColor: mist,
      appBarTheme: const AppBarTheme(backgroundColor: river, foregroundColor: Colors.white),
      cardTheme: CardThemeData(color: Colors.white, elevation: 3, shadowColor: river.withValues(alpha: .18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
          backgroundColor: marigold, foregroundColor: river, padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16))));
}

class RiverBg extends StatelessWidget {
  const RiverBg({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFD5EFEA), mist])),
      child: SafeArea(child: child));
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(color: Colors.white.withValues(alpha: .84),
              child: Padding(padding: const EdgeInsets.all(22), child: child))));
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
                      Logo(size: 120),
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
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        Image.asset('assets/art/hero.png', fit: BoxFit.cover),
        SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Tilt(child: Glass(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Logo(size: 84),
              const SizedBox(height: 10),
              Text(widget.admin ? 'Sarthi sign in' : isNew ? 'Create account' : 'Welcome back',
                  style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 16),
              TextField(controller: email, keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 12),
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
        ))),
      ]);
}

/// Smiling sun over the Ganga.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _Smile());
}

class _Smile extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final line = Paint()..color = river..style = PaintingStyle.stroke..strokeWidth = w * .06..strokeCap = StrokeCap.round;
    c.drawCircle(Offset(w / 2, w / 2), w / 2, Paint()..color = marigold);
    for (final x in [.34, .66]) {
      c.drawArc(Rect.fromCircle(center: Offset(w * x, w * .4), radius: w * .08), pi, pi, false, line);
    }
    c.drawArc(Rect.fromLTWH(w * .27, w * .3, w * .46, w * .42), .25, pi - .5, false, line);
    c.drawPath(Path()..moveTo(w * .14, w * .82)..quadraticBezierTo(w * .32, w * .72, w * .5, w * .82)
      ..quadraticBezierTo(w * .68, w * .92, w * .86, w * .82), line..color = Colors.white);
  }
  @override
  bool shouldRepaint(_Smile old) => false;
}

String shortDate(DateTime d) => '${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]}';

Widget avatar(String photo, double r) => CircleAvatar(radius: r, backgroundColor: marigold,
    backgroundImage: photo.isEmpty ? null : MemoryImage(base64Decode(photo)),
    child: photo.isEmpty ? Icon(Icons.person, size: r, color: river) : null);

Widget smallText(BuildContext c, Widget? child) =>
    MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(.9)), child: child!);

/// Bottom sheet: swipe to choose check-in, then nights.
Future<(DateTime, int)?> pickStay(BuildContext context, int price, [DateTime? from, int nights = 1]) {
  final today = DateUtils.dateOnly(DateTime.now());
  var start = from == null || from.isBefore(today) ? today : DateUtils.dateOnly(from);
  return showModalBottomSheet<(DateTime, int)>(context: context, showDragHandle: true, isScrollControlled: true,
    builder: (_) => StatefulBuilder(builder: (context, set) => SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Check-in date', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        SizedBox(height: 84, child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: 180, itemBuilder: (_, i) {
          final d = DateUtils.addDaysToDate(today, i);
          final on = DateUtils.isSameDay(d, start);
          return GestureDetector(onTap: () => set(() => start = d), child: AnimatedContainer(
              duration: const Duration(milliseconds: 250), width: 62, margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: on ? river : Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Text(shortDate(d).replaceFirst(' ', '\n'), textAlign: TextAlign.center,
                  style: TextStyle(color: on ? marigold : river, fontWeight: FontWeight.w700))));
        })),
        Row(children: [
          const Expanded(child: Text('Nights')),
          IconButton.filledTonal(onPressed: nights > 1 ? () => set(() => nights--) : null, icon: const Icon(Icons.remove)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('$nights')),
          IconButton.filledTonal(onPressed: nights < 30 ? () => set(() => nights++) : null, icon: const Icon(Icons.add)),
        ]),
        Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(
            'Check-out ${shortDate(DateUtils.addDaysToDate(start, nights))}. Total ₹${price * nights}')),
        FilledButton(onPressed: () => Navigator.pop(context, (start, nights)), child: const Text('Confirm dates')),
      ]),
    ))));
}
