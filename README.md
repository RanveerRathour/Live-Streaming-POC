# Live Streaming POC

A Flutter proof-of-concept for real-time live streaming using [Agora RTC](https://www.agora.io/).

Built by [Ranveer Rathour](https://github.com/RanveerRathour).

## Features

- Host a live stream with camera/mic
- Join as audience and watch in real-time
- RTMP stream configuration
- Permission handling for camera and microphone
- State management via Riverpod

## Tech Stack

| Layer | Library |
|---|---|
| Streaming | `agora_rtc_engine` |
| State | `flutter_riverpod` |
| Config | `flutter_dotenv` |
| Storage | `shared_preferences` |

## Setup

1. Clone the repo
2. Create a `.env` file in the project root:
   ```
   AGORA_APP_ID=your_agora_app_id
   ```
3. Run:
   ```bash
   flutter pub get
   flutter run
   ```

## Project Structure

```
lib/
├── main.dart
├── core/
│   └── models/          # Shared models (RTMP config)
└── features/live/
    ├── models/           # Live stream state models
    ├── providers/        # Riverpod providers
    ├── screens/          # Host, Audience, Settings screens
    ├── services/         # Agora service wrapper
    └── widgets/          # Reusable UI components
```

## Requirements

- Flutter SDK ^3.11.4
- Agora App ID ([get one free](https://console.agora.io/))
- Physical device recommended for camera/mic testing
