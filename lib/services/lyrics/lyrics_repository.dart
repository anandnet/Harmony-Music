import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:audio_service/audio_service.dart';
import 'package:harmonymusic/utils/helper.dart';

class LyricsRepository {
  final Dio _dio = Dio();

  Future<Map<String, dynamic>?> fetchLyrics(
      MediaItem song, int durationInSeconds) async {
    final box = await Hive.openBox("lyrics");

    // 1. Check Cache
    if (box.containsKey(song.id)) {
      printINFO("Lyrics found in cache for ${song.title}");
      return Map<String, dynamic>.from(await box.get(song.id));
    }

    Map<String, dynamic>? lyricsData;

    try {
      // 2. Primary Source: LRCLIB
      lyricsData = await _fetchFromLrcLib(song, durationInSeconds);

      // 3. Secondary Source: Musixmatch (Placeholder/Stub for now)
      if (lyricsData == null) {
        // lyricsData = await _fetchFromMusixmatch(song);
      }

      // 4. Tertiary Source: Genius (Static fallback)
      if (lyricsData == null) {
        // lyricsData = await _fetchFromGenius(song);
      }

      if (lyricsData != null) {
        await box.put(song.id, lyricsData);
      }

      return lyricsData;
    } catch (e) {
      printERROR("Error fetching lyrics: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> _fetchFromLrcLib(
      MediaItem song, int durationInSeconds) async {
    final dur = song.duration?.inSeconds ?? durationInSeconds;
    final artist = song.artist?.replaceAll(" ", "+") ?? "";
    final title = song.title.replaceAll(" ", "+");
    final album = song.album?.replaceAll(" ", "+") ?? "";

    final url =
        'https://lrclib.net/api/get?artist_name=$artist&track_name=$title&album_name=$album&duration=$dur';

    try {
      final response = await _dio.get(url);
      final data = response.data;

      if (data["syncedLyrics"] != null) {
        printINFO("Lyrics found on LRCLIB");
        return {
          "synced": data["syncedLyrics"],
          "plainLyrics": data["plainLyrics"],
          "source": "LRCLIB"
        };
      }
    } catch (e) {
      // 404 or other error -> return null to trigger fallback
      return null;
    }
    return null;
  }
}
