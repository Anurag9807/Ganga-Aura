import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'main.dart';
import 'ui.dart';

/// Slide and fade in, one after another.
class FadeIn extends StatelessWidget {
  const FadeIn(this.i, this.child, {super.key});
  final int i;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + i * 90),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 30 * (1 - v)), child: c)),
      child: child);
}

Widget tabbed(String title, Map<String, Widget> tabs) => DefaultTabController(
    length: tabs.length,
    child: Scaffold(
        appBar: AppBar(title: Text(title), bottom: TabBar(
            labelColor: marigold, unselectedLabelColor: Colors.white70, indicatorColor: marigold,
            tabs: [for (final t in tabs.keys) Tab(text: t)])),
        body: TabBarView(children: tabs.values.toList())));

Widget menuList(String meal) => ListView(padding: const EdgeInsets.all(14), children: [
      for (final (i, m) in menus[meal]!.indexed)
        FadeIn(i, Builder(builder: (context) => Card(clipBehavior: Clip.antiAlias, child: InkWell(
            onTap: () => go(context, Detail(m.name, m.info, m.price, img(m.tag, i))),
            child: Row(children: [
              Image.asset(img(m.tag, i), width: 96, height: 96, fit: BoxFit.cover),
              Expanded(child: ListTile(title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${m.info}\n₹${m.price}'))),
              const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.add_circle, color: marigold, size: 30)),
            ]))))),
    ]);

Widget myList(String col, String field) => StreamBuilder(
    stream: db.collection(col).where('uid', isEqualTo: auth.currentUser?.uid).snapshots(),
    builder: (_, s) {
      if (!s.hasData) return Center(child: s.hasError ? Text('${s.error}') : const CircularProgressIndicator());
      if (s.data!.docs.isEmpty) {
        return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Logo(size: 90), SizedBox(height: 12), Text('Nothing booked yet. Explore from Home.')]));
      }
      return ListView(padding: const EdgeInsets.all(14), children: [
        for (final (i, d) in s.data!.docs.indexed)
          FadeIn(i, Card(child: ListTile(
              leading: CircleAvatar(backgroundColor: river, child: Icon(col == 'bookings' ? Icons.bed : Icons.restaurant, color: marigold)),
              title: Text(d[field]),
              subtitle: Text(col == 'bookings' ? '${shortDate(d['checkIn'].toDate())} to ${shortDate(d['checkOut'].toDate())}, ₹${d['total']}' : '₹${d['price']}'),
              trailing: Chip(label: Text(d['status']), side: BorderSide.none,
                  backgroundColor: d['status'] == 'confirmed' ? Colors.green.shade100 : d['status'] == 'cancelled' ? Colors.red.shade100 : Colors.amber.shade100)))),
      ]);
    });

class Profile extends StatefulWidget {
  const Profile({super.key});
  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final fields = {'Full name': Icons.person, 'Mobile number': Icons.phone, 'City': Icons.location_city,
    'Emergency contact': Icons.health_and_safety, 'Food preference': Icons.restaurant};
  late final text = {for (final k in fields.keys) k: TextEditingController()};
  final ref = db.collection('users').doc(auth.currentUser!.uid);
  String photo = '';
  @override
  void initState() {
    super.initState();
    ref.get().then((d) {
      for (final e in text.entries) { e.value.text = '${d.data()?[e.key] ?? ''}'; }
      if (mounted) setState(() => photo = d.data()?['photo'] ?? '');
    });
  }
  Future<void> save([Map<String, String>? extra]) async {
    final msg = ScaffoldMessenger.of(context);
    try {
      await ref.set({for (final e in text.entries) e.key: e.value.text.trim(), 'email': auth.currentUser!.email, ...?extra},
          SetOptions(merge: true));
      msg.showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text('Not saved: $e')));
    }
  }
  Future<void> pick() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 300, maxHeight: 300, imageQuality: 60);
    if (f == null) return;
    final data = base64Encode(await f.readAsBytes());
    if (!mounted) return;
    setState(() => photo = data);
    await save({'photo': data});
  }
  @override
  Widget build(BuildContext context) => page('My profile', [
        Center(child: GestureDetector(onTap: pick, child: Stack(alignment: Alignment.bottomRight, children: [
          avatar(photo, 52),
          const CircleAvatar(radius: 17, backgroundColor: river, child: Icon(Icons.camera_alt, size: 18, color: marigold)),
        ]))),
        Padding(padding: const EdgeInsets.all(10), child: Center(child: Text(auth.currentUser!.email!))),
        for (final (i, e) in fields.entries.indexed)
          FadeIn(i, Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: text[e.key],
              decoration: InputDecoration(labelText: e.key, prefixIcon: Icon(e.value, color: aqua))))),
        FilledButton(onPressed: save, child: const Text('Save profile')),
        TextButton(onPressed: () { Navigator.of(context).popUntil((r) => r.isFirst); auth.signOut(); },
            child: const Text('Sign out')),
      ]);
}
