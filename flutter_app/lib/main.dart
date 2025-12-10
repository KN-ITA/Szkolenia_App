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
                        return ListTile(
                          leading: Text(tile.icon),
                          title: Text(tile.title),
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
