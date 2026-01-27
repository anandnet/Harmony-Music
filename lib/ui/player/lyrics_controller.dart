import 'dart:async';
import 'package:get/get.dart';
import 'package:audio_service/audio_service.dart';
import 'package:harmonymusic/services/lyrics/lyrics_repository.dart';
import 'package:harmonymusic/services/lyrics/lyrics_parser.dart';
import 'package:harmonymusic/models/lyrics_models.dart';
import 'package:harmonymusic/ui/player/player_controller.dart';

class LyricsController extends GetxController {
  final LyricsRepository _repository = LyricsRepository();
  final PlayerController _playerController = Get.find<PlayerController>();

  final RxList<LyricLine> lyrics = <LyricLine>[].obs;
  final RxInt activeLineIndex = 0.obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final RxBool hasSynced = false.obs;

  StreamSubscription? _positionSubscription;

  @override
  void onInit() {
    super.onInit();
    // Listen for song changes
    ever(_playerController.currentSong, (MediaItem? song) {
      if (song != null) {
        fetchLyrics(song);
      }
    });

    // Initial fetch if song exists
    if (_playerController.currentSong.value != null) {
      fetchLyrics(_playerController.currentSong.value!);
    }

    _listenToPosition();
  }

  void _listenToPosition() {
    _positionSubscription = AudioService.position.listen((position) {
      if (lyrics.isEmpty || !hasSynced.value) return;

      final current = position.inMilliseconds;

      // Optimization: Check if we are still in the current line
      if (activeLineIndex.value < lyrics.length - 1) {
        final nextLineTime =
            lyrics[activeLineIndex.value + 1].time.inMilliseconds;
        if (current >= nextLineTime) {
          // Move forward
          // Find the correct line (in case we skipped multiple)
          int newIndex = activeLineIndex.value;
          for (int i = activeLineIndex.value + 1; i < lyrics.length; i++) {
            if (current >= lyrics[i].time.inMilliseconds) {
              newIndex = i;
            } else {
              break;
            }
          }
          activeLineIndex.value = newIndex;
          return;
        }
      }

      // Handle seeking backwards or large jumps
      if (activeLineIndex.value > 0) {
        final currentLineTime =
            lyrics[activeLineIndex.value].time.inMilliseconds;
        if (current < currentLineTime) {
          // We went back. Find strictly.
          int newIndex = 0;
          for (int i = 0; i < lyrics.length; i++) {
            if (current >= lyrics[i].time.inMilliseconds) {
              newIndex = i;
            } else {
              break;
            }
          }
          activeLineIndex.value = newIndex;
        }
      }
    });
  }

  Future<void> fetchLyrics(MediaItem song) async {
    isLoading.value = true;
    error.value = '';
    lyrics.clear();
    activeLineIndex.value = 0;
    hasSynced.value = false;

    // Use total duration from song or player controller
    final duration = song.duration?.inSeconds ??
        _playerController.progressBarStatus.value.total.inSeconds;

    final result = await _repository.fetchLyrics(song, duration);

    if (result != null) {
      if (result['synced'] != null && result['synced'].toString().isNotEmpty) {
        try {
          final parsed = LyricsParser.parse(result['synced']);
          if (parsed.isNotEmpty) {
            lyrics.assignAll(parsed);
            hasSynced.value = true;
          } else {
            error.value = "Synced lyrics parsing failed";
          }
        } catch (e) {
          error.value = "Parsing Error: $e";
        }
      } else if (result['plainLyrics'] != null) {
        // Handle plain lyrics if needed, or just set error/empty synced
        // For now, we focus on synced.
        error.value = "Only plain lyrics available";
      }
    } else {
      error.value = "No lyrics found";
    }

    isLoading.value = false;
  }

  @override
  void onClose() {
    _positionSubscription?.cancel();
    super.onClose();
  }
}
