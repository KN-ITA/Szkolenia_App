# Events Reminder - Flutter App

Aplikacja mobilna z kafelkami do subskrypcji wydarzeń (mecze, przypomnienia czasowe) i automatycznymi powiadomieniami 5 minut przed wydarzeniem.

## Funkcjonalności

- **Kafelki subskrypcji**: mecze piłkarskie, przypomnienia czasowe
- **Powiadomienia lokalne**: automatyczne notyfikacje 5 min przed wydarzeniem
- **Zarządzanie subskrypcjami**: dodawanie/usuwanie subskrypcji jednym kliknięciem
- **Konfiguracja JSON**: łatwa edycja wydarzeń w `assets/app-config.json`

## Wymagania

- Flutter SDK >= 3.0.0
- Dart SDK >= 2.18.0

## Instalacja i uruchomienie

### 1. Zainstaluj zależności

```powershell
cd flutter_app
flutter pub get
```

### 2. Uruchom aplikację

**Android (emulator lub urządzenie):**
```powershell
flutter run
```

**Web (Chrome/Edge):**
```powershell
flutter run -d chrome
# lub
flutter run -d edge
```

**Windows Desktop:**
```powershell
flutter run -d windows
```

### 3. Konfiguracja Android

Dla powiadomień na Android dodaj uprawnienia w `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
```

### 4. Konfiguracja iOS

W `ios/Runner/Info.plist` dodaj:

```xml
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>remote-notification</string>
</array>
```

## Struktura projektu

```
flutter_app/
├── lib/
│   ├── main.dart          # UI i główna logika aplikacji
│   └── app_state.dart     # Stan aplikacji, subskrypcje, powiadomienia
├── assets/
│   └── app-config.json    # Konfiguracja kafelków i wydarzeń
├── pubspec.yaml           # Zależności projektu
└── README.md
```

## Edycja wydarzeń

Otwórz `assets/app-config.json` i dodaj/edytuj kafelki:

```json
{
  "tiles": [
    {
      "id": "unique_id",
      "type": "match",
      "title": "Twój mecz",
      "description": "Opis",
      "icon": "⚽",
      "events": [
        {
          "id": "event_id",
          "title": "Nazwa wydarzenia",
          "startTime": "2025-12-20T18:00:00Z",
          "timezone": "Europe/Warsaw"
        }
      ]
    }
  ]
}
```

- `startTime`: czas UTC w formacie ISO 8601
- `timezone`: strefa czasowa (np. `Europe/Warsaw`)
- Powiadomienia wysyłane są automatycznie 5 minut przed `startTime`

## Troubleshooting

**Powiadomienia nie działają:**
- Android: sprawdź uprawnienia w ustawieniach aplikacji
- iOS: potwierdź zgody na powiadomienia przy pierwszym uruchomieniu

**Błąd timezone:**
- Upewnij się, że strefa czasowa w `app-config.json` jest poprawna (np. `Europe/Warsaw`, `Europe/Berlin`)

**Flutter nie znaleziony:**
```powershell
# Sprawdź instalację
flutter doctor

# Zainstaluj brakujące komponenty
flutter doctor --android-licenses
```

## Technologie

- **Flutter** - framework UI
- **Provider** - zarządzanie stanem
- **flutter_local_notifications** - lokalne powiadomienia
- **timezone** - obsługa stref czasowych

## Licencja

MIT
