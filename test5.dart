import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
void main() {
  tz.initializeTimeZones();
  final now = DateTime.now();
  final offset = now.timeZoneOffset;
  print('Real offset $offset');
  for (final location in tz.timeZoneDatabase.locations.values) {
    if (location.currentTimeZone.offset == offset) {
      print('Matching timezone found: ${location.name}');
      return;
    }
  }
  print('Fallback to UTC!');
}
