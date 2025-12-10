import 'app_state.dart';

/// Mock API service dla pobierania meczów drużyn
/// W rzeczywistej aplikacji zastąp to prawdziwym API (np. football-data.org, TheSportsDB)
class MatchesApiService {
  /// Symuluje opóźnienie sieciowe
  Future<void> _simulateNetworkDelay() async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  /// Pobiera nadchodzące mecze dla drużyny
  /// 
  /// W rzeczywistej aplikacji:
  /// - Użyj http package: await http.get('https://api.example.com/teams/$teamId/matches')
  /// - Parsuj JSON response
  /// - Obsłuż błędy sieciowe
  Future<List<Event>> fetchUpcomingMatches(String teamId) async {
    await _simulateNetworkDelay();

    // Mock data - generuje mecze dla najbliższych 4 tygodni
    final now = DateTime.now();
    final matches = <Event>[];

    switch (teamId) {
      case 'legia':
        matches.addAll([
          Event(
            id: 'legia_${now.millisecondsSinceEpoch}_1',
            title: 'Legia Warszawa vs Raków Częstochowa',
            startTime: now.add(const Duration(days: 4)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'legia_${now.millisecondsSinceEpoch}_2',
            title: 'Lech Poznań vs Legia Warszawa',
            startTime: now.add(const Duration(days: 11)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'legia_${now.millisecondsSinceEpoch}_3',
            title: 'Legia Warszawa vs Jagiellonia Białystok',
            startTime: now.add(const Duration(days: 18)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'legia_${now.millisecondsSinceEpoch}_4',
            title: 'Śląsk Wrocław vs Legia Warszawa',
            startTime: now.add(const Duration(days: 25)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'lech':
        matches.addAll([
          Event(
            id: 'lech_${now.millisecondsSinceEpoch}_1',
            title: 'Lech Poznań vs Pogoń Szczecin',
            startTime: now.add(const Duration(days: 5)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'lech_${now.millisecondsSinceEpoch}_2',
            title: 'Lech Poznań vs Legia Warszawa',
            startTime: now.add(const Duration(days: 11)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'lech_${now.millisecondsSinceEpoch}_3',
            title: 'Cracovia vs Lech Poznań',
            startTime: now.add(const Duration(days: 19)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'rakow':
        matches.addAll([
          Event(
            id: 'rakow_${now.millisecondsSinceEpoch}_1',
            title: 'Legia Warszawa vs Raków Częstochowa',
            startTime: now.add(const Duration(days: 4)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'rakow_${now.millisecondsSinceEpoch}_2',
            title: 'Raków Częstochowa vs Jagiellonia Białystok',
            startTime: now.add(const Duration(days: 8)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'rakow_${now.millisecondsSinceEpoch}_3',
            title: 'Raków Częstochowa vs Wisła Kraków',
            startTime: now.add(const Duration(days: 15)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'pogon':
        matches.addAll([
          Event(
            id: 'pogon_${now.millisecondsSinceEpoch}_1',
            title: 'Lech Poznań vs Pogoń Szczecin',
            startTime: now.add(const Duration(days: 5)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'pogon_${now.millisecondsSinceEpoch}_2',
            title: 'Pogoń Szczecin vs Śląsk Wrocław',
            startTime: now.add(const Duration(days: 10)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'jagiellonia':
        matches.addAll([
          Event(
            id: 'jagiellonia_${now.millisecondsSinceEpoch}_1',
            title: 'Raków Częstochowa vs Jagiellonia Białystok',
            startTime: now.add(const Duration(days: 8)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'jagiellonia_${now.millisecondsSinceEpoch}_2',
            title: 'Legia Warszawa vs Jagiellonia Białystok',
            startTime: now.add(const Duration(days: 18)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'slask':
        matches.addAll([
          Event(
            id: 'slask_${now.millisecondsSinceEpoch}_1',
            title: 'Pogoń Szczecin vs Śląsk Wrocław',
            startTime: now.add(const Duration(days: 10)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'slask_${now.millisecondsSinceEpoch}_2',
            title: 'Śląsk Wrocław vs Legia Warszawa',
            startTime: now.add(const Duration(days: 25)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'cracovia':
        matches.addAll([
          Event(
            id: 'cracovia_${now.millisecondsSinceEpoch}_1',
            title: 'Cracovia vs Wisła Kraków',
            startTime: now.add(const Duration(days: 12)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'cracovia_${now.millisecondsSinceEpoch}_2',
            title: 'Cracovia vs Lech Poznań',
            startTime: now.add(const Duration(days: 19)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      case 'wisla':
        matches.addAll([
          Event(
            id: 'wisla_${now.millisecondsSinceEpoch}_1',
            title: 'Cracovia vs Wisła Kraków',
            startTime: now.add(const Duration(days: 12)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
          Event(
            id: 'wisla_${now.millisecondsSinceEpoch}_2',
            title: 'Raków Częstochowa vs Wisła Kraków',
            startTime: now.add(const Duration(days: 15)).toUtc().toIso8601String(),
            timezone: 'Europe/Warsaw',
          ),
        ]);
        break;

      default:
        // Nieznana drużyna - zwróć puste
        return [];
    }

    return matches;
  }

  /// Pobiera szczegóły pojedynczego meczu
  Future<Event?> fetchMatchDetails(String matchId) async {
    await _simulateNetworkDelay();
    // W rzeczywistej aplikacji: GET /matches/{matchId}
    return null;
  }
}
