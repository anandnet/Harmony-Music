import 'package:harmonymusic/models/lyrics_models.dart';

class LyricsParser {
  static final RegExp _timeTagRegExp =
      RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\]');

  static List<LyricLine> parse(String lrc) {
    final List<LyricLine> lines = [];
    final inputs = lrc.split('\n');

    for (var input in inputs) {
      input = input.trim();
      if (input.isEmpty) continue;

      final matches = _timeTagRegExp.allMatches(input);
      if (matches.isEmpty) continue;

      final text = input.replaceAll(_timeTagRegExp, '').trim();

      for (var match in matches) {
        final minute = int.parse(match.group(1)!);
        final second = int.parse(match.group(2)!);
        final millisecond = int.parse(match.group(3)!);

        // normalize milliseconds (2 digits -> *10, 3 digits -> as is)
        final ms = match.group(3)!.length == 2 ? millisecond * 10 : millisecond;

        final time = Duration(
          minutes: minute,
          seconds: second,
          milliseconds: ms,
        );

        lines.add(LyricLine(time: time, text: text));
      }
    }

    lines.sort((a, b) => a.time.compareTo(b.time));
    return lines;
  }
}
