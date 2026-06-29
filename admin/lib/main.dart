import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'services/admin_service.dart';
import 'services/event_service.dart';
import 'services/imgur_service.dart';
import 'community/discussion_screen.dart';

void main() {
  runApp(const AdminApp());
}

final ValueNotifier<ThemeMode> adminThemeNotifier = ValueNotifier(ThemeMode.dark);

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: adminThemeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'KGP Admin Center',
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorSchemeSeed: const Color(0xFF6366F1),
            scaffoldBackgroundColor: Colors.grey.shade50,
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorSchemeSeed: const Color(0xFF6366F1),
            scaffoldBackgroundColor: const Color(0xFF020617),
            cardTheme: CardThemeData(
              color: const Color(0xFF1E293B),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
          home: const DashboardScreen(),
        );
      },
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _orders = [];
  bool _isLoadingReports = true;
  bool _isLoadingOrders = true;
  bool _isLoadingEvents = true;
  List<Map<String, dynamic>> _adminEvents = [];
  late TabController _tabController;
  Timer? _refreshTimer;
  final Set<String> _knownCancelledIds = {};
  int _platformFee = 0;
  int _deliveryFee = 0;
  bool _isSavingFees = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _fetchReports();
    _fetchOrders();
    _fetchConfig();
    _fetchAdminEvents();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchReports(silent: true);
      _fetchOrders(silent: true);
      _fetchAdminEvents(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchConfig() async {
    final conf = await AdminService.getConfig();
    if (mounted) {
      setState(() {
        _platformFee = conf['platformFee'] ?? 0;
        _deliveryFee = conf['deliveryFee'] ?? 0;
      });
    }
  }

  Future<void> _fetchReports({bool silent = false}) async {
    if (!silent) setState(() => _isLoadingReports = true);
    try {
      final reports = await AdminService.getReportedPosts();
      if (mounted) {
        setState(() {
          _reports = reports;
          _isLoadingReports = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingReports = false);
    }
  }

  Future<void> _fetchOrders({bool silent = false}) async {
    if (!silent) setState(() => _isLoadingOrders = true);
    try {
      final List<Map<String, dynamic>> rawOrders = await AdminService.getAllOrders();
      final orders = rawOrders.where((o) => o['status'] != 'PENDING_PAYMENT').toList();

      if (mounted) {

        for (var o in orders) {
          if (o['orderStatus'] == 'CANCELLED') {
            final id = o['orderId'];
            if (!_knownCancelledIds.contains(id)) {
              _knownCancelledIds.add(id);

              SystemSound.play(SystemSoundType.alert);
            }
          }
        }

        orders.sort((a, b) {
          bool aCan = a['orderStatus'] == 'CANCELLED';
          bool bCan = b['orderStatus'] == 'CANCELLED';
          if (aCan && !bCan) return -1;
          if (!aCan && bCan) return 1;

          final dateA = DateTime.tryParse(_getRawDate(a['createdAt'])) ?? DateTime(2000);
          final dateB = DateTime.tryParse(_getRawDate(b['createdAt'])) ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });

        setState(() {
          _orders = orders;
          _isLoadingOrders = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingOrders = false);
    }
  }

  Future<void> _fetchAdminEvents({bool silent = false}) async {
    if (!silent) setState(() => _isLoadingEvents = true);
    try {
      final events = await EventService.getEvents();
      if (mounted) {
        setState(() {
          _adminEvents = events;
          _isLoadingEvents = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingEvents = false);
    }
  }

  String _getRawDate(dynamic d) {
    if (d is Map) return d['\$date'] ?? '';
    return d?.toString() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
        appBar: AppBar(
          toolbarHeight: 0,
          backgroundColor: isDark ? const Color(0xFF020617) : Colors.grey.shade50,
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFF6366F1),
            indicatorWeight: 4,
            labelStyle: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1),
            tabs: [
              Tab(text: "EVENTS"),
              Tab(text: "FOOD"),
              Tab(text: "COMMUNITY"),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildEventsTab(isDark),
            _buildOrderHubTab(isDark),
            _buildModerationTab(isDark),
          ],
        ),
        floatingActionButton: _buildFAB(),
    );
  }

  Widget? _buildFAB() {
    return _tabController.index == 0 ? FloatingActionButton.extended(
      onPressed: _showCreateEventModal,
      backgroundColor: const Color(0xFF6366F1),
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded),
      label: const Text("New Event", style: TextStyle(fontWeight: FontWeight.bold)),
      elevation: 0,
    ) : null;
  }

  Widget _buildModerationTab(bool isDark) {
    return const AdminDiscussionScreen();
  }

  Widget _buildOrderHubTab(bool isDark) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildAppBar("Global Order Hub", isDark),
        _buildOrderStats(isDark),
        _buildFeeManagementCard(isDark),
        _isLoadingOrders && _orders.isEmpty
            ? const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            : _orders.isEmpty
                ? SliverFillRemaining(child: _buildEmptyState("No Orders Found"))
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => _AdminOrderHubCard(order: _orders[i], onToggleRefund: (val) => _handleToggleRefund(_orders[i]['orderId'], val)),
                      childCount: _orders.length,
                    ),
                  ),
      ],
    );
  }

  Widget _buildEventsTab(bool isDark) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildAppBar("Campus Events", isDark),
        _isLoadingEvents && _adminEvents.isEmpty
            ? const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            : _adminEvents.isEmpty
                ? SliverFillRemaining(child: _buildEmptyState("No Upcoming Events"))
                : SliverReorderableList(
                    itemCount: _adminEvents.length,
                    onReorder: _handleReorderEvents,
                    itemBuilder: (ctx, i) => Container(
                      key: ValueKey(_adminEvents[i]['_id']),
                      child: _AdminEventCard(
                        event: _adminEvents[i], 
                        isDark: isDark, 
                        index: i,
                        onEdit: () => _showEditEventModal(_adminEvents[i]),
                        onDelete: () => _handleDeleteEvent(_adminEvents[i]['_id']),
                      ),
                    ),
                  ),
        const SliverToBoxAdapter(child: SizedBox(height: 80)), 
      ],
    );
  }

  void _showEditEventModal(Map<String, dynamic> event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EventFormModal(initialEvent: event),
    ).then((_) => _fetchAdminEvents(silent: true));
  }

  void _showCreateEventModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EventFormModal(),
    ).then((_) => _fetchAdminEvents(silent: true)); 
  }

  Widget _buildAppBar(String title, bool isDark) {
    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      backgroundColor: isDark ? const Color(0xFF020617) : Colors.grey.shade50,
      actions: [
        IconButton(
          icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: isDark ? Colors.white : Colors.black),
          onPressed: () {
            adminThemeNotifier.value = isDark ? ThemeMode.light : ThemeMode.dark;
          },
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: false,
        titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isDark ? Colors.white : Colors.black)),
      ),
    );
  }

  Widget _buildModerationStats() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            _statItem("REPORTS", _reports.length.toString(), Colors.redAccent),
            const SizedBox(width: 12),
            _statItem("HEALTH", _reports.isEmpty ? "100%" : "CAUTION", _reports.isEmpty ? Colors.greenAccent : Colors.orangeAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderStats(bool isDark) {
    final cancelled = _orders.where((o) => o['orderStatus'] == 'CANCELLED').length;
    final active = _orders.where((o) => !['CANCELLED', 'DELIVERED', 'PICKED_UP'].contains(o['orderStatus'])).length;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            _statItem("ACTIVE", active.toString(), const Color(0xFF6366F1)),
            const SizedBox(width: 12),
            _statItem("CANCELLED", cancelled.toString(), Colors.redAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildFeeManagementCard(bool isDark) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.settings_applications_rounded, color: Color(0xFF6366F1), size: 20),
                ),
                const SizedBox(width: 12),
                Text("Global Fee Management", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _feeInput("Platform Fee (₹)", _platformFee, (val) => setState(() => _platformFee = val), isDark)),
                const SizedBox(width: 16),
                Expanded(child: _feeInput("Delivery Fee (₹)", _deliveryFee, (val) => setState(() => _deliveryFee = val), isDark)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                onPressed: _isSavingFees ? null : _saveFees,
                child: _isSavingFees 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text("Deploy Configuration Defaults", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feeInput(String label, int value, Function(int) onChanged, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: value.toString(),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? Colors.black.withOpacity(0.2) : Colors.black.withOpacity(0.04),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          onChanged: (val) {
            final parsed = int.tryParse(val);
            if (parsed != null) onChanged(parsed);
          },
        ),
      ],
    );
  }

  Future<void> _saveFees() async {
    FocusScope.of(context).unfocus(); 
    setState(() => _isSavingFees = true);
    final success = await AdminService.updateConfig(_platformFee, _deliveryFee);
    setState(() => _isSavingFees = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? "Global fees updated successfully" : "Failed to update config"),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  Widget _statItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(child: Text(msg, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)));
  }

  Future<void> _handleResolve(String id) async {
    if (await AdminService.resolveReports(id)) _fetchReports(silent: true);
  }

  Future<void> _handleDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text("Master Override"),
        content: const Text("Permanently wipe this post?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Abort")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Wipe")),
        ],
      ),
    );
    if (confirmed == true && await AdminService.masterDelete(id)) _fetchReports(silent: true);
  }

  Future<void> _handleToggleRefund(String orderId, bool isRefunded) async {
    final success = await AdminService.updateRefundStatus(orderId, isRefunded);
    if (success) _fetchOrders(silent: true);
  }

  Future<void> _handleDeleteEvent(String eventId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text("Delete Event"),
        content: const Text("Remove this event from the calendar?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent), child: const Text("Delete")),
        ],
      ),
    );
    if (confirmed == true && await EventService.deleteEvent(eventId)) _fetchAdminEvents(silent: true);
  }

  Future<void> _handleReorderEvents(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;

    setState(() {
      final item = _adminEvents.removeAt(oldIndex);
      _adminEvents.insert(newIndex, item);
    });

    final List<Map<String, dynamic>> orders = [];
    for (int i = 0; i < _adminEvents.length; i++) {
      orders.add({
        'id': _adminEvents[i]['_id'],
        'order': i,
      });
    }

    final success = await EventService.reorderEvents(orders);
    if (!success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ordering sync failed. Refreshing..."), backgroundColor: Colors.redAccent),
        );
        _fetchAdminEvents(silent: true);
      }
    }
  }
} 

class _EventFormModal extends StatefulWidget {
  final Map<String, dynamic>? initialEvent;
  const _EventFormModal({this.initialEvent});
  @override
  State<_EventFormModal> createState() => _EventFormModalState();
}

class _EventFormModalState extends State<_EventFormModal> {
  final _titleCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final List<Map<String, dynamic>> _linkCtrls = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialEvent != null) {
      _titleCtrl.text = widget.initialEvent!['title'] ?? '';
      _dateCtrl.text = widget.initialEvent!['date'] ?? '';
      _descCtrl.text = widget.initialEvent!['description'] ?? '';
      final links = widget.initialEvent!['links'] as List? ?? [];
      for (var l in links) {
        _linkCtrls.add({
          'label': TextEditingController(text: l['label']),
          'url': TextEditingController(text: l['url']),
          'isImage': l['isImage'] ?? false,
          'isUploading': false,
        });
      }
    }
  }

  void _addLink() {
    setState(() {
      _linkCtrls.add({'label': TextEditingController(), 'url': TextEditingController(), 'isImage': false, 'isUploading': false});
    });
  }

  void _addImage() {
    final newEntry = {'label': TextEditingController(), 'url': TextEditingController(), 'isImage': true, 'isUploading': false};
    setState(() {
      _linkCtrls.add(newEntry);
    });
    _pickAndUpload(newEntry);
  }

  Future<void> _pickAndUpload(Map<String, dynamic> linkEntry) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;

    setState(() => linkEntry['isUploading'] = true);
    final result = await ImgurService.uploadImage(File(picked.path));

    if (mounted) {
      setState(() => linkEntry['isUploading'] = false);
      if (result.url != null) {
        (linkEntry['url'] as TextEditingController).text = result.url!;
        if ((linkEntry['label'] as TextEditingController).text.isEmpty) {
          (linkEntry['label'] as TextEditingController).text = 'Event Poster';
        }
      } else {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Upload Failed"),
            content: Text("Error: ${result.error ?? 'Unknown error'}"),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty || _dateCtrl.text.trim().isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => const AlertDialog(title: Text("Missing Data"), content: Text("Title and Date are required!")),
      );
      return;
    }
    setState(() => _isSaving = true);

    try {
      final payload = {
        'title': _titleCtrl.text.trim(),
        'date': _dateCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'links': _linkCtrls.where((l) => (l['url'] as TextEditingController).text.isNotEmpty).map((l) => {
          'label': (l['label'] as TextEditingController).text.trim(),
          'url': (l['url'] as TextEditingController).text.trim(),
          'isImage': l['isImage'] as bool,
        }).toList(),
      };

      bool ok;
      if (widget.initialEvent != null) {
        ok = await EventService.updateEvent(widget.initialEvent!['_id'], payload);
      } else {
        ok = await EventService.createEvent(payload);
      }

      if (!mounted) return;
      setState(() => _isSaving = false);
      if (ok) Navigator.pop(context);
    } catch (_) {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Map<String, dynamic>? primaryPoster;
    try {
      primaryPoster = _linkCtrls.firstWhere((l) => l['isImage'] == true);
    } catch (_) {}

    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.initialEvent != null ? "Edit Event" : "Create Event", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24)),
                if (_isSaving) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 24),

            const Text("PRIMARY POSTER", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.grey)),
            const SizedBox(height: 12),
            if (primaryPoster != null) 
              _buildPrimaryPosterCard(primaryPoster, isDark)
            else
              _buildAddPosterPlaceholder(isDark),

            const SizedBox(height: 24),
            _buildField("Event Title", _titleCtrl, isDark),
            const SizedBox(height: 12),
            _buildField("Event Date", _dateCtrl, isDark),
            const SizedBox(height: 12),
            _buildField("Description", _descCtrl, isDark, lines: 3),
            const SizedBox(height: 32),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("EXTRA LINKS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.grey)),
                TextButton.icon(
                  onPressed: _addLink,
                  icon: const Icon(Icons.add_link_rounded, size: 16),
                  label: const Text("Add Link", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._linkCtrls.where((l) => l != primaryPoster).map((l) => _buildLinkTile(l, isDark)),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _isSaving ? null : _submit,
                child: Text(widget.initialEvent != null ? "Save Changes" : "Deploy Event", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryPosterCard(Map<String, dynamic> poster, bool isDark) {
    final url = (poster['url'] as TextEditingController).text;
    final isUploading = poster['isUploading'] == true;

    return Container(
      width: double.infinity,
      height: 120,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        image: url.isNotEmpty ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover, opacity: 0.5) : null,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isUploading)
              const CircularProgressIndicator(color: Color(0xFF6366F1))
            else ...[
              IconButton(
                icon: const Icon(Icons.photo_library_rounded, color: Color(0xFF6366F1), size: 32),
                onPressed: () => _pickAndUpload(poster),
              ),
              const Text("Tap to Swap Poster", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAddPosterPlaceholder(bool isDark) {
    return InkWell(
      onTap: _addImage,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        height: 100,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.black.withOpacity(0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.2), style: BorderStyle.none),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_photo_alternate_rounded, color: Color(0xFF6366F1), size: 32),
              SizedBox(height: 8),
              Text("Add Official Poster", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLinkTile(Map<String, dynamic> l, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(child: _buildField("Label", l['label'] as TextEditingController, isDark)),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: _buildField("URL", l['url'] as TextEditingController, isDark)),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.redAccent, size: 20),
            onPressed: () => setState(() => _linkCtrls.remove(l)),
          ),
        ],
      ),
    );
  }

  Widget _buildField(String hint, TextEditingController ctrl, bool isDark, {int lines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: lines,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
        filled: true,
        fillColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.04),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

class _PremiumReportCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback onResolve;
  final VoidCallback onDelete;
  const _PremiumReportCard({required this.post, required this.onResolve, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reports = post["reports"] as List? ?? [];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: Text("${reports.length} ALERTS", style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.w900)),
            ),
            const Spacer(),
            Text(post["category"] ?? "General", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 10)),
          ]),
          const SizedBox(height: 16),
          Text(post["title"] ?? "Untitled", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 8),
          Text(post["description"] ?? "", maxLines: 2, style: TextStyle(color: isDark ? Colors.white60 : Colors.black87, fontSize: 14)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: TextButton(onPressed: onResolve, child: const Text("Keep"))),
            Expanded(child: ElevatedButton(onPressed: onDelete, style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent), child: const Text("Scrub"))),
          ]),
        ],
      ),
    );
  }
}

class _AdminOrderHubCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final Function(bool) onToggleRefund;
  const _AdminOrderHubCard({required this.order, required this.onToggleRefund});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = order['orderStatus'] ?? 'PLACED';
    final isCancelled = status == 'CANCELLED';
    final isRefunded = order['isRefunded'] == true;
    final items = order['items'] as Map? ?? {};
    final id = order['orderId'].toString().substring(0, 8).toUpperCase();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isCancelled ? Colors.redAccent.withOpacity(0.05) : (isDark ? const Color(0xFF1E293B) : Colors.white),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isCancelled ? Colors.redAccent.withOpacity(0.2) : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("#$id", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isDark ? Colors.white : Colors.black)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isCancelled ? Colors.redAccent : Colors.green).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(status, style: TextStyle(color: isCancelled ? Colors.redAccent : Colors.green, fontWeight: FontWeight.w900, fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(order['canteen'] ?? 'Unknown Canteen', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
          if (isCancelled) ...[
            const SizedBox(height: 8),
            Text("User: ${order['userName'] ?? 'Unknown'}", style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87)),
            Text("Payment ID: ${order['paymentId'] ?? 'N/A'}", style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.black54)),
          ],
          Divider(height: 24, color: isDark ? Colors.white10 : Colors.black12),
          ...items.entries.map((e) => Text("${e.value}x ${e.key}", style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black))),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("₹${order['totalAmount']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF6366F1))),
              if (isCancelled)
                Switch.adaptive(
                  value: isRefunded,
                  activeColor: Colors.greenAccent,
                  onChanged: onToggleRefund,
                ),
            ],
          ),
          if (isCancelled)
             Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(isRefunded ? "REFUNDED" : "NOT REFUNDED", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: isRefunded ? Colors.greenAccent : Colors.redAccent)),
              ],
            ),
        ],
      ),
    );
  }
}

class _AdminEventCard extends StatelessWidget {
  final Map<String, dynamic> event;
  final bool isDark;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AdminEventCard({required this.event, required this.isDark, required this.index, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final List links = event['links'] as List? ?? [];

    String? posterUrl;
    try {
      final img = links.firstWhere((l) => l['isImage'] == true, orElse: () => null);
      posterUrl = img?['url'];
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 20, offset: const Offset(0, 10)),
        ],
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (posterUrl != null) 
              Image.network(
                posterUrl, 
                height: 180, 
                width: double.infinity, 
                fit: BoxFit.cover,
                errorBuilder: (_,__,___) => Container(height: 100, color: Colors.grey.withOpacity(0.1), child: const Center(child: Icon(Icons.broken_image_rounded))),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(event['title'] ?? 'Untitled', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isDark ? Colors.white : Colors.black))),
                      ReorderableDragStartListener(
                        index: index,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.drag_indicator_rounded, color: Colors.grey, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF6366F1), size: 24), 
                        onPressed: onEdit,
                        style: IconButton.styleFrom(backgroundColor: const Color(0xFF6366F1).withOpacity(0.1)),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 22), 
                        onPressed: onDelete,
                        style: IconButton.styleFrom(backgroundColor: Colors.redAccent.withOpacity(0.1)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 12, color: Color(0xFF6366F1)),
                      const SizedBox(width: 8),
                      Text(event['date'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF6366F1))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (event['description'] != null && event['description'].isNotEmpty) ...[
                    Text(
                      event['description'], 
                      style: TextStyle(fontSize: 14, height: 1.4, color: isDark ? Colors.white70 : Colors.black87),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (links.isNotEmpty) ...[
                    const Text("ATTACHMENTS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: links.map((lnk) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withOpacity(0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.1)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(lnk['isImage'] == true ? Icons.image_rounded : Icons.link_rounded, size: 12, color: const Color(0xFF6366F1)),
                            const SizedBox(width: 6),
                            Text(
                              lnk['label'] ?? 'Link', 
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6366F1)),
                            ),
                          ],
                        ),
                      )).toList(),
                    ),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
