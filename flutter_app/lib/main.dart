import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'settings_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await AppConfig.loadFromAsset('assets/app-config.json');
  runApp(MyApp(config: config));
}

class MyApp extends StatelessWidget {
  final AppConfig config;

  const MyApp({Key? key, required this.config}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(config),
      child: MaterialApp(
        title: config.appName,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
        ),
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final tiles = state.config.tiles;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.config.appName),
        elevation: 2,
        actions: [
          if (state.subscriptions.any((s) => s.teamId != null))
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Odświeżanie meczów...')),
                );
                await state.refreshAllTeamMatches();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('✅ Mecze zostały zaktualizowane')),
                  );
                }
              },
              tooltip: 'Odśwież mecze drużyn',
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsPage()),
              );
            },
            tooltip: 'Ustawienia',
          ),
        ],
      ),
      body: tiles.isEmpty
          ? const Center(child: Text('Brak dostępnych kafelków'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: tiles.length,
              itemBuilder: (context, index) {
                final tile = tiles[index];

                // Expandable tile (with teams)
                if (tile.isExpandable && tile.teams.isNotEmpty) {
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ExpansionTile(
                      leading: Text(tile.icon, style: const TextStyle(fontSize: 32)),
                      title: Text(
                        tile.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(tile.description),
                      children: tile.teams.map((team) {
                        final isTeamSubscribed = state.isTeamSubscribed(tile.id, team.id);
                        return FutureBuilder<List<Event>>(
                          future: state.fetchTeamMatches(team.id),
                          builder: (context, snapshot) {
                            final matchCount = snapshot.data?.length ?? 0;
                            final matchText = matchCount == 0 
                                ? 'Brak nadchodzących meczów'
                                : '$matchCount ${matchCount == 1 ? 'mecz' : matchCount < 5 ? 'mecze' : 'meczów'}';
                            
                            return ListTile(
                              leading: Text(team.logo, style: const TextStyle(fontSize: 24)),
                              title: Text(team.name),
                              subtitle: snapshot.connectionState == ConnectionState.waiting
                                  ? const Text('Ładowanie...')
                                  : Text(matchText),
                              trailing: IconButton(
                                icon: Icon(
                                  isTeamSubscribed ? Icons.notifications_active : Icons.notifications_outlined,
                                  color: isTeamSubscribed ? Colors.green : Colors.grey,
                                ),
                                onPressed: () async {
                                  if (isTeamSubscribed) {
                                    await state.unsubscribeFromTeam(tile.id, team.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Anulowano subskrypcję: ${team.name}')),
                                      );
                                    }
                                  } else {
                                    await state.subscribeToTeam('user_demo', tile.id, team.id);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Zasubskrybowano: ${team.name}')),
                                      );
                                    }
                                  }
                                },
                              ),
                            );
                          },
                        );
                      }).toList(),
                    ),
                  );
                }

                // Standard tile
                final isSubscribed = state.isSubscribed(tile.id);
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: Text(
                      tile.icon,
                      style: const TextStyle(fontSize: 32),
                    ),
                    title: Text(
                      tile.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tile.description),
                        const SizedBox(height: 4),
                        Text(
                          '${tile.events.length} wydarzeń',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    trailing: ElevatedButton.icon(
                      onPressed: () async {
                        if (isSubscribed) {
                          await state.unsubscribe(tile.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Anulowano subskrypcję'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        } else {
                          await state.subscribe('user_demo', tile.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Zasubskrybowano! Powiadomienia ${state.config.defaultOffsetMinutes} min przed',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        }
                      },
                      icon: Icon(
                        isSubscribed ? Icons.notifications_off : Icons.notifications_active,
                      ),
                      label: Text(isSubscribed ? 'Usuń' : 'Subskrybuj'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isSubscribed ? Colors.grey : Colors.blue,
                      ),
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
      floatingActionButton: state.subscriptions.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Aktywne subskrypcje'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: state.subscriptions.map((sub) {
                        final tile = state.config.tiles
                            .firstWhere((t) => t.id == sub.tileId);
                        String title = tile.title;
                        String icon = tile.icon;
                        
                        // If team subscription, show team name
                        if (sub.teamId != null) {
                          final team = tile.teams.firstWhere((t) => t.id == sub.teamId);
                          title = team.name;
                          icon = team.logo;
                        }
                        
                        return ListTile(
                          leading: Text(icon),
                          title: Text(title),
                          subtitle: Text(
                            'Od ${sub.subscribedAt.day}.${sub.subscribedAt.month}.${sub.subscribedAt.year}',
                          ),
                        );
                      }).toList(),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Zamknij'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.list),
              label: Text('${state.subscriptions.length}'),
            )
          : null,
    );
  }
}
