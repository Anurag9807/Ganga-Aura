// Guest app
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(), home: const Gate(home: Home())));
}

class Home extends StatelessWidget {
  const Home({super.key});

  Future<void> book(BuildContext context, String room, int price) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
        context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)));
    if (range == null || !context.mounted) return;
    final nights = range.duration.inDays;
    final msg = ScaffoldMessenger.of(context);
    if (nights < 1) {
      msg.showSnackBar(const SnackBar(content: Text('Pick a check-out date after check-in')));
      return;
    }
    try {
      await db.collection('bookings').add({
        'uid': auth.currentUser!.uid,
        'email': auth.currentUser!.email,
        'room': room,
        'checkIn': Timestamp.fromDate(range.start),
        'checkOut': Timestamp.fromDate(range.end),
        'nights': nights,
        'total': price * nights,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      msg.showSnackBar(SnackBar(content: Text('Request sent: $nights night(s), ₹${price * nights}')));
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text('Booking failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => RiverBg(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
            const Expanded(child: Text('Stay by the Ganga', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w300))),
            IconButton(tooltip: 'Sign out', onPressed: auth.signOut, icon: const Icon(Icons.logout)),
          ]),
          for (final r in rooms.entries)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Tilt(child: Glass(child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(r.key, style: const TextStyle(fontSize: 20)),
                subtitle: Text('₹${r.value} per night'),
                trailing: FilledButton(onPressed: () => book(context, r.key, r.value), child: const Text('Book')),
              ))),
            ),
          const SizedBox(height: 28),
          const Text('My bookings', style: TextStyle(fontSize: 22)),
          StreamBuilder(
            stream: db.collection('bookings').where('uid', isEqualTo: auth.currentUser?.uid).snapshots(),
            builder: (_, s) {
              if (s.hasError) return Text('Could not load bookings: ${s.error}');
              if (!s.hasData) return const LinearProgressIndicator();
              if (s.data!.docs.isEmpty) return const Text('No bookings yet. Pick a room above.');
              return Column(children: [
                for (final d in s.data!.docs)
                  ListTile(
                    title: Text('${d['room']}, ₹${d['total']}'),
                    subtitle: Text('${d['nights']} night(s), ${d['status']}'),
                  ),
              ]);
            },
          ),
        ]),
      );
}
