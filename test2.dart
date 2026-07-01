import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
void main() {
  tz.initializeTimeZones();
  final now = DateTime.now();
  final offset = now.timeZoneOffset;
  print('Current offset in ms: ${offset.inMilliseconds}');
  for (final loc in tz.timeZoneDatabase.locations.values) {
    if (loc.currentTimeZone.offset == offset.inMilliseconds) {
      print('Matching timezone found: ${loc.name}');
      return;
    }
  }
  print('No matching timezone found, defaulting to UTC.');
}
