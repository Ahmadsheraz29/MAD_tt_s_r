# TT S R - Voice Reader

Voice Reader is a Flutter project for a Mobile Application Development course. It helps students listen to lecture notes and other written material. Type or paste text, or select a PDF, DOCX, or TXT file, and the app reads the text aloud using the phone's text-to-speech engine.

## Features

- Email and password sign-up and login through Supabase Auth.
- Playback controls with play, pause, and a progress slider. The Voices screen lets you preview English voice options and adjust speed and pitch. Voice availability depends on the phone's speech engine.
- Document uploads to Supabase and a Recent Uploads list for the signed-in user. A newly selected file can also be read directly before uploading.
- Recent Readings on the home screen and local Android notifications after successful uploads, with phone alerts subject to device permission.
- Profile editing with first name, last name, and a photo from the gallery or camera.

## Technology Stack

| Component | Role |
| --- | --- |
| Flutter and Dart | Material 3 interface with glass-style widgets, navigation, and forms |
| `flutter_tts` | Reads text aloud with the device's speech engine |
| `file_picker`, `syncfusion_flutter_pdf`, and `archive` | Selects files, extracts text from PDFs, and opens DOCX files to read their document XML. TXT files are decoded as UTF-8. |
| `image_picker` | Selects profile photos from the gallery or camera |
| Supabase Auth | Manages accounts and stores first name, last name, and avatar path in user metadata |
| Supabase Storage | Stores documents and profile photos in the `user_uploads` bucket |
| Supabase PostgreSQL | Stores each document's user ID, name, path, size, MIME type, and upload time in `document_uploads` |
| `shared_preferences` and `flutter_local_notifications` | Stores document reading history and upload notification history on the phone, and shows Android upload alerts |

## Getting Started

### Prerequisites

- Flutter with Dart **3.13.3** or a compatible later Dart 3 release. Check the Dart constraint in [`pubspec.yaml`](pubspec.yaml).
- Android SDK Platform **37**, as configured in the [Android build file](android/app/build.gradle.kts).
- An Android phone with USB debugging enabled or an Android emulator.
- Access to the configured Supabase project or a Supabase project of your own.

### Installation

1. Clone the repository and open its project folder.

   ```bash
   git clone https://github.com/Ahmadsheraz29/MAD_tt_s_r.git
   cd MAD_tt_s_r
   ```

   If you are using the ZIP, extract it and open the folder containing `pubspec.yaml`.

2. On Ubuntu and other case-sensitive file systems, check the sign-up import in [`lib/main.dart`](lib/main.dart). Match the spelling of the folder on disk. In the supplied ZIP the folder is `lib/Screens/`.

   ```dart
   import 'Screens/signup_screen.dart';
   ```

3. If you are connecting a fresh backend, complete **Supabase Setup** below. Then install the dependencies and run the app.

   ```bash
   flutter pub get
   flutter devices
   flutter run
   ```

   If multiple devices are connected, run `flutter run -d <device-id>` using the ID shown by `flutter devices`.

## Supabase Setup

Use these steps for a fresh Supabase project. An existing backend can be reused if it already has the required bucket, table, and policies.

1. Enable email and password authentication. If email confirmation is enabled, confirm the test account by email before logging in.
2. In **Storage**, create a private bucket named `user_uploads`.
3. In **SQL Editor**, run this setup once. It creates the document metadata table and scopes access to the signed-in user's rows and storage folder.

   ```sql
   begin;

   create table public.document_uploads (
     storage_path text primary key,
     user_id uuid not null references auth.users(id) on delete cascade,
     file_name text not null,
     file_size bigint not null check (file_size >= 0),
     mime_type text not null,
     created_at timestamptz not null default now()
   );

   alter table public.document_uploads enable row level security;
   revoke all on public.document_uploads from public, anon, authenticated;
   grant select, insert on public.document_uploads to authenticated;

   create policy "Read own document metadata"
     on public.document_uploads for select to authenticated
     using (user_id = (select auth.uid()));

   create policy "Insert own document metadata"
     on public.document_uploads for insert to authenticated
     with check (user_id = (select auth.uid()));

   create policy "Manage files in own Voice Reader folder"
     on storage.objects for all to authenticated
     using (
       bucket_id = 'user_uploads'
       and (storage.foldername(name))[1] = (select auth.uid())::text
     )
     with check (
       bucket_id = 'user_uploads'
       and (storage.foldername(name))[1] = (select auth.uid())::text
     );

   commit;
   ```

4. In [`lib/main.dart`](lib/main.dart), set `url` to your Project URL and `publishableKey` to your client publishable key in `Supabase.initialize()`. Use the publishable key for the mobile app and keep server credentials on the server.

See the Supabase guides for [Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security) and [Storage Access Control](https://supabase.com/docs/guides/storage/security/access-control).

## Demo walkthrough

1. Sign up or log in. Open **Paste Text**, enter a sentence, and tap **Listen**. Show play and pause.
2. From Home, open **Upload File** and select a short TXT file or a PDF with selectable text. Tap **Upload to Supabase**. Once **Recent Uploads** reloads, select the file again and tap **Continue to Voice Reader**.
3. Return to Home to show **Recent Readings** and open the bell icon to show the upload notification. In the Supabase dashboard, the file appears under **Storage → user_uploads** and its details under **Table Editor → document_uploads**.
4. Open **Voices** to preview a voice and apply a speed or pitch change. Open **Profile** to show name and photo editing.

## Project Structure

The app entry point and shared widgets are in `lib/`. Screen files use the `lib/Screens/` folder in the supplied ZIP.

| File | What to edit |
| --- | --- |
| [`lib/main.dart`](lib/main.dart) | App startup, theme, and Supabase initialization |
| [`lib/shared.dart`](lib/shared.dart) | Text-to-speech service, voice defaults, and shared widgets |
| [`signup_screen.dart`](lib/Screens/signup_screen.dart) and [`login_screen.dart`](lib/Screens/login_screen.dart) | Account forms and Supabase Auth calls |
| [`home_screen.dart`](lib/Screens/home_screen.dart) and [`home_features.dart`](lib/Screens/home_features.dart) | Dashboard, local reading history, and profile integration |
| [`paste_text_screen.dart`](lib/Screens/paste_text_screen.dart) | Clipboard input, word limit, and the Listen button |
| [`upload_document_screen.dart`](lib/Screens/upload_document_screen.dart) | File picker, upload, recent uploads, and text extraction |
| [`audio_player_screen.dart`](lib/Screens/audio_player_screen.dart) and [`voices_screen.dart`](lib/Screens/voices_screen.dart) | Playback, voice selection, speed, and pitch |
| [`profile_screen.dart`](lib/Screens/profile_screen.dart) | Profile form and image picker |
| [`library_screen.dart`](lib/Screens/library_screen.dart) | Sample library entries |
| [`notification_screens.dart`](lib/Screens/notification_screens.dart) | Local upload notifications |

## Supported File Types

| Type | Extensions | Playback |
| --- | --- | --- |
| PDF | `.pdf` | Reads selectable text. Scanned pages require OCR. |
| Word | `.docx` | Reads extracted document text. |
| Text | `.txt` | Reads the text file directly. |
| Image | `.jpg`, `.jpeg`, `.png`, `.webp` | Upload only. Image text extraction requires OCR. |

Uploads are limited to **25 MB** per file. Paste Text accepts up to **500 words**, and the player reads up to **3,900 characters** per item.

## Development

```bash
dart format lib test
flutter analyze
flutter test
```

The supplied widget test still checks the default Flutter counter. Update its assertions for the Voice Reader screens before relying on it as an app test.

## Notes

- **My Library** displays sample entries. **Recent Uploads** shows files from Supabase, and **Recent Readings** reopens documents read on this device.
- Voice availability depends on the device's speech engine.
