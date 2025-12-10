import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    final state = Provider.of<AppState>(context, listen: false);
    _emailController = TextEditingController(text: state.settings.email);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ustawienia'),
        elevation: 2,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Sekcja powiadomień email
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.email, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Powiadomienia Email',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: 'Adres email',
                      hintText: 'przyklad@email.com',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.alternate_email),
                      helperText: 'Podaj email do otrzymywania powiadomień',
                    ),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (value) {
                      state.updateSettings(email: value);
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Włącz powiadomienia email'),
                    subtitle: Text(
                      state.settings.enableEmailNotifications
                          ? 'Otrzymasz email ${state.config.defaultOffsetMinutes} min przed wydarzeniem'
                          : 'Wyłączone - tylko powiadomienia lokalne',
                    ),
                    value: state.settings.enableEmailNotifications,
                    onChanged: state.settings.email.isEmpty
                        ? null
                        : (value) {
                            state.updateSettings(
                                enableEmailNotifications: value);
                          },
                    secondary: Icon(
                      state.settings.enableEmailNotifications
                          ? Icons.mail
                          : Icons.mail_outline,
                      color: state.settings.enableEmailNotifications
                          ? Colors.blue
                          : Colors.grey,
                    ),
                  ),
                  if (state.settings.email.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 16, top: 8),
                      child: Text(
                        'Podaj adres email aby włączyć powiadomienia',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Sekcja powiadomień lokalnych (info)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.notifications_active, color: Colors.green[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Powiadomienia lokalne',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.check_circle, color: Colors.green),
                    title: const Text('Zawsze włączone'),
                    subtitle: Text(
                      'Otrzymasz powiadomienie push ${state.config.defaultOffsetMinutes} min przed każdym wydarzeniem',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Info o subskrypcjach
          if (state.subscriptions.isNotEmpty)
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          'Aktywne subskrypcje',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Masz ${state.subscriptions.length} aktywnych subskrypcji. '
                      'Powiadomienia są wysyłane automatycznie.',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
