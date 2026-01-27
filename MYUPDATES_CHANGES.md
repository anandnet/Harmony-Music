# Project Updates and Changes Log

All changes and updates made to the project will be recorded here.

## Session Start: 2026-01-27
- Added dependencies: `web_socket_channel`, `shelf`, `shelf_web_socket`, `shelf_router`, `nsd`, `qr_flutter`, `network_info_plus`.
- Created `lib/models/lyrics_models.dart`: `LyricLine` model.
- Created `lib/services/lyrics/lyrics_parser.dart`: Logic to parse `.lrc` files.
- Created `lib/services/lyrics/lyrics_repository.dart`: Repository for fetching lyrics (LRCLIB, Musixmatch, Genius).
- Created `lib/ui/player/lyrics_controller.dart`: GetX controller for managing lyrics state and syncing.
- Created `lib/models/connect_models.dart`: Models for Harmony Connect (`HostSession`, `SyncCommand`).
- Created `lib/services/connect/sync_manager.dart`: Service for handling mDNS discovery and WebSocket connections.
- Fixed `SyncManager`: Corrected `nsd` API usage (`stopDiscovery`, `unregister`), improved service list logic, and robust token handling.
- Fixed `SyncManager`: Resolved type mismatch error by encoding mDNS TXT record value to `Uint8List`.
- Updated `android/app/build.gradle`: Changed `ndkVersion` to "27.0.12077973" to satisfy `nsd_android` requirement.
- Created `lib/ui/screens/connect/connect_screen.dart`: UI for Harmony Connect (Host/Join/QR).
- Updated `lib/ui/screens/Settings/settings_screen.dart`: Added "Harmony Connect" menu item.
- Created `lib/ui/player/components/lyrics_sheet.dart`: `SyncedLyricsView` with auto-scrolling lyrics.
- Updated `lib/ui/widgets/songinfo_bottom_sheet.dart`: Added "Lyrics" option to the player context menu.
- Added `scrollable_positioned_list` to dependencies.
- Fixed `lib/main.dart`: Registered `SyncManager`, `LyricsRepository`, and `LyricsController` for dependency injection.
