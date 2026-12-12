import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:intl/intl.dart';
import 'package:redux/redux.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_management/actions/notification_actions.dart';
import 'package:school_management/config/api_config.dart';
import 'package:school_management/models/notification_model.dart';
import 'package:school_management/store/app_state.dart';
import 'package:school_management/widgets/common/custom_appbar.dart';
import 'package:school_management/widgets/common/loading_widget.dart';
import 'package:school_management/utils/formatters.dart';
import 'package:school_management/utils/theme.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  String _filter = 'all';
  int _page = 1;
  String? _deleteTarget;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadNotifications();
  }

  void _loadNotifications() {
    final store = StoreProvider.of<AppState>(context, listen: false);
    store.dispatch(fetchNotificationsThunk(FetchNotificationsAction(
      page: _page,
      limit: 20,
      unreadOnly: _filter == 'unread',
    )));
  }

  void _markAsRead(String id) {
    final store = StoreProvider.of<AppState>(context, listen: false);
    store.dispatch(markAsReadThunk(MarkAsReadAction(notificationId: id)));
  }

  void _markAllAsRead() {
    final store = StoreProvider.of<AppState>(context, listen: false);
    store.dispatch(markAllAsReadThunk(MarkAllAsReadAction()));
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Notification'),
        content: const Text('Are you sure you want to delete this notification?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _deleteTarget = null);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notification deleted')),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'success':
        return Icons.check_circle;
      case 'warning':
        return Icons.warning_amber;
      case 'error':
        return Icons.error;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'success':
        return Colors.green;
      case 'warning':
        return Colors.orange;
      case 'error':
        return Colors.red;
      default:
        return AppTheme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Notifications',
        showBackButton: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.checklist),
            onPressed: _markAllAsRead,
            tooltip: 'Mark all as read',
          ),
        ],
      ),
      body: StoreConnector<AppState, AppState>(
        converter: (store) => store.state,
        onWillChange: (previous, next) {
          if (!next.notifications.isLoading && next.notifications.notifications.isNotEmpty) {
            print('📢 Notifications loaded: ${next.notifications.notifications.length}');
          }
        },
        builder: (context, state) {
          print('📢 Building NotificationList with ${state.notifications.notifications.length} notifications');
          
          return Column(
            children: [
              // Filter Tabs
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _buildFilterChip('All', 'all'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Unread', 'unread'),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${state.notifications.unreadCount} unread',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Stats Card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem('Total', state.notifications.total),
                    _buildStatItem('Unread', state.notifications.unreadCount),
                    _buildStatItem('Read', state.notifications.total - state.notifications.unreadCount),
                  ],
                ),
              ),
              // Notification List
              Expanded(
                child: state.notifications.isLoading && state.notifications.notifications.isEmpty
                    ? const LoadingWidget()
                    : state.notifications.notifications.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.notifications_off, size: 64, color: Colors.grey[400]),
                                const SizedBox(height: 16),
                                Text(
                                  'No notifications found',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: _loadNotifications,
                                  child: const Text('Refresh'),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              _page = 1;
                              _loadNotifications();
                            },
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 95),
                              itemCount: state.notifications.notifications.length,
                              itemBuilder: (context, index) {
                                final notification = state.notifications.notifications[index];
                                return _buildNotificationCard(notification);
                              },
                            ),
                          ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: StoreConnector<AppState, String>(
        converter: (store) => store.state.auth.user?.role ?? 'parent',
        builder: (context, role) {
          if (role == 'admin' || role == 'staff') {
            return Padding(
              padding: const EdgeInsets.only(bottom: 75),
              child: FloatingActionButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/notifications/send');
                },
                backgroundColor: AppTheme.primaryColor,
                child: const Icon(Icons.add, color: Colors.white),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildNotificationCard(NotificationModel notification) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: notification.isRead ? Colors.white : AppTheme.primaryColor.withOpacity(0.05),
      child: InkWell(
        onTap: () {
          if (!notification.isRead) {
            _markAsRead(notification.id);
          }
          _showNotificationDetails(notification);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _getNotificationColor(notification.type).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getNotificationIcon(notification.type),
                  size: 20,
                  color: _getNotificationColor(notification.type),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          Formatters.formatTimeAgo(notification.createdAt),
                          style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                        ),
                        if (notification.isRead && notification.readAt != null)
                          Text(
                            'Read: ${DateFormat('dd/MM, hh:mm a').format(notification.readAt!.toLocal())}',
                            style: const TextStyle(fontSize: 10, color: Colors.green),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!notification.isRead)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 18),
                onSelected: (value) {
                  if (value == 'details') {
                    if (!notification.isRead) {
                      _markAsRead(notification.id);
                    }
                    _showNotificationDetails(notification);
                  } else if (value == 'read' && !notification.isRead) {
                    _markAsRead(notification.id);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'details',
                    child: Row(
                      children: [
                        Icon(Icons.visibility_outlined, size: 16),
                        SizedBox(width: 8),
                        Text('View details'),
                      ],
                    ),
                  ),
                  if (!notification.isRead)
                    const PopupMenuItem(
                      value: 'read',
                      child: Row(
                        children: [
                          Icon(Icons.mark_email_read, size: 16),
                          SizedBox(width: 8),
                          Text('Mark as read'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }

  void _showNotificationDetails(NotificationModel notification) {
    final data = notification.data ?? {};
    final senderName = notification.senderDetails?['name']?.toString() ??
        data['from']?.toString() ??
        'System';
    final senderRoleRaw = notification.senderDetails?['staffRole']?.toString() ??
        notification.senderDetails?['role']?.toString() ??
        '';
    final senderEmail = notification.senderDetails?['email']?.toString() ?? '';

    String formatTarget() {
      final group = data['targetGroup']?.toString();
      if (group == 'class_teachers') return 'Class Teachers';
      if (group == 'teachers') return 'Teachers';
      if (group == 'all_staff') return 'All Staff';
      if (group == 'standard_parents') {
        final std = data['standard']?.toString();
        return std != null && std.isNotEmpty ? 'Standard $std Parents' : 'Standard Parents';
      }
      final subj = data['subjectName']?.toString();
      final cls = data['className']?.toString();
      if (subj != null && cls != null) return '$subj Teacher ($cls)';
      if (cls != null) return 'Class ($cls)';
      return 'Personal';
    }

    String formatFullDate(DateTime? dt) {
      if (dt == null) return 'N/A';
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
    }

    final handledKeys = {
      'link',
      'actionLabel',
      'attachmentUrl',
      'attachmentName',
      'from',
      'targetGroup',
      'standard',
      'priority',
      'category',
      'eventDate',
      'eventTime',
      'expiresAt',
      'venue',
      'department',
      'contactPhone',
      'additionalNotes',
      'classId',
    };
    final extraEntries = data.entries
        .where((e) => !handledKeys.contains(e.key) && e.value != null && e.value.toString().isNotEmpty)
        .toList();

    final link = data['link']?.toString();
    final actionLabel = data['actionLabel']?.toString();
    final attachmentUrl = data['attachmentUrl']?.toString();
    final attachmentName = data['attachmentName']?.toString();
    final priority = data['priority']?.toString();
    final category = data['category']?.toString();
    final eventDate = data['eventDate']?.toString();
    final eventTime = data['eventTime']?.toString();
    final expiresAt = data['expiresAt']?.toString();
    final venue = data['venue']?.toString();
    final department = data['department']?.toString();
    final contactPhone = data['contactPhone']?.toString();
    final additionalNotes = data['additionalNotes']?.toString();
    final readTime = notification.readAt ?? (notification.isRead ? DateTime.now() : null);

    String resolveAttachmentUrl(String raw) {
      if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
      final base = ApiConfig.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
      return '$base${raw.startsWith('/') ? raw : '/$raw'}';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getNotificationColor(notification.type).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getNotificationIcon(notification.type),
                      color: _getNotificationColor(notification.type),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Notification Details',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: readTime != null
                                ? Colors.green.withValues(alpha: 0.12)
                                : Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            readTime != null ? 'Read' : 'Unread',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: readTime != null ? Colors.green[700] : Colors.orange[800],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _buildTagPill(
                          notification.type.toUpperCase(),
                          _getNotificationColor(notification.type),
                        ),
                        if (priority != null && priority.isNotEmpty)
                          _buildTagPill(
                            '${priority.toUpperCase()} PRIORITY',
                            priority == 'urgent'
                                ? Colors.red
                                : (priority == 'high' ? Colors.orange : Colors.blueGrey),
                          ),
                        if (category != null && category.isNotEmpty)
                          _buildTagPill(category.replaceAll('_', ' ').toUpperCase(), Colors.indigo),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Text(
                        notification.message,
                        style: TextStyle(fontSize: 14, color: Colors.grey[850], height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Single unified details card
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        children: [
                          _buildUnifiedRow(
                            Icons.person_outline,
                            'From',
                            '$senderName${senderRoleRaw.isNotEmpty ? ' (${senderRoleRaw.replaceAll('_', ' ')})' : ''}',
                            subtitle: senderEmail.isNotEmpty ? senderEmail : null,
                          ),
                          _buildRowDivider(),
                          _buildUnifiedRow(Icons.label_outline, 'Recipient Target', formatTarget()),
                          if ((eventDate != null && eventDate.isNotEmpty) || (eventTime != null && eventTime.isNotEmpty)) ...[
                            _buildRowDivider(),
                            _buildUnifiedRow(
                              Icons.event_outlined,
                              'Event / Due Date',
                              [if (eventDate != null && eventDate.isNotEmpty) eventDate, if (eventTime != null && eventTime.isNotEmpty) eventTime].join(' • '),
                            ),
                          ],
                          if (venue != null && venue.isNotEmpty) ...[
                            _buildRowDivider(),
                            _buildUnifiedRow(Icons.location_on_outlined, 'Venue', venue),
                          ],
                          if (department != null && department.isNotEmpty) ...[
                            _buildRowDivider(),
                            _buildUnifiedRow(Icons.apartment_outlined, 'Department', department),
                          ],
                          if (contactPhone != null && contactPhone.isNotEmpty) ...[
                            _buildRowDivider(),
                            _buildUnifiedRow(Icons.phone_outlined, 'Contact Phone', contactPhone),
                          ],
                          if (expiresAt != null && expiresAt.isNotEmpty) ...[
                            _buildRowDivider(),
                            _buildUnifiedRow(Icons.hourglass_bottom_outlined, 'Valid Until', expiresAt),
                          ],
                          ...extraEntries.expand((e) => [
                                _buildRowDivider(),
                                _buildUnifiedRow(Icons.info_outline, e.key, e.value.toString()),
                              ]),
                          if (additionalNotes != null && additionalNotes.isNotEmpty) ...[
                            _buildRowDivider(),
                            _buildUnifiedRow(Icons.notes_outlined, 'Notes', additionalNotes),
                          ],
                          _buildRowDivider(),
                          _buildUnifiedRow(Icons.schedule, 'Sent', formatFullDate(notification.createdAt)),
                          _buildRowDivider(),
                          _buildUnifiedRow(
                            Icons.check_circle_outline,
                            'Read Time',
                            readTime != null ? formatFullDate(readTime) : 'Not read yet',
                            valueColor: readTime != null ? Colors.green[700] : Colors.orange[700],
                          ),
                        ],
                      ),
                    ),
                    if (attachmentUrl != null && attachmentUrl.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final uri = Uri.tryParse(resolveAttachmentUrl(attachmentUrl));
                            if (uri != null && await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            }
                          },
                          icon: const Icon(Icons.attach_file, size: 16),
                          label: Text(
                            (attachmentName != null && attachmentName.isNotEmpty)
                                ? 'Open Attachment: $attachmentName'
                                : 'Open Attached Circular',
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                    if (link != null && link.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final uri = Uri.tryParse(link);
                            if (uri != null && await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            }
                          },
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(
                            (actionLabel != null && actionLabel.isNotEmpty) ? actionLabel : link,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Widget _buildRowDivider() => Divider(height: 1, color: Colors.grey[100]);

  Widget _buildUnifiedRow(
    IconData icon,
    String label,
    String value, {
    String? subtitle,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[500]),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? Colors.grey[900],
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (selected) {
        setState(() {
          _filter = value;
          _page = 1;
          _loadNotifications();
        });
      },
      selectedColor: AppTheme.primaryColor.withOpacity(0.2),
      checkmarkColor: AppTheme.primaryColor,
    );
  }
}