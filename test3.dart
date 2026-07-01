import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
void main() {
  tz.initializeTimeZones();
  final loc = tz.timeZoneDatabase.locations['Asia/Kolkata'];
  print(loc);
  if (loc != null) {
    print('Current offset for Kolkata: ${loc.currentTimeZone.offset}');
  }
}
