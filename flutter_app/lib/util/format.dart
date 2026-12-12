/// Small text helpers shared by every screen.
library;

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// "4:05" (and "1:02:05" past an hour), like the current app's mmss()
String mmss(num seconds) {
  final s = seconds.isFinite && seconds > 0 ? seconds.floor() : 0;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, r = s % 60;
  final rr = r.toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$rr' : '$m:$rr';
}

/// "Saturday, 12 December" (en-GB weekday, day, month)
String longDate(DateTime d) => '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

/// Time of day for the sky on Home: night < 5, dawn < 12, day < 17, eve < 20, night.
enum Tod { dawn, day, eve, night }

Tod todFor(DateTime d) {
  final h = d.hour;
  return h < 5
      ? Tod.night
      : h < 12
      ? Tod.dawn
      : h < 17
      ? Tod.day
      : h < 20
      ? Tod.eve
      : Tod.night;
}

/// "November 2026"
String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';
