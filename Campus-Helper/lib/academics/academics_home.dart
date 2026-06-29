import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart'; 
import 'dart:async';
import 'academic_material.dart';
import '../pyq/pyq_screen.dart';
import 'academic_faq_screen.dart';
import 'department_info_screen.dart';
import 'academic_societies_screen.dart';
import 'placement_stats_screen.dart';
import '../kgp_lingo_screen.dart';
import '../services/event_api.dart';
import 'event_detail_screen.dart';
import 'all_events_screen.dart';

enum AcademicView { home, material, pyq, faq, departments, societies, kronos, chill, lingo, cvRepo }

class AcademicsHomeScreen extends StatefulWidget {
  const AcademicsHomeScreen({super.key});

  @override
  State<AcademicsHomeScreen> createState() => _AcademicsHomeScreenState();
}

class _AcademicsHomeScreenState extends State<AcademicsHomeScreen> with SingleTickerProviderStateMixin {
  AcademicView _currentView = AcademicView.home;

  Future<void> _launchExternal(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  late ScrollController _eventScrollController;
  Timer? _eventTimer;
  Timer? _debounceTimer;
  bool _isUserInteracting = false; 
  bool _isScrollingForward = true; 
  List<Map<String, dynamic>> _events = [];
  bool _isLoadingEvents = true;

  @override
  void initState() {
    super.initState();
    _eventScrollController = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchEvents();
      _startAutoScroll();
    });
  }

  Future<void> _fetchEvents() async {
    final events = await EventApi.fetchUpcomingEvents();
    if (mounted) {
      setState(() {
        _events = events;
        _isLoadingEvents = false;
      });
    }
  }

  void _startAutoScroll() {
    _eventTimer?.cancel();
    _eventTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _eventScrollController.hasClients == false || _isUserInteracting) return;

      final pos = _eventScrollController.position;
      final currentOffset = _eventScrollController.offset;
      const speed = 0.5; 

      if (_isScrollingForward) {
        double nextOffset = currentOffset + speed;
        if (nextOffset >= pos.maxScrollExtent) {
          _isScrollingForward = false;
          nextOffset = pos.maxScrollExtent;
        }
        _eventScrollController.jumpTo(nextOffset);
      } else {
        double nextOffset = currentOffset - speed;
        if (nextOffset <= 0) {
          _isScrollingForward = true;
          nextOffset = 0;
        }
        _eventScrollController.jumpTo(nextOffset);
      }
    });
  }

  void _pauseScroll() {
    _isUserInteracting = true;
    _debounceTimer?.cancel();
  }

  void _resumeScroll() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _isUserInteracting = false);
    });
  }

  void _killScrollAnimation() {
    if (_eventScrollController.hasClients) {
      _eventScrollController.jumpTo(_eventScrollController.offset);
    }
  }

  @override
  void dispose() {
    _eventTimer?.cancel();
    _debounceTimer?.cancel();
    _eventScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: _currentView == AcademicView.home,
      onPopInvoked: (didPop) {
        if (_currentView != AcademicView.home) {
          setState(() => _currentView = AcademicView.home);
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
        body: _buildContent(context),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    switch (_currentView) {
      case AcademicView.material: return _wrapView('Academic Material', const AcademicMaterialScreen());
      case AcademicView.pyq: return _wrapView('PYQ Repository', const PYQScreen());
      case AcademicView.faq: return _wrapView('FAQs', const AcademicFAQScreen());
      case AcademicView.departments: return _wrapView('Departments', const DepartmentInfoScreen());
      case AcademicView.societies: return _wrapView('Societies', const AcademicSocietiesScreen());
      case AcademicView.kronos: return _wrapViewWithAction('Kronos', const GenericWebView(url: 'https://kronos.streamlit.app/'), 'https://kronos.streamlit.app/');
      case AcademicView.chill: return _wrapViewWithAction('Chill Zone', const GenericWebView(url: 'https://chill.metakgp.org/'), 'https://chill.metakgp.org/');
      case AcademicView.lingo: return _wrapView('KGP Lingo', const KgpLingoScreen()); 
      case AcademicView.cvRepo: return _wrapViewWithAction('CV Repo', const GenericWebView(url: 'https://swgiitkgp.org/cvrepo'), 'https://swgiitkgp.org/cvrepo');
      case AcademicView.home:
      default: return _buildScrollableBento(context);
    }
  }

  Widget _buildScrollableBento(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _fetchEvents,
      color: const Color(0xFF6366F1),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()), 
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          _buildEventsPanel(),

          const SizedBox(height: 24),
          _buildSectionHeader("Core Resources"),
          const SizedBox(height: 12),

          _PriorityCard(title: "Study Materials", sub: "Notes & Slides", icon: Icons.auto_stories_rounded, colors: [const Color(0xFF6366F1), const Color(0xFF4F46E5)], onTap: () => setState(() => _currentView = AcademicView.material)),
          const SizedBox(height: 12),
          _PriorityCard(title: "PYQ Repository", sub: "Exam Archive", icon: Icons.history_edu_rounded, colors: [const Color(0xFFF59E0B), const Color(0xFFD97706)], onTap: () => setState(() => _currentView = AcademicView.pyq)),

          const SizedBox(height: 24),
          _buildSectionHeader("Prebuilt Utility Trio"),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(child: _CompactTile(title: "Kronos", sub: "PY Grades", icon: Icons.timeline_rounded, color: Colors.purple, onTap: () => setState(() => _currentView = AcademicView.kronos))),
              const SizedBox(width: 8),
              Expanded(child: _CompactTile(title: "Chill Zone", sub: "Vacant Rooms", icon: Icons.coffee_rounded, color: Colors.teal, onTap: () => setState(() => _currentView = AcademicView.chill))),
              const SizedBox(width: 8),
              Expanded(child: _CompactTile(title: "CV Repo", sub: "by SWG", icon: Icons.description_rounded, color: Colors.cyan, onTap: () => setState(() => _currentView = AcademicView.cvRepo))),
            ],
          ),

          const SizedBox(height: 24),
          _buildSectionHeader("Campus Info"),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(child: _MicroTile(title: "FAQs", icon: Icons.help_rounded, color: Colors.pink, onTap: () => setState(() => _currentView = AcademicView.faq))),
              const SizedBox(width: 8),
              Expanded(child: _MicroTile(title: "Societies", icon: Icons.groups_rounded, color: Colors.green, onTap: () => setState(() => _currentView = AcademicView.societies))),
              const SizedBox(width: 8),
              Expanded(child: _MicroTile(title: "Depts", icon: Icons.apartment_rounded, color: Colors.redAccent, onTap: () => setState(() => _currentView = AcademicView.departments))),
              const SizedBox(width: 8),
              Expanded(child: _MicroTile(title: "Lingo", icon: Icons.translate_rounded, color: Colors.indigo, onTap: () => setState(() => _currentView = AcademicView.lingo))),
            ],
          ),

          const SizedBox(height: 60), 
        ],
      ),
    ),
  );
}

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.grey),
    );
  }

  static const _eventColors = [
    Color(0xFF6366F1), Color(0xFFEC4899), Color(0xFFF59E0B),
    Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF8B5CF6),
    Color(0xFFEF4444), Color(0xFF06B6D4),
  ];

  Widget _buildEventsPanel() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: _isLoadingEvents || _events.isEmpty
          ? Column(
              key: const ValueKey('loading'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader("Upcoming Events"),
                const SizedBox(height: 12),
                SizedBox(
                  height: 110,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 3,
                    itemBuilder: (ctx, i) => Container(
                      width: 200,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              key: const ValueKey('loaded'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionHeader("Upcoming Events"),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.circle, size: 6, color: Colors.green),
                              SizedBox(width: 4),
                              Text("LIVE", style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.green, letterSpacing: 0.5)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AllEventsScreen())),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            "VIEW ALL", 
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF6366F1), letterSpacing: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 110,
                  child: AnimatedOpacity(
                    opacity: _isLoadingEvents ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 500),
                    child: Listener(
                      onPointerDown: (_) => _pauseScroll(),
                      onPointerUp: (_) => _resumeScroll(),
                      onPointerCancel: (_) => _resumeScroll(),
                      child: ListView.builder(
                        controller: _eventScrollController,
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _events.length,
                        itemBuilder: (ctx, i) {
                          final e = _events[i];
                          final links = e['links'] as List? ?? [];
                          String? poster;
                          try {
                            final img = links.firstWhere((l) => l['isImage'] == true, orElse: () => null);
                            poster = img?['url'];
                          } catch (_) {}

                          return _EventCard(
                            title: e['title'] ?? 'Event',
                            date: e['date'] ?? '',
                            imageUrl: poster,
                            color: _eventColors[i % _eventColors.length],
                            onTap: () {
                              _pauseScroll();
                              Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailScreen(event: e))).then((_) => _resumeScroll());
                            },
                            onPause: _pauseScroll,
                            onResume: _resumeScroll,
                            onKill: _killScrollAnimation,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _wrapView(String title, Widget screen) {
    return Column(children: [_InlineHeader(title: title, onBack: () => setState(() => _currentView = AcademicView.home)), Expanded(child: screen)]);
  }

  Widget _wrapViewWithAction(String title, Widget screen, String url) {
    return Column(
      children: [
        _InlineHeader(
          title: title,
          onBack: () => setState(() => _currentView = AcademicView.home),
          action: IconButton(icon: const Icon(Icons.open_in_new_rounded, size: 18, color: Color(0xFF6366F1)), onPressed: () => _launchExternal(url)),
        ),
        Expanded(child: screen),
      ],
    );
  }
}

class _PriorityCard extends StatelessWidget {
  final String title, sub;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  const _PriorityCard({required this.title, required this.sub, required this.icon, required this.colors, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: [BoxShadow(color: colors[0].withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                  Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Icon(icon, color: Colors.white.withOpacity(0.25), size: 36),
          ],
        ),
      ),
    );
  }
}

class _CompactTile extends StatelessWidget {
  final String title, sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CompactTile({required this.title, required this.sub, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13), overflow: TextOverflow.ellipsis),
            Text(sub, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 9, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _MicroTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _MicroTile({required this.title, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final String title, date;
  final String? imageUrl;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onKill;

  const _EventCard({
    required this.title, 
    required this.date, 
    this.imageUrl, 
    required this.color, 
    required this.onTap,
    required this.onPause,
    required this.onResume,
    required this.onKill,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 145,
      margin: const EdgeInsets.only(right: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onTapDown: (_) {
            onPause();
            onKill();
          },
          onTapCancel: () => onResume(),
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            decoration: BoxDecoration(
              color: imageUrl != null ? Colors.black26 : color,
              borderRadius: BorderRadius.circular(20),
              image: imageUrl != null ? DecorationImage(
                image: NetworkImage(imageUrl!),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.4), BlendMode.darken),
              ) : null,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4)),
              ],
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Text(
                  title, 
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.white, height: 1.1), 
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis
                ),
                const SizedBox(height: 2),
                Text(
                  date, 
                  style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? action;
  const _InlineHeader({required this.title, required this.onBack, this.action});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 38, 12, 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1))),
      ),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16), 
            onPressed: onBack
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              title, 
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900), 
              overflow: TextOverflow.ellipsis
            )
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class GenericWebView extends StatefulWidget {
  final String url;
  const GenericWebView({super.key, required this.url});
  @override State<GenericWebView> createState() => _GenericWebViewState();
}

class _GenericWebViewState extends State<GenericWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) => setState(() => _isLoading = false)))
      ..loadRequest(Uri.parse(widget.url));
  }
  @override Widget build(BuildContext context) {
    return Stack(children: [WebViewWidget(controller: _controller), if (_isLoading) const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))]);
  }
}