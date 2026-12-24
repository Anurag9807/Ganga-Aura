import 'dart:async';
// Web admin panel: flutter run -d chrome -t lib/main_admin.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(), builder: smallText,
      home: const Gate(admin: true, home: Dashboard())));
}

String day(Timestamp t) { final d = t.toDate(); return '${d.day}/${d.month}/${d.year}'; }

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int tab = 0;
  String filter = 'all';
  StreamSubscription? sub;
  static const tabs = [('Overview', Icons.dashboard, 'bookings'), ('Bookings', Icons.bed, 'bookings'),
    ('Orders', Icons.restaurant, 'requests'), ('Guests', Icons.people, 'users'), ('Reviews', Icons.star, 'reviews')];
  @override
  void initState() {
    super.initState();
    var first = true;
    sub = db.collection('bookings').snapshots().listen((s) {
      if (!first && s.docChanges.any((c) => c.type == DocumentChangeType.added)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New booking received')));
      }
      first = false;
    }, onError: (_) {});
  }
  @override
  void dispose() { sub?.cancel(); super.dispose(); }

  Widget stat(String label, String value, IconData icon) => SizedBox(width: 210, child: Card(color: river,
      child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: marigold),
        Text(value, style: const TextStyle(fontSize: 30, color: marigold)),
        Text(label),
      ])))));

  Widget row(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final col = tabs[tab].$3;
    if (col == 'users') {
      return Card(child: ListTile(leading: avatar(m['photo'] ?? '', 24), title: Text('${m['Full name']}  ${m['Mobile number']}'),
          subtitle: Text('${m['email']}, ${m['City']}\nFood: ${m['Food preference']}, Emergency: ${m['Emergency contact']}')));
    }
    if (col == 'reviews') {
      return Card(child: ListTile(title: Text('${m['name']}  ${'★' * (m['stars'] as int)}'), subtitle: Text(m['text']),
          trailing: IconButton(tooltip: 'Delete review', icon: const Icon(Icons.delete), onPressed: () => d.reference.delete())));
    }
    final what = col == 'bookings' ? '${m['room']}, ${day(m['checkIn'])} to ${day(m['checkOut'])}, ₹${m['total']}' : '${m['item']}, ₹${m['price']}';
    return Card(child: FutureBuilder(
        future: db.collection('users').doc(m['uid']).get(),
        builder: (context, u) {
          final g = u.data?.data() ?? {};
          return ListTile(leading: avatar(g['photo'] ?? '', 24), title: Text(what),
              subtitle: Text('${g['Full name'] ?? ''}  ${g['Mobile number'] ?? ''}\n${m['email']}\nStatus: ${m['status']}'),
              trailing: Wrap(children: [
                if (col == 'bookings')
                  IconButton(tooltip: 'Change dates', icon: const Icon(Icons.edit_calendar), onPressed: () async {
                    final price = (m['total'] / m['nights']).round() as int;
                    final stay = await pickStay(context, price, m['checkIn'].toDate(), m['nights']);
                    if (stay == null) return;
                    final (start, nights) = stay;
                    await d.reference.update({'checkIn': Timestamp.fromDate(start),
                      'checkOut': Timestamp.fromDate(DateUtils.addDaysToDate(start, nights)),
                      'nights': nights, 'total': price * nights});
                  }),
                IconButton(tooltip: 'Confirm', icon: const Icon(Icons.check_circle, color: aqua),
                    onPressed: () => d.reference.update({'status': 'confirmed'})),
                IconButton(tooltip: 'Cancel', icon: const Icon(Icons.cancel, color: Colors.redAccent),
                    onPressed: () => d.reference.update({'status': 'cancelled'})),
              ]));
        }));
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        NavigationRail(
          backgroundColor: Colors.white,
          elevation: 4,
          leading: const Padding(padding: EdgeInsets.all(12), child: Column(children: [Logo(size: 64), Text('Sarthi', style: TextStyle(fontWeight: FontWeight.w800))])),
          selectedIndex: tab,
          labelType: NavigationRailLabelType.all,
          onDestinationSelected: (i) => setState(() { tab = i; filter = 'all'; }),
          trailing: IconButton(tooltip: 'Sign out', onPressed: auth.signOut, icon: const Icon(Icons.logout)),
          destinations: [for (final t in tabs) NavigationRailDestination(icon: Icon(t.$2), label: Text(t.$1))],
        ),
        Expanded(child: StreamBuilder(
          key: ValueKey(tabs[tab].$3),
          stream: db.collection(tabs[tab].$3).snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('Could not load: ${s.error}'));
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            final done = tab == 0 ? docs.where((d) => d['status'] == 'confirmed').toList() : <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            final revenue = done.fold<num>(0, (a, d) => a + d['total']);
            final shown = filter == 'all' ? docs : docs.where((d) => d['status'] == filter).toList();
            return ListView(padding: const EdgeInsets.all(24), children: [
              Text(tabs[tab].$1, style: const TextStyle(fontSize: 30)),
              const SizedBox(height: 16),
              if (tab == 0) ...[
                Wrap(spacing: 12, runSpacing: 12, children: [
                  stat('Total bookings', '${docs.length}', Icons.event),
                  stat('Waiting for you', '${docs.where((d) => d['status'] == 'pending').length}', Icons.hourglass_top),
                  stat('Confirmed revenue', '₹$revenue', Icons.currency_rupee),
                ]),
                const SizedBox(height: 24),
                const Text('Revenue by room', style: TextStyle(fontSize: 20)),
                for (final room in rooms.keys)
                  Builder(builder: (_) {
                    final sum = done.where((d) => d['room'] == room).fold<num>(0, (a, d) => a + d['total']);
                    return ListTile(title: Text('$room: ₹$sum'),
                        subtitle: LinearProgressIndicator(minHeight: 10, value: revenue == 0 ? 0 : sum / revenue));
                  }),
              ] else ...[
                if (tab < 3) Wrap(spacing: 8, children: [
                  for (final f in ['all', 'pending', 'confirmed', 'cancelled'])
                    ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f)),
                ]),
                const SizedBox(height: 12),
                if (shown.isEmpty) const Text('Nothing to show yet.'),
                for (final d in shown) row(d),
              ],
            ]);
          },
        )),
      ]);
}
