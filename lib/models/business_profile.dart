import 'package:image_picker/image_picker.dart';
import 'package:repairlink/data/dummy_data.dart'
    show categoriesCollection, techTravelDistances, techWarrantyOptions;

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// 540 -> "9:00 AM" (minutes after midnight).
String formatMinutes(int total) {
  final hour = total ~/ 60;
  final minute = (total % 60).toString().padLeft(2, '0');
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:$minute ${hour < 12 ? 'AM' : 'PM'}';
}

/// "Mon to Sat" for a run of days, otherwise "Mon, Wed, Fri".
String formatDays(List<String> days) {
  final order = [
    for (var i = 0; i < weekdays.length; i++)
      if (days.contains(weekdays[i])) i,
  ];
  if (order.isEmpty) return '';

  final isRun = order.length > 2 && order.last - order.first == order.length - 1;
  if (isRun) return '${weekdays[order.first]} to ${weekdays[order.last]}';
  return order.map((i) => weekdays[i]).join(', ');
}

/// Everything a technician or shop can post and edit.
/// The form widgets change these values directly.
class BusinessProfile {
  // Services and rates
  String businessName;
  String? imageUrl; // already uploaded
  XFile? newPhoto; // picked but not uploaded yet
  final Set<String> categories = {};
  String description = '';
  String warranty = '30 days';
  final Set<String> days = {'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'};
  int openMinutes = 9 * 60;
  int closeMinutes = 18 * 60;

  // Service area
  String address = '';
  String city = '';
  String travelDistance = '5 km';
  bool homeService = true;

  BusinessProfile({this.businessName = ''});

  factory BusinessProfile.fromMap(Map<String, dynamic> data) {
    final p = BusinessProfile(
      businessName:
          data['businessName'] as String? ?? data['name'] as String? ?? '',
    );

    p.imageUrl = data['imageUrl'] as String?;
    p.categories.addAll(
      List<String>.from(data['categories'] as List? ?? const [])
          .where(categoriesCollection.contains),
    );
    p.description = data['description'] as String? ?? '';

    final warranty = data['warranty'] as String?;
    if (techWarrantyOptions.contains(warranty)) p.warranty = warranty!;

    final days = data['openDays'] as List?;
    if (days != null) {
      p.days
        ..clear()
        ..addAll(List<String>.from(days));
    }
    p.openMinutes = (data['openMinutes'] as num?)?.toInt() ?? p.openMinutes;
    p.closeMinutes = (data['closeMinutes'] as num?)?.toInt() ?? p.closeMinutes;

    p.address = data['address'] as String? ?? '';
    p.city = data['city'] as String? ?? '';

    final distance = data['travelDistance'] as String?;
    if (techTravelDistances.contains(distance)) p.travelDistance = distance!;

    p.homeService = data['homeService'] as bool? ?? p.homeService;
    return p;
  }

  /// Fields edited on "Services and rates".
  Map<String, dynamic> detailsMap() {
    final selected = categoriesCollection.where(categories.contains).toList();
    return {
      'businessName': businessName.trim(),
      if (imageUrl != null) 'imageUrl': imageUrl,
      'categories': selected,
      'specialty': selected.join(', '),
      'description': description.trim(),
      'warranty': warranty,
      'openDays': weekdays.where(days.contains).toList(),
      'openMinutes': openMinutes,
      'closeMinutes': closeMinutes,
    };
  }

  /// Fields edited on "Service area".
  Map<String, dynamic> areaMap() => {
        'address': address.trim(),
        'city': city.trim(),
        'travelDistance': travelDistance,
        'homeService': homeService,
      };

  /// Checks that the text field validators can't cover.
  String? detailsError() {
    if (categories.isEmpty) return 'Select at least one specialty.';
    if (days.isEmpty) return 'Select at least one available day.';
    if (closeMinutes <= openMinutes) {
      return 'Closing time must be after opening time.';
    }
    return null;
  }
}