class LapItem {
  final int number;
  final Duration lapTime;
  final Duration totalTime;

  LapItem({
    required this.number,
    required this.lapTime,
    required this.totalTime,
  });

  static String formatDuration(Duration duration, {bool showMilliseconds = true}) {
    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    final centiseconds = (duration.inMilliseconds.remainder(1000) / 10).floor();

    final daysStr = days > 0 ? '${days}d ' : '';
    final hoursStr = (days > 0 || hours > 0) ? '${hours.toString().padLeft(2, '0')}:' : '';
    final minutesStr = minutes.toString().padLeft(2, '0');
    final secondsStr = seconds.toString().padLeft(2, '0');
    final centisStr = centiseconds.toString().padLeft(2, '0');

    if (showMilliseconds) {
      return '$daysStr$hoursStr$minutesStr:$secondsStr.$centisStr';
    } else {
      return '$daysStr$hoursStr$minutesStr:$secondsStr';
    }
  }

  String get formattedLapTime => formatDuration(lapTime);
  String get formattedTotalTime => formatDuration(totalTime);

  Map<String, dynamic> toJson() => {
        'number': number,
        'lapTimeMs': lapTime.inMilliseconds,
        'totalTimeMs': totalTime.inMilliseconds,
      };

  factory LapItem.fromJson(Map<String, dynamic> json) => LapItem(
        number: json['number'] as int,
        lapTime: Duration(milliseconds: json['lapTimeMs'] as int),
        totalTime: Duration(milliseconds: json['totalTimeMs'] as int),
      );
}
