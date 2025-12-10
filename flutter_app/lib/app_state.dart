import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class AppConfig {
  final String appName;
  final int defaultOffsetMinutes;
  final List<Tile> tiles;

  AppConfig({
    required this.appName,
    required this.defaultOffsetMinutes,
    required this.tiles,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      appName: json['appName'] ?? 'Events App',
      defaultOffsetMinutes: json['notification']?['defaultOffsetMinutes'] ?? 5,
      tiles: (json['tiles'] as List<dynamic>?)
              ?.map((t) => Tile.fromJson(t))
              .toList() ??
          [],
    );
  }

  static Future<AppConfig> loadFromAsset(String path) async {
    final raw = await rootBundle.loadString(path);
    return AppConfig.fromJson(json.decode(raw));
  }
}

class Tile {
  final String id;
  final String type;
  final String title;
  final String description;
  final String icon;
  final List<Event> events;

  Tile({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.icon,
    required this.events,
  });

  factory Tile.fromJson(Map<String, dynamic> json) {
    return Tile(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      icon: json['icon'] ?? '📌',
      events: (json['events'] as List<dynamic>?)
              ?.map((e) => Event.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class Event {
  final String id;
  final String title;
  final String startTime;
  final String timezone;

  Event({
    required this.id,
    required this.title,
    required this.startTime,
    required this.timezone,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      startTime: json['startTime'] ?? '',
      timezone: json['timezone'] ?? 'UTC',
    );
  }
}

class Subscription {
  final String id;
  final String tileId;
  final String userId;
  final DateTime subscribedAt;

  Subscription({
    required this.id,
    required this.tileId,
    required this.userId,
    required this.subscribedAt,
  });
}

class Settings {
  String email;
  bool enableEmailNotifications;

  Settings({
    this.email = '',
    this.enableEmailNotifications = false,
  });
}

class AppState extends ChangeNotifier {
  final AppConfig config;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final List<Subscription> _subscriptions = [];
  final Settings settings = Settings();

  List<Subscription> get subscriptions => List.unmodifiable(_subscriptions);

  AppState(this.config) {
    _initNotifications();
    tz.initializeTimeZones();
  }

  Future<void> _initNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();

    await _notifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // Create Android notification channel
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'events',
            'Wydarzenia',
            importance: Importance.max,
            description: 'Powiadomienia o nadchodzących wydarzeniach',
          ),
        );
  }

  bool isSubscribed(String tileId) {
    return _subscriptions.any((s) => s.tileId == tileId);
  }

  void updateSettings({String? email, bool? enableEmailNotifications}) {
    if (email != null) settings.email = email;
    if (enableEmailNotifications != null) {
      settings.enableEmailNotifications = enableEmailNotifications;
    }
    notifyListeners();
  }

  Future<void> _sendEmailNotification(Event event, Tile tile) async {
    if (!settings.enableEmailNotifications || settings.email.isEmpty) {
      return;
    }

    // Mock email sending - w produkcji użyj API backendu lub serwisu email
    debugPrint('📧 Sending email to: ${settings.email}');
    debugPrint('   Subject: ${tile.icon} ${event.title}');
    debugPrint('   Body: Wydarzenie rozpocznie się za ${config.defaultOffsetMinutes} minut');
    
    // Tutaj dodaj rzeczywiste wysyłanie emaili przez API:
    // await http.post('https://your-api.com/send-email', body: {...});
  }

  Future<void> subscribe(String userId, String tileId) async {
    if (isSubscribed(tileId)) return;

    final tile = config.tiles.firstWhere((t) => t.id == tileId);
    final sub = Subscription(
      id: 'sub_${DateTime.now().millisecondsSinceEpoch}',
      tileId: tileId,
      userId: userId,
      subscribedAt: DateTime.now(),
    );

    _subscriptions.add(sub);
    notifyListeners();

    // Schedule notifications for all events in this tile
    for (final event in tile.events) {
      await _scheduleNotification(event, tile);
      await _sendEmailNotification(event, tile);
    }
  }

  Future<void> unsubscribe(String tileId) async {
    _subscriptions.removeWhere((s) => s.tileId == tileId);
    notifyListeners();

    // Cancel scheduled notifications for this tile
    final tile = config.tiles.firstWhere((t) => t.id == tileId);
    for (final event in tile.events) {
      await _notifications.cancel(event.id.hashCode);
    }
  }

  Future<void> _scheduleNotification(Event event, Tile tile) async {
    try {
      final startTime = DateTime.parse(event.startTime).toUtc();
      final notificationTime =
          startTime.subtract(Duration(minutes: config.defaultOffsetMinutes));

      if (notificationTime.isBefore(DateTime.now().toUtc())) {
        // Event already passed or notification time passed
        return;
      }

      final location = tz.getLocation(event.timezone);
      final scheduledDate = tz.TZDateTime.from(notificationTime, location);

      await _notifications.zonedSchedule(
        event.id.hashCode,
        '${tile.icon} ${event.title}',
        'Rozpocznie się za ${config.defaultOffsetMinutes} minut',
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'events',
            'Wydarzenia',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }
}
