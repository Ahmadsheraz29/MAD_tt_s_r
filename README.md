# TT S R - Voice Reader

A Flutter mobile application that converts pasted text or uploaded documents into spoken audio. The app includes authentication, document uploads, text-to-speech controls, voice selection, recent readings, profiles, and notifications.

## Features

- User signup and login with Supabase Authentication
- Paste text directly for speech playback
- Upload PDF, DOCX, TXT, JPG, PNG, and WEBP files
- Extract readable text from PDF and DOCX documents
- Store uploaded documents in Supabase Storage
- Recent readings saved locally with Shared Preferences
- Text-to-speech playback using `flutter_tts`
- Multiple voice choices with speed and pitch controls
- Profile management and avatar uploads
- Local notifications and a library view
- Material 3 interface with a glass-style theme

## Technology Stack

- Flutter and Dart
- Supabase Authentication and Storage
- `flutter_tts`
- `syncfusion_flutter_pdf`
- `file_picker`
- `archive`
- `shared_preferences`
- `flutter_local_notifications`

## Getting Started

### Prerequisites

- Flutter SDK 3.13 or newer
- Dart SDK included with Flutter
- Android Studio or VS Code with Flutter tooling
- A connected device or emulator
- A Supabase project, if authentication and storage are required

### Installation

1. Clone the repository:

   ```bash
   git clone https://github.com/Ahmadsheraz29/MAD_tt_s_r.git
   cd MAD_tt_s_r
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Run the app:

   ```bash
   flutter run
   ```

## Supabase Setup

The app initializes Supabase in `main.dart`. Before using authentication or file uploads, configure a Supabase project and update the project URL and publishable key in `main.dart`.

Use the Supabase Storage bucket and database table required by the app:

- Storage bucket: `user_uploads`
- Database table: `document_uploads`
- User authentication must be enabled

The `document_uploads` table should contain fields used by the app, including:

- `user_id`
- `file_name`
- `storage_path`
- `file_size`
- `mime_type`
- `created_at`

Configure appropriate Supabase row-level security policies so users can only access their own uploads and profile data.

## Supported File Types

| Type | Extensions | Text-to-speech support |
|---|---|---|
| PDF | `.pdf` | Supported |
| Word | `.docx` | Supported |
| Text | `.txt` | Supported |
| Image | `.jpg`, `.jpeg`, `.png`, `.webp` | Upload supported; image text extraction is not available yet |

Uploads are limited to 25 MB. Extracted text is limited to 3,900 characters for playback.

## Project Structure

The main Dart source files are located in the repository root:

- `main.dart` - app entry point and Supabase initialization
- `login_screen.dart` - sign-in interface
- `signup_screen.dart` - account creation interface
- `home_screen.dart` - main dashboard
- `home_features.dart` - profile, recent readings, and shared feature logic
- `upload_document_screen.dart` - file selection, upload, and text extraction
- `audio_player_screen.dart` - playback interface
- `voices_screen.dart` - voice and speech settings
- `library_screen.dart` - saved reading content
- `notification_screens.dart` - notifications interface
- `shared.dart` - shared widgets and text-to-speech service

## Development

Format the project:

```bash
dart format .
```

Run static analysis:

```bash
flutter analyze
```

Run tests:

```bash
flutter test
```

## Notes

- Do not commit private Supabase keys or service-role credentials.
- The app currently uses platform text-to-speech voices, so available voices depend on the device.
- Image-to-text/OCR support has not been implemented yet.
