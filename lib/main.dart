// Guest app
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'extra.dart';
import 'screens.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(), builder: smallText, home: const Gate(home: Home())));
}


// Illustrations: overwrite a file in assets/art with a real photo to change it.
String img(String k, int n) {
  final name = k.contains('room') ? 'room'
      : RegExp('paratha|poha|fruit|thali|rajma|biryani|dinner|paneer|dal').hasMatch(k) ? 'food'
      : k.contains('rafting') ? 'raft' : k.contains('camp') ? 'camp' : 'hero';
  return 'assets/art/$name.png';
}

Widget photo(String url, {double? h = 180}) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: Image.asset(url, height: h, width: double.infinity, fit: BoxFit.cover));

void go(BuildContext c, Widget w) => Navigator.push(c, PageRouteBuilder(
    pageBuilder: (_, __, ___) => w,
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a,
        child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(a), child: child))));

Widget page(String title, List<Widget> children) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: RiverBg(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(padding: const EdgeInsets.all(16), children: children)))));

Widget card(String title, String sub, String url, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Tilt(child: GestureDetector(onTap: onTap, child: Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      photo(url),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(fontSize: 20)),
      Text(sub),
    ])))));

class Item {
  const Item(this.name, this.price, this.info, this.tag);
  final String name, info, tag;
  final int price;
}

// Sample menu and prices: change to the hotel's real ones.
const menus = {
  'Breakfast': [Item('Aloo paratha thali', 180, 'Paratha, curd and pickle', 'paratha'),
    Item('Poha and chai', 120, 'Light start before yoga', 'poha'), Item('Fruit bowl', 150, 'Seasonal fruit', 'fruit')],
  'Lunch': [Item('Garhwali thali', 320, 'Local pahadi dishes', 'thali'),
    Item('Rajma chawal', 220, 'Slow cooked rajma', 'rajma'), Item('Veg biryani', 260, 'With raita', 'biryani')],
  'Dinner': [Item('Riverside candle dinner', 1200, 'Dinner for two by the Ganga', 'dinner,candle'),
    Item('Paneer tikka platter', 340, 'From the tandoor', 'paneer'), Item('Dal and roti', 200, 'Simple and warm', 'dal')],
  'Activities': [Item('River rafting', 1500, 'Guided rafting session', 'rafting'),
    Item('Morning yoga', 400, 'One hour class', 'yoga'), Item('Ganga aarti visit', 300, 'Evening aarti trip', 'aarti'),
    Item('Camping night', 1800, 'Tent and bonfire', 'camping')],
};

class Menu extends StatelessWidget {
  const Menu(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => page(title, [
        for (final (i, m) in menus[title]!.indexed)
          card(m.name, '₹${m.price}', img(m.tag, i + 1),
              () => go(context, Detail(m.name, m.info, m.price, img(m.tag, i + 1)))),
      ]);
}

/// Detail page for rooms (date booking) and for food or activities (request).
class Detail extends StatelessWidget {
  const Detail(this.name, this.info, this.price, this.url, {super.key, this.room = false});
  final String name, info, url;
  final int price;
  final bool room;
Future<void> book(BuildContext context, String room, int price) async {
    final stay = await pickStay(context, price);
    if (stay == null || !context.mounted) return;
    final (start, nights) = stay;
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
      'checkIn': Timestamp.fromDate(start),
      'checkOut': Timestamp.fromDate(DateUtils.addDaysToDate(start, nights)),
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


  Future<void> order(BuildContext context) async {
    final msg = ScaffoldMessenger.of(context);
    try {
      await db.collection('requests').add({'uid': auth.currentUser!.uid, 'email': auth.currentUser!.email,
        'item': name, 'price': price, 'status': 'pending', 'createdAt': FieldValue.serverTimestamp()});
      msg.showSnackBar(SnackBar(content: Text('Request sent: $name')));
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text('Request failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => page(name, [
        photo(url, h: 280),
        const SizedBox(height: 16),
        Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(info, style: const TextStyle(fontSize: 18)),
          Text(room ? '₹$price per night' : '₹$price', style: const TextStyle(fontSize: 28, color: marigold)),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => room ? book(context, name, price) : order(context),
              child: Text(room ? 'Choose dates and book' : 'Send request')),
        ])),
      ]);
}

class Rooms extends StatelessWidget {
  const Rooms({super.key});
  @override
  Widget build(BuildContext context) => page('Rooms', [
        for (final (i, r) in rooms.entries.indexed)
          card(r.key, '₹${r.value} per night', img('hotel,room', i + 1), () => go(context,
              Detail(r.key, 'Comfortable stay near the Ganga', r.value, img('hotel,room', i + 1), room: true))),
      ]);
}

class Gallery extends StatelessWidget {
  const Gallery({super.key});
  @override
  Widget build(BuildContext context) => page('Gallery', [
        GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10, crossAxisSpacing: 10, children: [
          for (var i = 1; i <= 5; i++)
            GestureDetector(
                onTap: () => go(context, page('Photo', [InteractiveViewer(child: photo('assets/art/${['hero', 'room', 'food', 'raft', 'camp'][i - 1]}.png', h: 420))])),
                child: photo('assets/art/${['hero', 'room', 'food', 'raft', 'camp'][i - 1]}.png')),
        ]),
      ]);
}

class Mine extends StatelessWidget {
  const Mine(this.title, this.col, this.field, {super.key});
  final String title, col, field;
  @override
  Widget build(BuildContext context) => page(title, [
        StreamBuilder(
          stream: db.collection(col).where('uid', isEqualTo: auth.currentUser?.uid).snapshots(),
          builder: (_, s) {
            if (!s.hasData) return Text(s.hasError ? '${s.error}' : 'Loading');
            if (s.data!.docs.isEmpty) return const Text('Nothing here yet. Book from the home screen.');
            return Column(children: [
              for (final d in s.data!.docs)
                Card(child: ListTile(title: Text(d[field]), trailing: Text(d['status']))),
            ]);
          },
        ),
      ]);
}

class Reviews extends StatelessWidget {
  const Reviews({super.key});
  @override
  Widget build(BuildContext context) => page('Guest reviews', [
        FilledButton(onPressed: () => go(context, const WriteReview()), child: const Text('Write a review')),
        StreamBuilder(
          stream: db.collection('reviews').orderBy('createdAt', descending: true).snapshots(),
          builder: (_, s) {
            if (!s.hasData) return Text(s.hasError ? '${s.error}' : 'Loading');
            if (s.data!.docs.isEmpty) return const Text('No reviews yet. Be the first.');
            return Column(children: [
              for (final d in s.data!.docs)
                Card(child: ListTile(title: Text('${d['name']}  ${'★' * (d['stars'] as int)}'), subtitle: Text(d['text']))),
            ]);
          },
        ),
      ]);
}

class WriteReview extends StatefulWidget {
  const WriteReview({super.key});
  @override
  State<WriteReview> createState() => _WriteReviewState();
}

class _WriteReviewState extends State<WriteReview> {
  final name = TextEditingController(), text = TextEditingController();
  int stars = 5;
  Future<void> send() async {
    if (name.text.trim().isEmpty || text.text.trim().isEmpty) return;
    final nav = Navigator.of(context), msg = ScaffoldMessenger.of(context);
    try {
      await db.collection('reviews').add({'uid': auth.currentUser!.uid, 'name': name.text.trim(),
        'text': text.text.trim(), 'stars': stars, 'createdAt': FieldValue.serverTimestamp()});
      nav.pop();
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text('Review not saved: $e')));
    }
  }
  @override
  Widget build(BuildContext context) => page('Write a review', [
        Glass(child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(onPressed: () => setState(() => stars = i),
                  icon: Icon(i <= stars ? Icons.star : Icons.star_border, color: marigold, size: 32)),
          ]),
          TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Your name')),
          TextField(controller: text, maxLength: 500, maxLines: 4, decoration: const InputDecoration(labelText: 'Your stay')),
          FilledButton(onPressed: send, child: const Text('Post review')),
        ])),
      ]);
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
      body: IndexedStack(index: tab, children: [
        const Explore(),
        tabbed('Dining', {for (final m in ['Breakfast', 'Lunch', 'Dinner']) m: menuList(m)}),
        tabbed('My trips', {'Stays': myList('bookings', 'room'), 'Food and activities': myList('requests', 'item')}),
        const Profile(),
      ]),
      bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.restaurant), label: 'Dining'),
            NavigationDestination(icon: Icon(Icons.luggage), label: 'Trips'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ]));
}

class Explore extends StatelessWidget {
  const Explore({super.key});

  Widget heading(String t) => Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Text(t, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: river)));

  Widget slider(List<(String, String, String, Widget)> items) => SizedBox(height: 230, child: ListView(
      scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
        for (final (title, sub, art, screen) in items)
          SizedBox(width: 250, child: Card(clipBehavior: Clip.antiAlias, child: InkWell(
              onTap: () => go(_context!, screen),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: Image.asset(art, fit: BoxFit.cover)),
                ListTile(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(sub)),
              ])))),
      ]));

  static BuildContext? _context;

  @override
  Widget build(BuildContext context) {
    _context = context;
    return ListView(padding: const EdgeInsets.only(bottom: 30), children: [
      SizedBox(height: 320, child: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/art/hero.png', fit: BoxFit.cover),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter,
            end: Alignment.bottomCenter, colors: [Colors.black45, Colors.transparent, Color(0xE608383A)]))),
        const SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Logo(size: 52), Spacer(), IconTheme(data: IconThemeData(color: Colors.white), child: AlertBell())]),
          Spacer(),
          Text('Ganga Aura', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white)),
          Text('Your riverside stay in Rishikesh', style: TextStyle(color: Colors.white)),
        ]))),
      ])),
      SizedBox(height: 100, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(14, 16, 14, 0), children: [
        for (final (label, icon, screen) in <(String, IconData, Widget)>[
          ('Rooms', Icons.bed, const Rooms()), ('Activities', Icons.kayaking, const Menu('Activities')),
          ('Gallery', Icons.photo_library, const Gallery()), ('Reviews', Icons.star, const Reviews()),
          ('Kumbh', Icons.temple_hindu, const Kumbh())])
          SizedBox(width: 82, child: InkWell(onTap: () => go(context, screen), child: Column(children: [
            CircleAvatar(radius: 28, backgroundColor: river, child: Icon(icon, color: marigold)),
            const SizedBox(height: 6), Text(label, style: const TextStyle(fontSize: 12)),
          ]))),
      ])),
      heading('Choose your room'),
      slider([for (final r in rooms.entries) (r.key, '₹${r.value} per night', img('room', 0),
          Detail(r.key, 'Comfortable stay near the Ganga', r.value, img('room', 0), room: true))]),
      heading('Things to do'),
      slider([for (final a in menus['Activities']!) (a.name, '₹${a.price}', img(a.tag, 0),
          Detail(a.name, a.info, a.price, img(a.tag, 0)))]),
    ]);
  }
}
