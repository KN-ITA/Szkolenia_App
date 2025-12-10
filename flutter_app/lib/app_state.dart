import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'matches_api_service.dart';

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

class Team {
  final String id;
  final String name;
  final String logo;
  final List<Event> events;

  Team({
    required this.id,
    required this.name,
    required this.logo,
    required this.events,
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      logo: json['logo'] ?? '⚽',
      events: (json['events'] as List<dynamic>?)
              ?.map((e) => Event.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class Tile {
  final String id;
  final String type;
  final String title;
  final String description;
  final String icon;
  final List<Event> events;
  final bool isExpandable;
  final List<Team> teams;

  Tile({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.icon,
    required this.events,
    this.isExpandable = false,
    this.teams = const [],
  });

  factory Tile.fromJson(Map<String, dynamic> json) {
    return Tile(
      id: json['id'] ?? '',
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      icon: json['icon'] ?? '📌',
      isExpandable: json['isExpandable'] ?? false,
      events: (json['events'] as List<dynamic>?)
              ?.map((e) => Event.fromJson(e))
              .toList() ??
          [],
      teams: (json['teams'] as List<dynamic>?)
              ?.map((t) => Team.fromJson(t))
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
  final String? teamId;

  Subscription({
    required this.id,
    required this.tileId,
    required this.userId,
    required this.subscribedAt,
    this.teamId,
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
  final MatchesApiService _apiService = MatchesApiService();
  
  // Cache meczów: teamId -> (events, timestamp)
  final Map<String, ({List<Event> events, DateTime fetchedAt})> _matchesCache = {};
  
  // Cache ważny przez 1 godzinę
  static const _cacheValidityDuration = Duration(hours: 1);

  List<Subscription> get subscriptions => List.unmodifiable(_subscriptions);

  AppState(this.config) {
    _initNotifications();
    tz.initializeTimeZones();
    _loadSubscriptionsAndRefresh();
  }

  /// Ładuje subskrypcje z persistent storage i odświeża mecze
  Future<void> _loadSubscriptionsAndRefresh() async {
    await _loadSubscriptions();
    await _autoRefreshOnStartup();
  }

  /// Automatyczne odświeżanie meczów przy starcie aplikacji
  Future<void> _autoRefreshOnStartup() async {
    // Poczekaj chwilę żeby UI się załadowało
    await Future.delayed(const Duration(milliseconds: 500));
    
    final teamSubscriptions = _subscriptions.where((s) => s.teamId != null);
    
    if (teamSubscriptions.isEmpty) {
      debugPrint('ℹ️ No team subscriptions - skipping auto-refresh');
      return;
    }
    
    debugPrint('🔄 Auto-refreshing matches on startup...');
    await refreshAllTeamMatches();
  }

  /// Zapisuje subskrypcje do persistent storage
  Future<void> _saveSubscriptions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final subsJson = _subscriptions.map((s) => {
        'id': s.id,
        'tileId': s.tileId,
        'userId': s.userId,
        'subscribedAt': s.subscribedAt.toIso8601String(),
        'teamId': s.teamId,
      }).toList();
      
      await prefs.setString('subscriptions', json.encode(subsJson));
      debugPrint('💾 Saved ${_subscriptions.length} subscriptions');
    } catch (e) {
      debugPrint('❌ Error saving subscriptions: $e');
    }
  }

  /// Ładuje subskrypcje z persistent storage
  Future<void> _loadSubscriptions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final subsJson = prefs.getString('subscriptions');
      
      if (subsJson == null) {
        debugPrint('ℹ️ No saved subscriptions found');
        return;
      }
      
      final List<dynamic> decoded = json.decode(subsJson);
      _subscriptions.clear();
      
      for (final item in decoded) {
        _subscriptions.add(Subscription(
          id: item['id'],
          tileId: item['tileId'],
          userId: item['userId'],
          subscribedAt: DateTime.parse(item['subscribedAt']),
          teamId: item['teamId'],
        ));
      }
      
      debugPrint('💾 Loaded ${_subscriptions.length} subscriptions');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error loading subscriptions: $e');
    }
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
    return _subscriptions.any((s) => s.tileId == tileId && s.teamId == null);
  }

  bool isTeamSubscribed(String tileId, String teamId) {
    return _subscriptions.any((s) => s.tileId == tileId && s.teamId == teamId);
  }

  /// Pobiera mecze dla drużyny (z cache lub API)
  Future<List<Event>> fetchTeamMatches(String teamId, {bool forceRefresh = false}) async {
    // Sprawdź cache
    if (!forceRefresh && _matchesCache.containsKey(teamId)) {
      final cached = _matchesCache[teamId]!;
      final age = DateTime.now().difference(cached.fetchedAt);
      
      if (age < _cacheValidityDuration) {
        debugPrint('📦 Using cached matches for team: $teamId');
        return cached.events;
      }
    }

    // Pobierz z API
    debugPrint('🌐 Fetching matches from API for team: $teamId');
    try {
      final events = await _apiService.fetchUpcomingMatches(teamId);
      
      // Zapisz w cache
      _matchesCache[teamId] = (events: events, fetchedAt: DateTime.now());
      
      return events;
    } catch (e) {
      debugPrint('❌ Error fetching matches for $teamId: $e');
      
      // Jeśli błąd i mamy stary cache - użyj go
      if (_matchesCache.containsKey(teamId)) {
        debugPrint('⚠️ Using stale cache due to error');
        return _matchesCache[teamId]!.events;
      }
      
      return [];
    }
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
    await _saveSubscriptions();
    notifyListeners();

    // Schedule notifications for all events in this tile
    for (final event in tile.events) {
      await _scheduleNotification(event, tile);
      await _sendEmailNotification(event, tile);
    }
  }

  Future<void> subscribeToTeam(String userId, String tileId, String teamId) async {
    if (isTeamSubscribed(tileId, teamId)) return;

    final tile = config.tiles.firstWhere((t) => t.id == tileId);
    
    final sub = Subscription(
      id: 'sub_${DateTime.now().millisecondsSinceEpoch}',
      tileId: tileId,
      userId: userId,
      subscribedAt: DateTime.now(),
      teamId: teamId,
    );

    _subscriptions.add(sub);
    await _saveSubscriptions();
    notifyListeners();

    // Pobierz mecze dynamicznie z API
    final matches = await fetchTeamMatches(teamId);
    debugPrint('✅ Subscribed to team $teamId - found ${matches.length} upcoming matches');
    
    // Wypisz szczegóły meczów
    if (matches.isNotEmpty) {
      debugPrint('📅 Nadchodzące mecze:');
      for (var i = 0; i < matches.length; i++) {
        final event = matches[i];
        final matchDate = DateTime.parse(event.startTime);
        final formattedDate = '${matchDate.day}.${matchDate.month}.${matchDate.year} ${matchDate.hour}:${matchDate.minute.toString().padLeft(2, '0')}';
        debugPrint('   ${i + 1}. ${event.title} - $formattedDate');
      }
    }

    // Zaplanuj powiadomienia dla wszystkich meczów
    for (final event in matches) {
      await _scheduleNotification(event, tile);
      await _sendEmailNotification(event, tile);
    }
  }

  Future<void> unsubscribe(String tileId) async {
    _subscriptions.removeWhere((s) => s.tileId == tileId && s.teamId == null);
    await _saveSubscriptions();
    notifyListeners();

    // Cancel scheduled notifications for this tile
    final tile = config.tiles.firstWhere((t) => t.id == tileId);
    for (final event in tile.events) {
      await _notifications.cancel(event.id.hashCode);
    }
  }

  Future<void> unsubscribeFromTeam(String tileId, String teamId) async {
    _subscriptions.removeWhere((s) => s.tileId == tileId && s.teamId == teamId);
    await _saveSubscriptions();
    notifyListeners();

    // Anuluj zaplanowane powiadomienia dla meczów tej drużyny
    final matches = await fetchTeamMatches(teamId);
    for (final event in matches) {
      await _notifications.cancel(event.id.hashCode);
    }
    
    debugPrint('❌ Unsubscribed from team $teamId');
  }

  /// Odświeża mecze dla wszystkich zasubskrybowanych drużyn
  /// Wywołaj np. raz dziennie lub po otwarciu aplikacji
  Future<void> refreshAllTeamMatches() async {
    final teamSubscriptions = _subscriptions.where((s) => s.teamId != null);
    
    for (final sub in teamSubscriptions) {
      if (sub.teamId == null) continue;
      
      debugPrint('🔄 Refreshing matches for team: ${sub.teamId}');
      final matches = await fetchTeamMatches(sub.teamId!, forceRefresh: true);
      
      // Zaplanuj powiadomienia dla nowych meczów
      final tile = config.tiles.firstWhere((t) => t.id == sub.tileId);
      for (final event in matches) {
        await _scheduleNotification(event, tile);
        await _sendEmailNotification(event, tile);
      }
    }
    
    notifyListeners();
    debugPrint('✅ Refreshed matches for ${teamSubscriptions.length} teams');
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
