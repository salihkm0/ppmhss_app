import 'package:flutter/material.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:school_management/models/class_model.dart';
import 'package:school_management/services/notification_service.dart';
import 'package:school_management/store/app_state.dart';
import 'package:school_management/widgets/common/custom_appbar.dart';
import 'package:school_management/widgets/common/custom_button.dart';
import 'package:school_management/widgets/common/custom_text_field.dart';
import 'package:school_management/widgets/common/user_search_select.dart';
import 'package:school_management/widgets/common/popup_notification.dart';
import 'package:school_management/widgets/common/loading_widget.dart';
import 'package:school_management/utils/theme.dart';

class SendNotificationScreen extends StatefulWidget {
  const SendNotificationScreen({super.key});

  @override
  State<SendNotificationScreen> createState() => _SendNotificationScreenState();
}

class _SendNotificationScreenState extends State<SendNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _linkController = TextEditingController();
  final _actionLabelController = TextEditingController();
  final _eventDateController = TextEditingController();
  final _eventTimeController = TextEditingController();
  final _expiresAtController = TextEditingController();
  final _venueController = TextEditingController();
  final _departmentController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _fromController = TextEditingController();
  final _notesController = TextEditingController();
  final _parentSearchController = TextEditingController();
  final _staffSearchController = TextEditingController();
  
  String _notificationType = 'info';
  String _priority = 'normal';
  String _category = 'announcement';
  bool _showMoreDetails = false;
  String _recipientType = 'class'; // 'class' | 'standard' | 'class_teachers' | 'teachers' | 'all_staff' | 'user'
  String? _selectedClassId;
  String? _selectedStandard;
  User? _selectedUser;

  static const List<Map<String, String>> _quickTemplates = [
    {
      'label': 'PTA Meeting',
      'type': 'info',
      'priority': 'high',
      'category': 'event',
      'title': 'PTA Meeting Notice',
      'message': 'Dear Parents, you are requested to attend the upcoming PTA meeting to discuss student progress and academic plans.',
      'venue': 'School Auditorium',
      'department': 'Administration',
    },
    {
      'label': 'Exam Schedule',
      'type': 'info',
      'priority': 'high',
      'category': 'exam',
      'title': 'Examination Timetable Published',
      'message': 'The examination schedule has been published. Please ensure students revise thoroughly and arrive 15 minutes before the exam.',
      'department': 'Examination Cell',
    },
    {
      'label': 'Holiday',
      'type': 'warning',
      'priority': 'urgent',
      'category': 'urgent',
      'title': 'School Holiday Announcement',
      'message': 'Please be informed that the school will remain closed. Regular classes will resume on the next working day.',
      'department': 'Principal Office',
    },
    {
      'label': 'Fee Reminder',
      'type': 'warning',
      'priority': 'normal',
      'category': 'general',
      'title': 'Fee Payment Reminder',
      'message': 'This is a gentle reminder to clear pending school/PTA fees before the due date.',
      'department': 'Accounts Office',
    },
    {
      'label': 'Staff Meeting',
      'type': 'info',
      'priority': 'high',
      'category': 'duty',
      'title': 'Mandatory Staff Briefing',
      'message': 'All teaching staff are requested to attend a brief meeting after school hours.',
      'venue': 'Staff Room',
      'department': 'Principal Office',
    },
  ];
  
  // Class Parents selection state
  String _sendMode = 'all'; // 'all' or 'selected'
  List<Map<String, dynamic>> _classParents = [];
  final Set<String> _selectedParentIds = {};
  bool _isLoadingParents = false;
  String _parentSearchQuery = '';

  // Staff group selection state
  String _staffSendMode = 'all'; // 'all' or 'selected'
  List<Map<String, dynamic>> _staffRecipients = [];
  final Set<String> _selectedStaffIds = {};
  bool _isLoadingStaff = false;
  String _staffSearchQuery = '';

  bool _isSending = false;
  final NotificationService _notificationService = NotificationService();

  bool get _isStaffGroupType =>
      const ['class_teachers', 'teachers', 'all_staff'].contains(_recipientType);

  String get _staffGroupLabel {
    switch (_recipientType) {
      case 'class_teachers':
        return 'Class Teachers';
      case 'teachers':
        return 'Teachers';
      default:
        return 'All Staff';
    }
  }

  @override
  void initState() {
    super.initState();
    _parentSearchController.addListener(() {
      setState(() => _parentSearchQuery = _parentSearchController.text.toLowerCase());
    });
    _staffSearchController.addListener(() {
      setState(() => _staffSearchQuery = _staffSearchController.text.toLowerCase());
    });
    _titleController.addListener(() => setState(() {}));
    _messageController.addListener(() => setState(() {}));
  }

  void _applyTemplate(Map<String, String> tpl) {
    setState(() {
      _notificationType = tpl['type'] ?? 'info';
      _priority = tpl['priority'] ?? 'normal';
      _category = tpl['category'] ?? 'announcement';
      _titleController.text = tpl['title'] ?? '';
      _messageController.text = tpl['message'] ?? '';
      _venueController.text = tpl['venue'] ?? '';
      _departmentController.text = tpl['department'] ?? '';
      if ((tpl['venue'] ?? '').isNotEmpty || (tpl['department'] ?? '').isNotEmpty) {
        _showMoreDetails = true;
      }
    });
  }

  Future<void> _onStandardSelected(String? standard) async {
    setState(() {
      _selectedStandard = standard;
      _classParents = [];
      _selectedParentIds.clear();
    });
    if (standard == null || standard.isEmpty) return;
    setState(() => _isLoadingParents = true);
    try {
      final res = await _notificationService.getStandardParents(standard);
      final list = (res['parents'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mounted) {
        setState(() {
          _classParents = list;
          for (final p in list) {
            final id = (p['_id'] ?? p['id'] ?? p['key'])?.toString();
            if (id != null && id.isNotEmpty) _selectedParentIds.add(id);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        PopupNotification.showError(context, 'Failed to fetch standard parents: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoadingParents = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _linkController.dispose();
    _actionLabelController.dispose();
    _eventDateController.dispose();
    _eventTimeController.dispose();
    _expiresAtController.dispose();
    _venueController.dispose();
    _departmentController.dispose();
    _contactPhoneController.dispose();
    _fromController.dispose();
    _notesController.dispose();
    _parentSearchController.dispose();
    _staffSearchController.dispose();
    super.dispose();
  }

  Future<void> _fetchClassParents(String classId) async {
    setState(() {
      _isLoadingParents = true;
      _classParents = [];
      _selectedParentIds.clear();
    });

    try {
      final parents = await _notificationService.getClassParents(classId);
      if (mounted) {
        setState(() {
          _classParents = parents;
          for (final p in parents) {
            final id = p['_id']?.toString() ?? p['id']?.toString();
            if (id != null && id.isNotEmpty) {
              _selectedParentIds.add(id);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        PopupNotification.showError(context, 'Failed to fetch class parents: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingParents = false);
      }
    }
  }

  void _onClassSelected(String? classId) {
    if (classId == null || classId == _selectedClassId) return;
    setState(() {
      _selectedClassId = classId;
    });
    _fetchClassParents(classId);
  }

  Future<void> _fetchStaffRecipients(String group) async {
    setState(() {
      _isLoadingStaff = true;
      _staffRecipients = [];
      _selectedStaffIds.clear();
    });

    try {
      final list = await _notificationService.getStaffRecipients(group);
      if (mounted) {
        setState(() {
          _staffRecipients = list;
          for (final item in list) {
            final id = item['_id']?.toString();
            if (id != null && id.isNotEmpty) {
              _selectedStaffIds.add(id);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        PopupNotification.showError(context, 'Failed to fetch staff recipients: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingStaff = false);
      }
    }
  }

  Future<void> _sendNotification() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_recipientType == 'class' && _selectedClassId == null) {
      PopupNotification.showError(context, 'Please select a class');
      return;
    }

    if (_recipientType == 'class' && _sendMode == 'selected' && _selectedParentIds.isEmpty) {
      PopupNotification.showError(context, 'Please select at least one parent');
      return;
    }

    if (_recipientType == 'standard' && (_selectedStandard == null || _selectedStandard!.isEmpty)) {
      PopupNotification.showError(context, 'Please select a standard');
      return;
    }

    if (_recipientType == 'standard' && _sendMode == 'selected' && _selectedParentIds.isEmpty) {
      PopupNotification.showError(context, 'Please select at least one parent');
      return;
    }

    if (_isStaffGroupType && _staffSendMode == 'selected' && _selectedStaffIds.isEmpty) {
      PopupNotification.showError(context, 'Please select at least one recipient');
      return;
    }

    if (_recipientType == 'user' && _selectedUser == null) {
      PopupNotification.showError(context, 'Please select a recipient');
      return;
    }

    setState(() => _isSending = true);
    
    try {
      final extraData = <String, dynamic>{
        'priority': _priority,
        'category': _category,
      };
      if (_linkController.text.trim().isNotEmpty) {
        extraData['link'] = _linkController.text.trim();
      }
      if (_actionLabelController.text.trim().isNotEmpty) {
        extraData['actionLabel'] = _actionLabelController.text.trim();
      }
      if (_eventDateController.text.trim().isNotEmpty) {
        extraData['eventDate'] = _eventDateController.text.trim();
      }
      if (_eventTimeController.text.trim().isNotEmpty) {
        extraData['eventTime'] = _eventTimeController.text.trim();
      }
      if (_expiresAtController.text.trim().isNotEmpty) {
        extraData['expiresAt'] = _expiresAtController.text.trim();
      }
      if (_venueController.text.trim().isNotEmpty) {
        extraData['venue'] = _venueController.text.trim();
      }
      if (_departmentController.text.trim().isNotEmpty) {
        extraData['department'] = _departmentController.text.trim();
      }
      if (_contactPhoneController.text.trim().isNotEmpty) {
        extraData['contactPhone'] = _contactPhoneController.text.trim();
      }
      if (_fromController.text.trim().isNotEmpty) {
        extraData['from'] = _fromController.text.trim();
      }
      if (_notesController.text.trim().isNotEmpty) {
        extraData['additionalNotes'] = _notesController.text.trim();
      }

      final payload = <String, dynamic>{
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'type': _notificationType,
        'data': extraData,
      };

      if (_recipientType == 'class') {
        if (_sendMode == 'all') {
          await _notificationService.sendToClass(_selectedClassId!, payload);
        } else {
          for (final parentId in _selectedParentIds) {
            await _notificationService.sendToUser(parentId, payload);
          }
        }
      } else if (_recipientType == 'standard') {
        if (_sendMode == 'all') {
          await _notificationService.sendToStandard(_selectedStandard!, payload);
        } else {
          for (final parentId in _selectedParentIds) {
            await _notificationService.sendToUser(parentId, {
              ...payload,
              'data': {
                ...extraData,
                'targetGroup': 'standard_parents',
                'standard': _selectedStandard,
              },
            });
          }
        }
      } else if (_isStaffGroupType) {
        final staffPayload = <String, dynamic>{
          ...payload,
          if (_staffSendMode == 'selected') 'userIds': _selectedStaffIds.toList(),
        };
        await _notificationService.sendToStaffGroup(_recipientType, staffPayload);
      } else if (_recipientType == 'user') {
        await _notificationService.sendToUser(_selectedUser!.id, payload);
      }

      if (mounted) {
        PopupNotification.showSuccess(context, 'Notification sent successfully');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        PopupNotification.showError(context, 'Failed to send notification: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        title: 'Send Notification',
        showBackButton: true,
      ),
      body: StoreConnector<AppState, _SendNotificationVM>(
        converter: (store) {
          final isStaff = store.state.auth.user?.role == 'staff';
          final availableClasses = isStaff
              ? store.state.classes.teacherClasses
              : store.state.classes.classes;
          return _SendNotificationVM(
            isStaff: isStaff,
            role: store.state.auth.user?.role ?? 'parent',
            availableClasses: availableClasses,
          );
        },
        builder: (context, vm) {
          final filteredParents = _classParents.where((p) {
            if (_parentSearchQuery.isEmpty) return true;
            final pName = (p['name'] ?? '').toString().toLowerCase();
            final pEmail = (p['email'] ?? '').toString().toLowerCase();
            final sNames = (p['studentNames'] as List? ?? []).join(' ').toLowerCase();
            return pName.contains(_parentSearchQuery) ||
                pEmail.contains(_parentSearchQuery) ||
                sNames.contains(_parentSearchQuery);
          }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (vm.isStaff) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.shield_outlined, color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'As a staff member, you can send notifications to parents of students in your assigned classes.',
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
                  ],

                  // Quick Templates
                  const Text(
                    'Quick Templates',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _quickTemplates.map((tpl) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            avatar: Icon(Icons.auto_awesome, size: 14, color: AppTheme.primaryColor),
                            label: Text(tpl['label']!, style: const TextStyle(fontSize: 12)),
                            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.08),
                            side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                            onPressed: () => _applyTemplate(tpl),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Notification Type
                  const Text(
                    'Notification Type',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTypeChip('Information', 'info', Icons.info_outline),
                      _buildTypeChip('Success', 'success', Icons.check_circle_outline),
                      _buildTypeChip('Warning', 'warning', Icons.warning_amber_outlined),
                      _buildTypeChip('Error', 'error', Icons.error_outline),
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  // Title
                  CustomTextField(
                    controller: _titleController,
                    label: 'Title',
                    prefixIcon: Icons.title,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Title is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Message
                  TextFormField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Message',
                      hintText: 'Type your message here...',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Message is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Link & Action Label (Optional)
                  CustomTextField(
                    controller: _linkController,
                    label: 'Link (Optional)',
                    prefixIcon: Icons.link,
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: _actionLabelController,
                    label: 'Action Button Label (Optional, e.g. View Timetable)',
                    prefixIcon: Icons.touch_app_outlined,
                  ),
                  const SizedBox(height: 16),

                  // Priority & Category
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _priority,
                          decoration: InputDecoration(
                            labelText: 'Priority',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.grey[100],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'normal', child: Text('Normal')),
                            DropdownMenuItem(value: 'high', child: Text('High')),
                            DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                          ],
                          onChanged: (v) => setState(() => _priority = v ?? 'normal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _category,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.grey[100],
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'announcement', child: Text('Announcement')),
                            DropdownMenuItem(value: 'general', child: Text('General')),
                            DropdownMenuItem(value: 'exam', child: Text('Exam')),
                            DropdownMenuItem(value: 'attendance', child: Text('Attendance')),
                            DropdownMenuItem(value: 'duty', child: Text('Duty')),
                            DropdownMenuItem(value: 'event', child: Text('Event')),
                            DropdownMenuItem(value: 'urgent', child: Text('Urgent Alert')),
                          ],
                          onChanged: (v) => setState(() => _category = v ?? 'announcement'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Collapsible More Details
                  InkWell(
                    onTap: () => setState(() => _showMoreDetails = !_showMoreDetails),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.tune, size: 18, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'More Details (Date, Time, Expiry, Venue, Dept, Contact)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Icon(
                            _showMoreDetails ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                            color: Colors.grey[700],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showMoreDetails) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _eventDateController,
                            label: 'Event Date (YYYY-MM-DD)',
                            prefixIcon: Icons.event,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CustomTextField(
                            controller: _eventTimeController,
                            label: 'Event Time (e.g. 10:30 AM)',
                            prefixIcon: Icons.access_time,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _expiresAtController,
                            label: 'Expires On (YYYY-MM-DD)',
                            prefixIcon: Icons.hourglass_bottom,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CustomTextField(
                            controller: _venueController,
                            label: 'Venue (Optional)',
                            prefixIcon: Icons.location_on_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _departmentController,
                            label: 'Department (Optional)',
                            prefixIcon: Icons.apartment_outlined,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CustomTextField(
                            controller: _contactPhoneController,
                            label: 'Contact Phone (Optional)',
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _fromController,
                      label: 'Sender Display Name (Optional)',
                      prefixIcon: Icons.person_outline,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Additional Notes (Optional)',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  
                  const Divider(),
                  const SizedBox(height: 16),
                  
                  // Recipient Section
                  const Text(
                    'Recipient Target',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  
                  // Recipient Target Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildRecipientChip('Class Parents', 'class', Icons.school_outlined),
                      _buildRecipientChip('Standard Parents', 'standard', Icons.layers_outlined),
                      _buildRecipientChip('Class Teachers', 'class_teachers', Icons.supervisor_account_outlined),
                      _buildRecipientChip('Teachers', 'teachers', Icons.groups_outlined),
                      _buildRecipientChip('All Staff', 'all_staff', Icons.badge_outlined),
                      _buildRecipientChip('Specific User', 'user', Icons.person_outline),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Recipient Selection based on type
                  if (_recipientType == 'standard') ...[
                    Builder(
                      builder: (context) {
                        final standards = vm.availableClasses
                            .map((c) => RegExp(r'\d+').firstMatch(c.name)?.group(0) ?? c.name)
                            .toSet()
                            .toList()
                          ..sort((a, b) => (int.tryParse(a) ?? 999).compareTo(int.tryParse(b) ?? 999));
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButtonFormField<String>(
                              value: standards.contains(_selectedStandard) ? _selectedStandard : null,
                              decoration: const InputDecoration(
                                labelText: 'Select Standard',
                                border: InputBorder.none,
                              ),
                              items: standards
                                  .map((std) => DropdownMenuItem<String>(
                                        value: std,
                                        child: Text('Standard $std (All Divisions)'),
                                      ))
                                  .toList(),
                              onChanged: _onStandardSelected,
                            ),
                          ),
                        );
                      },
                    ),
                    if (_selectedStandard != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.groups_outlined, size: 16),
                                  SizedBox(width: 6),
                                  Text('All Parents'),
                                ],
                              ),
                              selected: _sendMode == 'all',
                              onSelected: (val) {
                                if (val) setState(() => _sendMode = 'all');
                              },
                              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ChoiceChip(
                              label: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.checklist, size: 16),
                                  SizedBox(width: 6),
                                  Text('Select Parents'),
                                ],
                              ),
                              selected: _sendMode == 'selected',
                              onSelected: (val) {
                                if (val) setState(() => _sendMode = 'selected');
                              },
                              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_isLoadingParents)
                        const Padding(padding: EdgeInsets.all(20), child: LoadingWidget())
                      else if (_sendMode == 'selected') ...[
                        Text(
                          'Selected: ${_selectedParentIds.length} / ${_classParents.length}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          constraints: const BoxConstraints(maxHeight: 240),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: filteredParents.length,
                            separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[200]),
                            itemBuilder: (context, index) {
                              final p = filteredParents[index];
                              final parentId = (p['_id'] ?? p['id'] ?? p['key'])?.toString() ?? '';
                              final parentName = (p['name'] ?? 'Parent').toString();
                              final studentNamesText = (p['studentNames'] as List? ?? []).join(', ');
                              return CheckboxListTile(
                                value: _selectedParentIds.contains(parentId),
                                activeColor: AppTheme.primaryColor,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedParentIds.add(parentId);
                                    } else {
                                      _selectedParentIds.remove(parentId);
                                    }
                                  });
                                },
                                title: Text(parentName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                subtitle: studentNamesText.isNotEmpty
                                    ? Text(studentNamesText, style: TextStyle(fontSize: 11, color: Colors.grey[600]))
                                    : null,
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ] else if (_recipientType == 'class') ...[
                    // Select Class Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButtonFormField<String>(
                          value: _selectedClassId,
                          decoration: const InputDecoration(
                            labelText: 'Select Class',
                            border: InputBorder.none,
                          ),
                          items: vm.availableClasses.map((c) {
                            final label = c.displayName ?? '${c.name}${c.section != null ? ' - ${c.section}' : ''}';
                            return DropdownMenuItem<String>(
                              value: c.id,
                              child: Text(label),
                            );
                          }).toList(),
                          onChanged: _onClassSelected,
                        ),
                      ),
                    ),
                    
                    if (_selectedClassId != null) ...[
                      const SizedBox(height: 16),
                      // Send Mode Radio Buttons (All vs Selected Parents)
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.groups_outlined, size: 16),
                                  SizedBox(width: 6),
                                  Text('All Parents'),
                                ],
                              ),
                              selected: _sendMode == 'all',
                              onSelected: (val) {
                                if (val) setState(() => _sendMode = 'all');
                              },
                              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                              labelStyle: TextStyle(
                                color: _sendMode == 'all' ? AppTheme.primaryColor : Colors.grey[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ChoiceChip(
                              label: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.checklist_rounded, size: 16),
                                  SizedBox(width: 6),
                                  Text('Selected Parents'),
                                ],
                              ),
                              selected: _sendMode == 'selected',
                              onSelected: (val) {
                                if (val) setState(() => _sendMode = 'selected');
                              },
                              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                              labelStyle: TextStyle(
                                color: _sendMode == 'selected' ? AppTheme.primaryColor : Colors.grey[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      if (_isLoadingParents)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: LoadingWidget(),
                        )
                      else if (_sendMode == 'selected') ...[
                        // Search parents / students
                        TextField(
                          controller: _parentSearchController,
                          decoration: InputDecoration(
                            hintText: 'Search parent or student name...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.grey[100],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Select All / Deselect All header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Selected: ${_selectedParentIds.length} / ${_classParents.length}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (_selectedParentIds.length == _classParents.length) {
                                    _selectedParentIds.clear();
                                  } else {
                                    for (final p in _classParents) {
                                      final id = (p['_id'] ?? p['id'] ?? p['key'])?.toString();
                                      if (id != null) _selectedParentIds.add(id);
                                    }
                                  }
                                });
                              },
                              child: Text(
                                _selectedParentIds.length == _classParents.length
                                    ? 'Deselect All'
                                    : 'Select All',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Parents List with Student Name Badges
                        if (filteredParents.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(
                              child: Text('No parents found for this class',
                                  style: TextStyle(color: Colors.grey)),
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[200]!),
                            ),
                            constraints: const BoxConstraints(maxHeight: 280),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: filteredParents.length,
                              separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[200]),
                              itemBuilder: (context, index) {
                                final p = filteredParents[index];
                                final parentId = (p['_id'] ?? p['id'] ?? p['key'])?.toString() ?? '';
                                final parentName = (p['name'] ?? 'Parent').toString();
                                final studentNamesList = (p['studentNames'] as List? ?? []);
                                final studentNamesText = studentNamesList.join(', ');
                                final isChecked = _selectedParentIds.contains(parentId);

                                return CheckboxListTile(
                                  value: isChecked,
                                  activeColor: AppTheme.primaryColor,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedParentIds.add(parentId);
                                      } else {
                                        _selectedParentIds.remove(parentId);
                                      }
                                    });
                                  },
                                  title: Text(
                                    parentName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (studentNamesText.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Student: $studentNamesText',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.primaryColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if ((p['phone'] ?? '').toString().isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          p['phone'].toString(),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ],
                  ] else if (_isStaffGroupType) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text('All $_staffGroupLabel', overflow: TextOverflow.ellipsis),
                            selected: _staffSendMode == 'all',
                            onSelected: (selected) {
                              if (selected) setState(() => _staffSendMode = 'all');
                            },
                            selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                            checkmarkColor: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: Text('Selected (${_selectedStaffIds.length})', overflow: TextOverflow.ellipsis),
                            selected: _staffSendMode == 'selected',
                            onSelected: (selected) {
                              if (selected) setState(() => _staffSendMode = 'selected');
                            },
                            selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                            checkmarkColor: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_isLoadingStaff)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: LoadingWidget()),
                      )
                    else if (_staffSendMode == 'all')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                        ),
                        child: Text(
                          'Notification will be sent to all $_staffGroupLabel (${_staffRecipients.length} recipients).',
                          style: TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.w500),
                        ),
                      )
                    else ...[
                      TextField(
                        controller: _staffSearchController,
                        decoration: InputDecoration(
                          hintText: 'Search by name, role, or class...',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (context) {
                          final filteredStaff = _staffRecipients.where((s) {
                            if (_staffSearchQuery.isEmpty) return true;
                            final name = (s['name'] ?? '').toString().toLowerCase();
                            final role = (s['role'] ?? '').toString().toLowerCase();
                            final classes = (s['classes'] as List? ?? []).join(' ').toLowerCase();
                            return name.contains(_staffSearchQuery) ||
                                role.contains(_staffSearchQuery) ||
                                classes.contains(_staffSearchQuery);
                          }).toList();

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[200]!),
                            ),
                            constraints: const BoxConstraints(maxHeight: 280),
                            child: filteredStaff.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Center(child: Text('No recipients found')),
                                  )
                                : ListView.separated(
                                    shrinkWrap: true,
                                    itemCount: filteredStaff.length,
                                    separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[200]),
                                    itemBuilder: (context, index) {
                                      final s = filteredStaff[index];
                                      final uid = s['_id']?.toString() ?? '';
                                      final classes = (s['classes'] as List? ?? []).join(', ');
                                      final roleLabel = (s['role'] ?? 'staff').toString().replaceAll('_', ' ');
                                      return CheckboxListTile(
                                        value: _selectedStaffIds.contains(uid),
                                        activeColor: AppTheme.primaryColor,
                                        onChanged: (val) {
                                          setState(() {
                                            if (val == true) {
                                              _selectedStaffIds.add(uid);
                                            } else {
                                              _selectedStaffIds.remove(uid);
                                            }
                                          });
                                        },
                                        title: Text(
                                          s['name']?.toString() ?? 'Staff',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                        ),
                                        subtitle: Text(
                                          classes.isNotEmpty ? 'Class Teacher: $classes' : roleLabel,
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                      );
                                    },
                                  ),
                          );
                        },
                      ),
                    ],
                  ] else ...[
                    UserSearchSelect(
                      onSelect: (user) => setState(() => _selectedUser = user),
                      selectedUser: _selectedUser,
                      label: vm.isStaff ? 'Search Parent' : 'Search User',
                      placeholder: vm.isStaff ? 'Search parent by name or email...' : 'Search user by name or email...',
                    ),
                  ],
                  
                  // Live Preview Card
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey[200]!),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.visibility_outlined, size: 15, color: AppTheme.primaryColor),
                            const SizedBox(width: 6),
                            Text(
                              'LIVE PREVIEW',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_notificationType.toUpperCase()} • ${_priority.toUpperCase()}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _titleController.text.trim().isEmpty
                              ? 'Notification Title'
                              : _titleController.text.trim(),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _messageController.text.trim().isEmpty
                              ? 'Your message preview will appear here...'
                              : _messageController.text.trim(),
                          style: TextStyle(fontSize: 13, color: Colors.grey[700], height: 1.4),
                        ),
                      ],
                    ),
                  ),

                  // Send Button with full width and bottom padding
                  Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 60),
                    child: CustomButton(
                      text: 'Send Notification',
                      isFullWidth: true,
                      icon: Icons.send_rounded,
                      onPressed: _sendNotification,
                      isLoading: _isSending,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTypeChip(String label, String value, IconData icon) {
    final isSelected = _notificationType == value;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _notificationType = value);
      },
      backgroundColor: Colors.grey[200],
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
      checkmarkColor: AppTheme.primaryColor,
    );
  }

  Widget _buildRecipientChip(String label, String value, IconData icon) {
    final isSelected = _recipientType == value;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isSelected ? Colors.white : Colors.grey[700],
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[800],
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
      selected: isSelected,
      selectedColor: AppTheme.primaryColor,
      backgroundColor: Colors.grey[100],
      showCheckmark: false,
      onSelected: (selected) {
        if (!selected) return;
        setState(() {
          _recipientType = value;
          _staffSendMode = 'all';
        });
        if (const ['class_teachers', 'teachers', 'all_staff'].contains(value)) {
          _fetchStaffRecipients(value);
        }
      },
    );
  }
}

class _SendNotificationVM {
  final bool isStaff;
  final String role;
  final List<ClassModel> availableClasses;

  _SendNotificationVM({
    required this.isStaff,
    required this.role,
    required this.availableClasses,
  });
}