import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NewsItem {
  final String title, link, source, image;
  const NewsItem(this.title, this.link, this.source, this.image);
}

final savedNews = ValueNotifier<List<NewsItem>>([]);

void toggleSave(NewsItem item) {
  final list = [...savedNews.value];
  list.any((n) => n.link == item.link)
      ? list.removeWhere((n) => n.link == item.link)
      : list.add(item);
  savedNews.value = list;
}

class NewsService {
  static const feeds = {
    'الجزيرة': 'https://www.aljazeera.net/aljazeera/rss',
    'العربية': 'https://www.alarabiya.net/rss.xml',
    'BBC عربي': 'https://feeds.bbci.co.uk/arabic/rss.xml',
    'BBC World': 'https://feeds.bbci.co.uk/news/world/rss.xml',
  };

  Future<List<NewsItem>> fetchNews() async {
    final all = <NewsItem>[];
    for (final e in feeds.entries) {
      try {
        final r = await http.get(Uri.parse(e.value));
        if (r.statusCode != 200) continue;
        final doc = XmlDocument.parse(r.body);
        for (final item in doc.findAllElements('item').take(10)) {
          final media = item.getElement('media:content');
          final enc = item.getElement('enclosure');
          all.add(NewsItem(
            item.getElement('title')?.innerText.trim() ?? '',
            item.getElement('link')?.innerText.trim() ?? '',
            e.key,
            media?.getAttribute('url') ?? enc?.getAttribute('url') ?? '',
          ));
        }
      } catch (_) {}
    }
    return all.where((n) => n.title.isNotEmpty).toList();
  }
}

class InfoService {
  Future<String> weather() async {
    try {
      final r = await http.get(Uri.parse(
          'https://api.open-meteo.com/v1/forecast?latitude=15.37&longitude=44.19&current=temperature_2m'));
      final d = jsonDecode(r.body);
      return 'صنعاء: ${d['current']['temperature_2m']}°';
    } catch (_) {
      return 'الطقس غير متاح';
    }
  }

  Future<String> currency() async {
    try {
      final r = await http.get(Uri.parse(
          'https://api.frankfurter.app/latest?from=USD&to=SAR'));
      final d = jsonDecode(r.body);
      return 'الدولار: ${d['rates']['SAR']} ريال سعودي';
    } catch (_) {
      return 'العملات غير متاحة';
    }
  }
}

class NotificationService {
  static final plugin = FlutterLocalNotificationsPlugin();
  static Future<void> init() async {
    const s = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await plugin.initialize(s);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const AinAlAlamApp());
}

class AinAlAlamApp extends StatelessWidget {
  const AinAlAlamApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'عين العالم',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF071426),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          surface: Color(0xFF0D2138),
        ),
      ),
      home: const SplashPage(),
    );
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const HomePage()));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.remove_red_eye, size: 90, color: Color(0xFFD4AF37)),
            SizedBox(height: 16),
            Text('عين العالم',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
            Text('نرى الخبر قبل أن يصلك',
                style: TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;
  final pages = const [
    NewsPage(),
    NewsPage(),
    VideoPage(),
    SavedPage(),
    ProfilePage(),
    SettingsPage(),
];

   @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: pages.length,
      child: Scaffold(
        body: TabBarView(
          children: pages,
        ),
        bottomNavigationBar: Material(
          color: Colors.white,
          elevation: 8,
          child: TabBar(
            labelColor: Colors.teal,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.teal,
            labelStyle: const TextStyle(fontSize: 11),
            tabs: const [
              Tab(icon: Icon(Icons.home), text: 'الرئيسية'),
              Tab(icon: Icon(Icons.article), text: 'الأخبار'),
              Tab(icon: Icon(Icons.mosque), text: 'الصلاة'),
              Tab(icon: Icon(Icons.cloud), text: 'الطقس'),
              Tab(icon: Icon(Icons.currency_exchange), text: 'العملات'),
              Tab(icon: Icon(Icons.settings), text: 'الإعدادات'),
            ],
          ),
        ),
      ),
    );
  }
}
class NewsPage extends StatefulWidget {
  const NewsPage({super.key});
  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  late Future<List<NewsItem>> future;
  @override
  void initState() {
    super.initState();
    future = NewsService().fetchNews();
  }

  Future<void> refresh() async {
    setState(() => future = NewsService().fetchNews());
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عين العالم')),
      body: FutureBuilder<List<NewsItem>>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('تعذر جلب الأخبار، تحقق من الاتصال'),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: refresh, child: const Text('إعادة المحاولة')),
              ]),
            );
          }
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final n = items[i];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => launchUrl(Uri.parse(n.link),
                        mode: LaunchMode.externalApplication),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (n.image.isNotEmpty)
                          Image.network(n.image,
                              height: 190,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox()),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.title,
                                  style: const TextStyle(
                                      fontSize: 17, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Row(children: [
                                Text(n.source,
                                    style: const TextStyle(color: Colors.amber)),
                                const Spacer(),
                                ValueListenableBuilder<List<NewsItem>>(
                                  valueListenable: savedNews,
                                  builder: (_, saved, __) {
                                    final isSaved =
                                        saved.any((s) => s.link == n.link);
                                    return IconButton(
                                      icon: Icon(isSaved
                                          ? Icons.bookmark
                                          : Icons.bookmark_border),
                                      onPressed: () => toggleSave(n),
                                    );
                                  },
                                ),
                              ]),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
class VideoPage extends StatelessWidget {
  const VideoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('الفيديو', style: TextStyle(fontSize: 24)),
      ),
    );
  }
}

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('المحفوظة', style: TextStyle(fontSize: 24)),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('حسابي', style: TextStyle(fontSize: 24)),
      ),
    );
  }
}
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('الإعدادات', style: TextStyle(fontSize: 24)),
      ),
    );
  }
}
