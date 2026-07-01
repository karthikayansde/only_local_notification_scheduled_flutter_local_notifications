import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize timezone
  tz.initializeTimeZones();
  // Use local timezone without flutter_native_timezone
  final String localTimezone = _getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(localTimezone));

  // Initialize notifications
  await NotificationService().init();

  runApp(const MyApp());
}

/// Get local timezone - fallback method without flutter_native_timezone
String _getLocalTimezone() {
  try {
    final DateTime now = DateTime.now();
    final Duration offset = now.timeZoneOffset;

    // Try to get timezone from available list
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == offset) {
        return location.name;
      }
    }
  } catch (e) {
    debugPrint('Error getting timezone: $e');
  }

  // Fallback to UTC
  return 'UTC';
}

/// MAIN APP
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notification Scheduler',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

/// HOME SCREEN
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  TimeOfDay? _selectedTime;
  final List<ScheduledNotificationItem> _scheduledNotifications = [];

  @override
  void initState() {
    super.initState();
  }

  /// PICK TIME
  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  /// SCHEDULE NOTIFICATION
  Future<void> _scheduleNotification() async {
    if (_selectedTime == null) {
      _showSnackBar('Please select a time first');
      return;
    }

    final now = DateTime.now();
    var scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    // If the time has already passed today, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    try {
      await NotificationService().scheduleNotificationAtTime(
        id: _scheduledNotifications.length,
        title: 'Scheduled Alarm',
        body: 'This is your scheduled notification',
        scheduledDate: scheduledDate,
      );

      // Add to list
      setState(() {
        _scheduledNotifications.add(
          ScheduledNotificationItem(
            id: _scheduledNotifications.length,
            time: _selectedTime!,
            title: 'Scheduled Alarm',
            scheduledDate: scheduledDate,
          ),
        );
        _selectedTime = null; // Reset time picker
      });

      _showSnackBar('Notification scheduled for ${_selectedTime?.format(context)}');
    } catch (e) {
      _showSnackBar('Error scheduling notification: $e');
    }
  }

  /// SHOW SNACKBAR
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// CANCEL NOTIFICATION
  Future<void> _cancelNotification(int id) async {
    await NotificationService().cancelNotification(id);
    setState(() {
      _scheduledNotifications.removeWhere((item) => item.id == id);
    });
    _showSnackBar('Notification cancelled');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Scheduler'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // TIME PICKER SECTION
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Time for Notification',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _selectedTime != null
                                  ? _selectedTime!.format(context)
                                  : 'No time selected',
                              style: TextStyle(
                                fontSize: 16,
                                color: _selectedTime != null
                                    ? Colors.black
                                    : Colors.grey[500],
                              ),
                            ),
                            IconButton(
                              onPressed: _pickTime,
                              icon: const Icon(Icons.access_time),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _scheduleNotification,
                        icon: const Icon(Icons.notifications_active),
                        label: const Text('Schedule Notification'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // SCHEDULED NOTIFICATIONS LIST
              if (_scheduledNotifications.isNotEmpty) ...[
                const Text(
                  'Scheduled Notifications',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _scheduledNotifications.length,
                  itemBuilder: (context, index) {
                    final notification = _scheduledNotifications[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.schedule),
                        title: Text(notification.title),
                        subtitle: Text(
                          'Scheduled for ${notification.scheduledDate.toString().split('.')[0]}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _cancelNotification(notification.id);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ] else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text(
                      'No notifications scheduled yet',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// SCHEDULED NOTIFICATION ITEM MODEL
class ScheduledNotificationItem {
  final int id;
  final TimeOfDay time;
  final String title;
  final DateTime scheduledDate;

  ScheduledNotificationItem({
    required this.id,
    required this.time,
    required this.title,
    required this.scheduledDate,
  });
}

/// NOTIFICATION SERVICE
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  /// INITIALIZE
  Future<void> init() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification tapped: ${response.payload}');
      },
    );

    await _requestPermissions();
  }

  /// REQUEST PERMISSIONS
  Future<void> _requestPermissions() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      // Request notification permission (Android 13+)
      final isGranted = await androidImpl.requestNotificationsPermission();
      if (isGranted != null && isGranted) {
        debugPrint('Notification permission granted');
      }

      // Request exact alarm permission
      final isExactAlarmGranted = await androidImpl.requestExactAlarmsPermission();
      if (isExactAlarmGranted != null && isExactAlarmGranted) {
        debugPrint('Exact alarm permission granted');
      }
    }
  }

  /// SHOW INSTANT NOTIFICATION
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'instant_channel',
      'Instant Notifications',
      channelDescription: 'Channel for instant notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );

    debugPrint('Instant notification shown: $title');
  }

  /// SCHEDULE NOTIFICATION AT SPECIFIC TIME
  Future<void> scheduleNotificationAtTime({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    final tz.TZDateTime tzScheduledDate = tz.TZDateTime.from(
      scheduledDate,
      tz.local,
    );

    const androidDetails = AndroidNotificationDetails(
      'scheduled_channel',
      'Scheduled Notifications',
      channelDescription: 'Channel for scheduled notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true, // Shows as alarm-like full screen
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzScheduledDate,
        notificationDetails: platformDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      debugPrint('Notification scheduled for $tzScheduledDate');
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
      rethrow;
    }
  }

  /// CANCEL NOTIFICATION
  Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id: id);
    debugPrint('Notification $id cancelled');
  }

  /// CANCEL ALL NOTIFICATIONS
  Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
    debugPrint('All notifications cancelled');
  }

  /// GET PENDING NOTIFICATIONS
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _plugin.pendingNotificationRequests();
  }
}