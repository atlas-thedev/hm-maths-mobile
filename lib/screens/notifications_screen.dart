import 'package:material_ui/material_ui.dart';

import '../api/lms_repository.dart';
import '../api/models.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'home_screen.dart';

/// Personal notifications and class notices, in two tabs.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab.clamp(0, 1));
  int _version = 0;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _markAll() async {
    try {
      await LmsRepository(context.appRead.api).markAllRead();
      if (mounted) setState(() => _version++);
    } catch (e) {
      if (mounted) showToast(context, friendlyError(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final repo = LmsRepository(app.api);
    return Scaffold(
      appBar: AppBar(
        title: Text(app.t('notifications')),
        actions: [
          AnimatedBuilder(
            animation: _tabs,
            builder: (_, _) => AnimatedOpacity(
              opacity: _tabs.index == 0 ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: _tabs.index != 0,
                child: TextButton(onPressed: _markAll, child: Text(app.t('markAllRead'))),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFEDEFF3), borderRadius: BorderRadius.circular(14)),
            child: TabBar(
              controller: _tabs,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11), boxShadow: HM.softShadow()),
              labelColor: HM.ink,
              unselectedLabelColor: HM.muted,
              labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14),
              splashFactory: NoSplash.splashFactory,
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              tabs: [Tab(height: 36, text: app.t('notifications')), Tab(height: 36, text: app.t('notices'))],
            ),
          ),
        ),
      ),
      body: TabBarView(controller: _tabs, children: [
        Loader<List<AppNotification>>(
          key: ValueKey('n$_version'),
          load: repo.notifications,
          builder: (context, items, reload) => RefreshIndicator(
            onRefresh: reload,
            child: items.isEmpty
                ? ListView(children: [EmptyState(icon: Icons.notifications_none_rounded, text: app.t('nothingNew'))])
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [for (final n in items) Padding(padding: const EdgeInsets.only(bottom: 10), child: _NotificationTile(n: n))].staggered(),
                  ),
          ),
        ),
        Loader<List<Notice>>(
          load: () => repo.notices(),
          builder: (context, items, reload) => RefreshIndicator(
            onRefresh: reload,
            child: items.isEmpty
                ? ListView(children: [EmptyState(icon: Icons.campaign_outlined, text: app.t('noNotices'))])
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [for (final n in items) Padding(padding: const EdgeInsets.only(bottom: 10), child: NoticeCard(notice: n))].staggered(),
                  ),
          ),
        ),
      ]),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.n});
  final AppNotification n;

  IconData get _icon => switch (n.kind) {
        final k when k.contains('payment') || k.contains('enroll') => Icons.receipt_long_outlined,
        final k when k.contains('exam') || k.contains('paper') || k.contains('mark') => Icons.insights_outlined,
        final k when k.contains('class') || k.contains('lesson') || k.contains('live') => Icons.videocam_outlined,
        _ => Icons.notifications_none_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final unread = n.readAt == null;
    return AppCard(
      color: unread ? HM.primaryMist : Colors.white,
      border: unread ? HM.primarySoft : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconBadge(icon: _icon, color: unread ? HM.primary : HM.muted, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((n.title ?? '').isNotEmpty)
              Text(n.title!, style: TextStyle(fontSize: 15, fontWeight: unread ? FontWeight.w700 : FontWeight.w600, color: HM.ink)),
            if ((n.body ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(n.body!, style: const TextStyle(color: HM.body, fontSize: 14, height: 1.4)),
              ),
            if (n.createdAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(Fmt(context).dateTime(n.createdAt!.toLocal()), style: const TextStyle(color: HM.subtle, fontSize: 12.5)),
              ),
          ]),
        ),
        if (unread)
          Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6, left: 6), decoration: const BoxDecoration(color: HM.primary, shape: BoxShape.circle)),
      ]),
    );
  }
}
