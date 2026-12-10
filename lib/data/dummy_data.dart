// ===========================================================================
// ALL DUMMY DATA LIVES HERE.
//
// Each section below is one "collection", like a Firestore collection.
// (Users are not here: they are already stored in Firestore.)
//
// When a collection moves to Firestore, delete its section and have the
// screen read from the service instead. Search for "COLLECTION:" to jump
// between sections.
//
//   CUSTOMER SIDE                      SHOP OWNER SIDE
//   - repairs                          - jobs
//   - dashboardRepairs                 - shopQuoteRequests
//   - notifications                    - staff
//   - providers / categories / saved   - staffRequests
//   - provider details
//   - quoteRequests
//   - reviews
//
//   STATS: dashboard and profile numbers for both roles
// ===========================================================================

import 'package:repairlink/models/app_notification.dart';
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/models/quote_request.dart';
import 'package:repairlink/models/repair.dart';
import 'package:repairlink/models/repair_record.dart';
import 'package:repairlink/models/review.dart';
import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/models/shop_quote_request.dart';
import 'package:repairlink/models/staff_member.dart';
import 'package:repairlink/models/staff_request.dart';
import 'package:repairlink/models/available_technician.dart';
import 'package:repairlink/models/shop_review.dart';
import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/models/shop_quote_request.dart';
import 'package:repairlink/models/admin_user_entry.dart';
import 'package:repairlink/models/admin_report.dart';
import 'package:repairlink/models/admin_announcement.dart';

// ===========================================================================
// CUSTOMER SIDE
// ===========================================================================

// ---------------------------------------------------------------------------
// COLLECTION: repairs (Repair History page, "View note" page)
// ---------------------------------------------------------------------------
final List<RepairRecord> repairsCollection = [
  RepairRecord(
    id: 'r1',
    device: 'Laptop battery',
    provider: 'CoolCare Services',
    status: 'Issue',
    note: 'Replacement part delayed. I will restart your repair as soon as '
        'the battery arrives.',
    technician: 'Lia Santos',
    updatedAt: DateTime(2026, 11, 18),
  ),
  RepairRecord(
    id: 'r2',
    device: 'Redmi 9A screen',
    provider: 'Jun Reyes · FixTech Shop',
    status: 'Repairing',
    progress: 0.62,
    technician: 'Jun Reyes',
    updatedAt: DateTime(2026, 11, 24),
  ),
  RepairRecord(
    id: 'r3',
    device: 'iPad charging port',
    provider: 'PhoneDoc',
    status: 'Repairing',
    progress: 0.30,
    updatedAt: DateTime(2026, 11, 26),
  ),
  RepairRecord(
    id: 'r4',
    device: 'Aircon cleaning',
    provider: 'Ana Cruz',
    status: 'Pending',
    updatedAt: DateTime(2026, 11, 28),
  ),
  RepairRecord(
    id: 'r5',
    device: 'Earbuds left side',
    provider: 'PhoneDoc',
    status: 'Complete',
    progress: 1,
    updatedAt: DateTime(2026, 10, 30),
  ),
  RepairRecord(
    id: 'r6',
    device: 'Rice cooker',
    provider: 'CoolCare Services',
    status: 'Complete',
    progress: 1,
    updatedAt: DateTime(2026, 10, 12),
  ),
];

/// Finds one repair by its id (null when there is none).
RepairRecord? repairById(String id) {
  for (final repair in repairsCollection) {
    if (repair.id == id) return repair;
  }
  return null;
}

// ---------------------------------------------------------------------------
// COLLECTION: dashboardRepairs (customer homepage "Active repairs" cards)
// ---------------------------------------------------------------------------
const List<Repair> dashboardRepairsCollection = [
  Repair(
    device: 'Redmi 9A screen',
    provider: 'Jun Reyes · FixTech Shop',
    status: RepairStatus.repairing,
    progress: 0.62,
  ),
  Repair(
    device: 'Laptop battery',
    provider: 'CoolCare Services',
    status: RepairStatus.issue,
    note: 'Replacement part delayed. The technician left a note.',
  ),
];

// ---------------------------------------------------------------------------
// COLLECTION: notifications (customer notifications tab)
// A getter, because the timestamps are relative to "now".
// ---------------------------------------------------------------------------
List<AppNotification> get notificationsCollection {
  final now = DateTime.now();

  return [
    AppNotification(
      id: '1',
      kind: NotificationKind.repairIssue,
      title: 'Update on your laptop battery',
      body:
          "CoolCare Services: replacement part delayed. See the technician's note.",
      actionLabel: 'View note',
      repairId: 'r1',
      createdAt: now.subtract(const Duration(minutes: 10)),
    ),
    AppNotification(
      id: '2',
      kind: NotificationKind.quoteReceived,
      title: 'Estimate received',
      body: 'FixTech Shop replied to your iPhone 12 quote request.',
      actionLabel: 'View quote',
      quoteId: 'qr1',
      createdAt: now.subtract(const Duration(minutes: 60)),
    ),
    AppNotification(
      id: '3',
      kind: NotificationKind.repairStarted,
      title: 'Repair started',
      body: 'Jun Reyes began repairing your Redmi 9A screen.',
      createdAt: now.subtract(const Duration(minutes: 180)),
    ),
    AppNotification(
      id: '4',
      kind: NotificationKind.repairComplete,
      title: 'Repair complete',
      body: 'Your iPhone 12 repair at FixTech Shop is done.',
      actionLabel: 'Leave a review',
      repairId: 'rv1', // the finished repair in reviewableRepairsCollection
      createdAt: now.subtract(const Duration(days: 2)),
      isRead: true,
    ),
  ];
}

// ---------------------------------------------------------------------------
// COLLECTION: providers (customer search: shops and technicians)
// ---------------------------------------------------------------------------
// ---------------------------------------------------------------------------
// COLLECTION: providers (customer search: shops and technicians)
// ---------------------------------------------------------------------------
const List<ProviderListing> providersCollection = [
  ProviderListing(
    id: 'p1',
    name: 'FixTech Shop',
    specialty: 'Laptops, phones',
    type: 'Shop',
    rating: 4.6,
    distanceKm: 1.2,
    categories: ['Laptops', 'Phones'],
  ),
  ProviderListing(
    id: 'p2',
    name: 'Jun Reyes',
    specialty: 'Phone screens',
    type: 'Technician',
    rating: 4.8,
    distanceKm: 2,
    categories: ['Phones'],
  ),
  ProviderListing(
    id: 'p3',
    name: 'Ana Cruz',
    specialty: 'Aircon cleaning',
    type: 'Technician',
    rating: 4.9,
    distanceKm: 3,
    categories: ['Aircon'],
  ),
  ProviderListing(
    id: 'p4',
    name: 'CoolCare Services',
    specialty: 'Appliances',
    type: 'Shop',
    rating: 4.5,
    distanceKm: 4,
    categories: ['Appliances', 'Aircon'],
  ),
  ProviderListing(
    id: 'p5',
    name: 'PhoneDoc',
    specialty: 'Phones, tablets',
    type: 'Shop',
    rating: 4.4,
    distanceKm: 5,
    categories: ['Phones', 'Tablets'],
  ),
  ProviderListing(
    id: 'p6',
    name: 'Mark Dela Cruz',
    specialty: 'Laptops',
    type: 'Technician',
    rating: 4.7,
    distanceKm: 6,
    categories: ['Laptops'],
  ),
];
// const List<ProviderListing> providersCollection = [
//   ProviderListing(
//     name: 'FixTech Shop',
//     specialty: 'Laptops, phones',
//     type: 'Shop',
//     rating: 4.6,
//     distanceKm: 1.2,
//     categories: ['Laptops', 'Phones'],
//   ),
//   ProviderListing(
//     name: 'Jun Reyes',
//     specialty: 'Phone screens',
//     type: 'Technician',
//     rating: 4.8,
//     distanceKm: 2,
//     categories: ['Phones'],
//   ),
//   ProviderListing(
//     name: 'Ana Cruz',
//     specialty: 'Aircon cleaning',
//     type: 'Technician',
//     rating: 4.9,
//     distanceKm: 3,
//     categories: ['Aircon'],
//   ),
//   ProviderListing(
//     name: 'CoolCare Services',
//     specialty: 'Appliances',
//     type: 'Shop',
//     rating: 4.5,
//     distanceKm: 4,
//     categories: ['Appliances', 'Aircon'],
//   ),
//   ProviderListing(
//     name: 'PhoneDoc',
//     specialty: 'Phones, tablets',
//     type: 'Shop',
//     rating: 4.4,
//     distanceKm: 5,
//     categories: ['Phones', 'Tablets'],
//   ),
//   ProviderListing(
//     name: 'Mark Dela Cruz',
//     specialty: 'Laptops',
//     type: 'Technician',
//     rating: 4.7,
//     distanceKm: 6,
//     categories: ['Laptops'],
//   ),
// ];

// COLLECTION: categories (the "Categories" filter)
const List<String> categoriesCollection = [
  'Phones',
  'Tablets',
  'Laptops',
  'Appliances',
  'Aircon',
];

// COLLECTION: savedProviders (names of the providers the customer saved)
const List<String> savedProviderNames = [
  'FixTech Shop',
  'Jun Reyes',
  'CoolCare Services',
  'Mark Dela Cruz',
];

// /// The saved providers, looked up from [providersCollection].
// List<ProviderListing> get savedProvidersCollection => [
//       for (final p in providersCollection)
//         if (savedProviderNames.contains(p.name)) p,
//     ];

// ---------------------------------------------------------------------------
// Provider detail page placeholders (replace with each provider's document)
// ---------------------------------------------------------------------------
const List<String> shopTechnicianNames = ['Jun', 'Mark', 'Lia'];
const String providerOpenDays = 'Mon to Sat';
const String providerOpenHours = '9 AM to 6 PM';
const String providerAddress = 'Sample Street, Barangay';
const String providerCity = 'City';

// ---------------------------------------------------------------------------
// COLLECTION: quoteRequests (customer: requests the customer sent)
// ---------------------------------------------------------------------------
final List<QuoteRequest> quoteRequestsCollection = [
  QuoteRequest(
    id: 'qr1',
    device: 'iPhone 12',
    provider: 'FixTech Shop',
    issue: 'Cracked screen, touch still works but the glass is chipping.',
    status: 'Quoted',
    sentAt: DateTime(2026, 11, 28),
    price: 3500,
    eta: '1 to 2 days',
    warranty: '30 days',
    note: 'Price includes the screen and labor. Walk-ins are welcome.',
  ),
  QuoteRequest(
    id: 'qr2',
    device: 'Lenovo ThinkPad',
    provider: 'Mark Dela Cruz',
    issue: 'Laptop shuts down after a few minutes of use.',
    status: 'Quoted',
    sentAt: DateTime(2026, 11, 26),
    price: 1800,
    eta: '3 days',
    warranty: '14 days',
    note: 'Likely a failing battery. Final price after inspection.',
  ),
  QuoteRequest(
    id: 'qr3',
    device: 'Samsung A54',
    provider: 'PhoneDoc',
    issue: 'Battery drains very fast.',
    status: 'Waiting',
    sentAt: DateTime(2026, 11, 30),
  ),
  QuoteRequest(
    id: 'qr4',
    device: 'Split-type aircon',
    provider: 'CoolCare Services',
    issue: 'Not cooling and leaks water.',
    status: 'Accepted',
    sentAt: DateTime(2026, 11, 20),
    price: 1200,
    eta: '1 day',
    warranty: '30 days',
  ),
  QuoteRequest(
    id: 'qr5',
    device: 'iPad 9th gen',
    provider: 'Jun Reyes',
    issue: 'Charging port is loose.',
    status: 'Declined',
    sentAt: DateTime(2026, 11, 12),
    note: 'Sorry, parts are not available right now.',
  ),
];

/// Finds one quote request by its id (null when there is none).
QuoteRequest? quoteRequestById(String id) {
  for (final q in quoteRequestsCollection) {
    if (q.id == id) return q;
  }
  return null;
}

// ---------------------------------------------------------------------------
// COLLECTION: reviews (customer: "To review" and "Written" tabs)
// ---------------------------------------------------------------------------
final List<ReviewableRepair> reviewableRepairsCollection = [
  ReviewableRepair(
    id: 'rv1',
    device: 'iPhone 12',
    provider: 'FixTech Shop',
    finishedAt: DateTime(2026, 11, 29),
  ),
  ReviewableRepair(
    id: 'rv2',
    device: 'Split-type aircon',
    provider: 'CoolCare Services',
    finishedAt: DateTime(2026, 11, 22),
  ),
];

/// Finds one repair waiting for a review by its id (null when there is none).
ReviewableRepair? reviewableRepairById(String id) {
  for (final repair in reviewableRepairsCollection) {
    if (repair.id == id) return repair;
  }
  return null;
}

final List<WrittenReview> writtenReviewsCollection = [
  WrittenReview(
    device: 'Lenovo ThinkPad',
    provider: 'Mark Dela Cruz',
    stars: 5,
    text: 'Fixed my laptop in two days and explained everything clearly. '
        'Fair price too.',
    writtenAt: DateTime(2026, 11, 10),
  ),
  WrittenReview(
    device: 'Samsung A54',
    provider: 'PhoneDoc',
    stars: 4,
    text: 'Good work, but the repair took a day longer than promised.',
    writtenAt: DateTime(2026, 10, 18),
  ),
];

// ===========================================================================
// SHOP OWNER SIDE
// ===========================================================================

// ---------------------------------------------------------------------------
// COLLECTION: Shop Services & Rates and Service Area Defaults
// ---------------------------------------------------------------------------
const String shopDescription =
    'We repair phones, tablets and laptops, from screen and battery '
    'replacements to charging port fixes.';

const List<String> shopSelectedSpecialties = ['Phone repair', 'Laptops'];
const List<String> shopOperatingDays = [
  'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat',
];
const String shopDefaultWarranty = '30 days';
const int shopOpeningHour = 9;
const int shopClosingHour = 18;

const String shopServiceAddress = 'Sample Street, Barangay';
const String shopServiceCity = 'Davao City';
const String shopSelectedDistance = '5 km';
const String shopOpenDays = 'Mon to Sat';
const String shopOpenHours = '9 AM to 6 PM';

// ---------------------------------------------------------------------------
// COLLECTION: jobs (shop owner "Jobs" tab and dashboard)
// ---------------------------------------------------------------------------
final List<ShopJob> jobsCollection = [
  ShopJob(
    id: 'j1',
    device: 'Redmi 9A screen',
    customer: 'Maria Santos',
    tech: 'Jun',
    status: 'Repairing',
    progress: 0.62,
    updatedAt: DateTime(2026, 11, 24),
  ),
  ShopJob(
    id: 'j2',
    device: 'Samsung A54 battery',
    customer: 'Kim Cruz',
    tech: 'Mark',
    status: 'Repairing',
    progress: 0.30,
    updatedAt: DateTime(2026, 11, 26),
  ),
  ShopJob(
    id: 'j3',
    device: 'iPad charging port',
    customer: 'Liza Ramos',
    tech: 'Jun',
    status: 'Repairing',
    progress: 0.80,
    updatedAt: DateTime(2026, 11, 27),
  ),
  ShopJob(
    id: 'j4',
    device: 'Vivo Y20 screen',
    customer: 'Ken Villanueva',
    tech: 'Lia',
    status: 'Repairing',
    progress: 0.15,
    updatedAt: DateTime(2026, 11, 28),
  ),
  ShopJob(
    id: 'j5',
    device: 'Laptop battery',
    customer: 'Joy Tan',
    tech: 'Lia',
    status: 'Issue',
    note: 'Part delayed.',
    updatedAt: DateTime(2026, 11, 25),
  ),
  ShopJob(
    id: 'j6',
    device: 'Dell Inspiron keyboard',
    customer: 'Paolo Reyes',
    tech: 'Mark',
    status: 'Pending',
    updatedAt: DateTime(2026, 11, 29),
  ),
  ShopJob(
    id: 'j7',
    device: 'Aircon cleaning',
    customer: 'Ana Lim',
    tech: 'Lia',
    status: 'Pending',
    updatedAt: DateTime(2026, 11, 30),
  ),
  ShopJob(
    id: 'j8',
    device: 'Earbuds left side',
    customer: 'Maria Santos',
    tech: 'Jun',
    status: 'Complete',
    progress: 1,
    updatedAt: DateTime(2026, 10, 30),
  ),
  ShopJob(
    id: 'j9',
    device: 'Rice cooker',
    customer: 'Kim Cruz',
    tech: 'Mark',
    status: 'Complete',
    progress: 1,
    updatedAt: DateTime(2026, 10, 12),
  ),
];

// ---------------------------------------------------------------------------
// COLLECTION: shopQuoteRequests (shop owner: requests customers sent)
// A getter, because the timestamps are relative to "now".
// ---------------------------------------------------------------------------

/// Test helper: [count] placeholder photo URLs.
List<String> _photos(String seed, int count) => [
      for (var i = 1; i <= count; i++)
        'https://picsum.photos/seed/$seed$i/800/600',
    ];

List<ShopQuoteRequest> get shopQuoteRequestsCollection {
  final now = DateTime.now();

  return [
    ShopQuoteRequest(
      id: 'q1',
      device: 'iPhone 12',
      customer: 'Maria Santos',
      issue: 'Screen cracked, touch still works.',
      photoUrls: _photos('phone', 6), // shows +3
      receivedAt: now.subtract(const Duration(hours: 2)),
    ),
    ShopQuoteRequest(
      id: 'q2',
      device: 'Lenovo laptop',
      customer: 'Paolo Reyes',
      issue: "Won't boot after a power cut.",
      photoUrls: _photos('laptop', 4), // shows +1
      receivedAt: now.subtract(const Duration(hours: 5)),
    ),
    ShopQuoteRequest(
      id: 'q3',
      device: 'Split aircon',
      customer: 'Ana Lim',
      issue: 'Not cooling, leaks water.',
      photoUrls: _photos('aircon', 5), // shows +2
      receivedAt: now.subtract(const Duration(days: 1)),
    ),
    ShopQuoteRequest(
      id: 'q4',
      device: 'Samsung A54',
      customer: 'Kim Cruz',
      issue: 'Battery drains very fast.',
      status: 'Quoted',
      price: 1200,
      eta: '1 day',
      warranty: '30 days',
      receivedAt: now.subtract(const Duration(days: 2)),
    ),
    ShopQuoteRequest(
      id: 'q5',
      device: 'iPad 9th gen',
      customer: 'Ken Villanueva',
      issue: 'Charging port is loose.',
      status: 'Quoted',
      price: 2200,
      eta: '2 days',
      warranty: '30 days',
      receivedAt: now.subtract(const Duration(days: 3)),
    ),
    ShopQuoteRequest(
      id: 'q6',
      device: 'Redmi 9A screen',
      customer: 'Liza Ramos',
      issue: 'Cracked screen.',
      status: 'Accepted',
      price: 1800,
      eta: '1 day',
      warranty: '14 days',
      receivedAt: now.subtract(const Duration(days: 5)),
    ),
    ShopQuoteRequest(
      id: 'q7',
      device: 'Rice cooker',
      customer: 'Joy Tan',
      issue: 'Does not heat up.',
      status: 'Declined',
      receivedAt: now.subtract(const Duration(days: 8)),
    ),
  ];
}

// ---------------------------------------------------------------------------
// COLLECTION: staff (technicians working at the shop)
// ---------------------------------------------------------------------------
const List<StaffMember> staffCollection = [
  StaffMember(
    id: 's1',
    name: 'Jun Reyes',
    specialty: 'Phone repair',
    busy: true,
  ),
  StaffMember(
    id: 's2',
    name: 'Lia Santos',
    specialty: 'Laptop repair',
  ),
  StaffMember(
    id: 's3',
    name: 'Paolo Cruz',
    specialty: 'Appliance repair',
    busy: true,
  ),
];

// ---------------------------------------------------------------------------
// COLLECTION: staffRequests (invites the shop sent, join requests received)
// A getter, because the timestamps are relative to "now".
// ---------------------------------------------------------------------------
List<StaffRequest> get staffRequestsCollection => [
      StaffRequest(
        id: 'p1',
        name: 'Juan Dela Cruz',
        direction: 'sent',
        createdAt: DateTime.now(),
      ),
      StaffRequest(
        id: 'p2',
        name: 'Mark Santos',
        direction: 'received',
        specialty: 'Appliance repair',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ];

// ---------------------------------------------------------------------------
// COLLECTION: availableTechnicians (independent technicians a shop can invite)
// ---------------------------------------------------------------------------
const List<AvailableTechnician> availableTechniciansCollection = [
  AvailableTechnician(
    id: 't1',
    name: 'Juan Dela Cruz',
    specialty: 'Phone repair',
    verified: true,
  ),
  AvailableTechnician(
    id: 't2',
    name: 'Juana Reyes',
    specialty: 'Laptop repair',
    verified: true,
  ),
  AvailableTechnician(
    id: 't3',
    name: 'Mark Santos',
    specialty: 'Appliance repair',
  ),
  AvailableTechnician(
    id: 't4',
    name: 'Ana Lim',
    specialty: 'TV repair',
    verified: true,
  ),
  AvailableTechnician(
    id: 't5',
    name: 'Paolo Cruz',
    specialty: 'Phone repair',
  ),
  AvailableTechnician(
    id: 't6',
    name: 'Carla Mendoza',
    specialty: 'Aircon repair',
    verified: true,
  ),
];


// ---------------------------------------------------------------------------
// COLLECTION: shopReviews (shop owner: reviews customers left for the shop)
// ---------------------------------------------------------------------------
final List<ShopReview> shopReviewsCollection = [
  ShopReview(
    id: 'sr1',
    customer: 'Maria Santos',
    device: 'Earbuds left side',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Fixed in one day and explained the problem clearly.',
    writtenAt: DateTime(2026, 11, 30),
  ),
  ShopReview(
    id: 'sr2',
    customer: 'Ana Lim',
    device: 'Aircon cleaning',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Very thorough cleaning and he arrived right on time.',
    writtenAt: DateTime(2026, 11, 28),
  ),
  ShopReview(
    id: 'sr3',
    customer: 'Ken Villanueva',
    device: 'Vivo Y20 screen',
    quality: 5,
    speed: 4,
    price: 5,
    text: 'Screen looks brand new. Fair price too.',
    writtenAt: DateTime(2026, 11, 26),
  ),
  ShopReview(
    id: 'sr4',
    customer: 'Liza Ramos',
    device: 'iPad charging port',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Charges perfectly now. Great service.',
    writtenAt: DateTime(2026, 11, 24),
  ),
  ShopReview(
    id: 'sr5',
    customer: 'Paolo Reyes',
    device: 'Dell Inspiron keyboard',
    quality: 5,
    speed: 5,
    price: 4,
    text: 'Quick and honest service. Would come back.',
    showName: false,
    writtenAt: DateTime(2026, 11, 21),
  ),
  ShopReview(
    id: 'sr6',
    customer: 'Joy Tan',
    device: 'Laptop battery',
    quality: 4,
    speed: 3,
    price: 4,
    text: 'Good battery, but the part took longer than expected.',
    writtenAt: DateTime(2026, 11, 18),
  ),
  ShopReview(
    id: 'sr7',
    customer: 'Ken Villanueva',
    device: 'Redmi 9A screen',
    quality: 4,
    speed: 3,
    price: 5,
    text: 'Great quality and very affordable. A bit slow though.',
    writtenAt: DateTime(2026, 11, 17),
  ),
  ShopReview(
    id: 'sr8',
    customer: 'Maria Santos',
    device: 'Redmi 9A screen',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Friendly staff and the phone works like new.',
    writtenAt: DateTime(2026, 11, 15),
  ),
  ShopReview(
    id: 'sr9',
    customer: 'Kim Cruz',
    device: 'Rice cooker',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'It heats up again. Thank you!',
    writtenAt: DateTime(2026, 11, 12),
  ),
  ShopReview(
    id: 'sr10',
    customer: 'Joy Tan',
    device: 'Lenovo laptop',
    quality: 4,
    speed: 5,
    price: 5,
    text: 'Fast turnaround and a clear explanation of the fix.',
    writtenAt: DateTime(2026, 11, 9),
  ),
  ShopReview(
    id: 'sr11',
    customer: 'Ana Lim',
    device: 'Split aircon',
    quality: 5,
    speed: 5,
    price: 4,
    text: 'Cooling again. A little pricey but worth it.',
    writtenAt: DateTime(2026, 11, 5),
  ),
  ShopReview(
    id: 'sr12',
    customer: 'Paolo Reyes',
    device: 'Dell Inspiron keyboard',
    quality: 4,
    speed: 2,
    price: 4,
    text: 'Good repair, but it took way too long.',
    showName: false,
    writtenAt: DateTime(2026, 11, 2),
  ),
  ShopReview(
    id: 'sr13',
    customer: 'Ken Villanueva',
    device: 'iPhone 12',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Perfect screen replacement.',
    showName: false,
    writtenAt: DateTime(2026, 10, 30),
  ),
  ShopReview(
    id: 'sr14',
    customer: 'Ken Villanueva',
    device: 'iPad charging port',
    quality: 4,
    speed: 2,
    price: 4,
    text: 'Works fine now, but I waited almost two weeks.',
    writtenAt: DateTime(2026, 10, 27),
  ),
  ShopReview(
    id: 'sr15',
    customer: 'Liza Ramos',
    device: 'iPad 9th gen',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Honest advice and a quick fix.',
    writtenAt: DateTime(2026, 10, 24),
  ),
  ShopReview(
    id: 'sr16',
    customer: 'Joy Tan',
    device: 'Rice cooker',
    quality: 5,
    speed: 5,
    price: 5,
    text: 'Cheap and fast. Thanks!',
    writtenAt: DateTime(2026, 10, 20),
  ),
  ShopReview(
    id: 'sr17',
    customer: 'Kim Cruz',
    device: 'Samsung A54 battery',
    quality: 5,
    speed: 3,
    price: 4,
    text: 'Good work, but it took a day longer than promised.',
    writtenAt: DateTime(2026, 10, 18),
  ),
  ShopReview(
    id: 'sr18',
    customer: 'Liza Ramos',
    device: 'Redmi 9A screen',
    quality: 4,
    speed: 3,
    price: 4,
    text: 'Nice work. The wait was a bit long.',
    writtenAt: DateTime(2026, 10, 15),
  ),
];


// ===========================================================================
// TECHNICIAN SIDE
// ===========================================================================


// ---------------------------------------------------------------------------
// COLLECTION: Technician Service Area Defaults
// ---------------------------------------------------------------------------
const String techServiceAddress = 'Sample Street, Barangay';
const String techServiceCity = 'Davao City';
const List<String> techTravelDistances = ['3 km', '5 km', '10 km', '15 km'];
const String techSelectedDistance = '5 km';
const String techOpenDays = 'Mon to Sat';
const String techOpenHours = '9 AM to 6 PM';


// ---------------------------------------------------------------------------
// COLLECTION: Technician Services & Rates Defaults
// ---------------------------------------------------------------------------
const String techDescription = 
    'I specialize in fixing smartphone screens, battery replacements, '
    'and water damage. With over 5 years of experience, I guarantee quality '
    'work and fast turnaround times.';

const List<String> techSelectedSpecialties = ['Phone repair', 'Tablets'];
const List<String> techAvailableDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
const String techDefaultWarranty = '30 days';
const int techOpeningHour = 9;
const int techClosingHour = 18;

const List<String> techSpecialtyOptions = [
  'Phone repair',
  'Tablets',
  'Laptops',
  'Aircon',
  'Appliances',
];

const List<String> techWarrantyOptions = [
  '7 days',
  '14 days',
  '30 days',
  '60 days',
  '90 days',
  'No warranty',
];

// ---------------------------------------------------------------------------
// COLLECTION: technicianJobs
// These are repairs assigned to an independent technician.
// Separate from the shop owner's jobsCollection.
// ---------------------------------------------------------------------------

final List<ShopJob> techJobsCollection = [
  ShopJob(
    id: 'tj1',
    device: 'iPhone 12 screen',
    customer: 'Alex Santos',
    tech: 'Lia',
    status: 'Repairing',
    progress: 0.65,
    updatedAt: DateTime(2026, 12, 5),
  ),
  ShopJob(
    id: 'tj2',
    device: 'Lenovo laptop keyboard',
    customer: 'Mark Reyes',
    tech: 'Lia',
    status: 'Repairing',
    progress: 0.35,
    updatedAt: DateTime(2026, 12, 6),
  ),
  ShopJob(
    id: 'tj3',
    device: 'Samsung A54 battery',
    customer: 'Kim Cruz',
    tech: 'Lia',
    status: 'Issue',
    note: 'Replacement battery is not yet available.',
    updatedAt: DateTime(2026, 12, 4),
  ),
  ShopJob(
    id: 'tj4',
    device: 'Dell laptop cleaning',
    customer: 'Paolo Reyes',
    tech: 'Lia',
    status: 'Pending',
    updatedAt: DateTime(2026, 12, 7),
  ),
  ShopJob(
    id: 'tj5',
    device: 'Redmi Note 12 charging port',
    customer: 'Maria Lim',
    tech: 'Lia',
    status: 'Complete',
    progress: 1,
    updatedAt: DateTime(2026, 12, 2),
  ),
];

// ---------------------------------------------------------------------------
// COLLECTION: technicianQuoteRequests
// Separate quote requests for the independent technician.
// ---------------------------------------------------------------------------

List<ShopQuoteRequest> get techQuoteRequestsCollection {
  final now = DateTime.now();

  return [
    ShopQuoteRequest(
      id: 'tq1',
      photoUrls: _photos('phone', 6), // shows +3
      device: 'iPhone 13',
      customer: 'Daniel Cruz',
      issue: 'Screen is cracked and needs replacement.',
      receivedAt: now.subtract(const Duration(hours: 2)),
      status: 'New',
    ),
    ShopQuoteRequest(
      id: 'tq2',
      device: 'HP Pavilion laptop',
      customer: 'Angela Reyes',
      issue: 'Laptop overheats after a few minutes.',
      receivedAt: now.subtract(const Duration(hours: 5)),
      status: 'New',
    ),
    ShopQuoteRequest(
      id: 'tq3',
      device: 'Samsung A32',
      customer: 'Joshua Lim',
      issue: 'Charging port is loose.',
      receivedAt: now.subtract(const Duration(days: 1)),
      status: 'Quoted',
      price: 1200,
      eta: '2 days',
      warranty: '30 days',
    ),
  ];
}


// ===========================================================================
// STATS (dashboard and profile numbers)
// ===========================================================================

// ---------------------------------------------------------------------------
// Admin statistics
// ---------------------------------------------------------------------------
const int adminTotalUsers = 1248;
const int adminProvidersCount = 312;
const int adminActiveRepairs = 86;
const int adminAwaitingVerification = 14;

const int adminPendingVerificationsCount = 14;
const String adminOldestVerificationWait = 'Oldest request waiting 3 days';

const int adminOpenReportsCount = 3;
const String adminOpenReportsNote = '1 is about a review';

const int adminRepairsWithIssuesCount = 4;
const String adminRepairsWithIssuesNote = 'Open for more than 7 days';

const List<(String, int)> adminSignUpsPerMonth = [
  ('Jun', 45),
  ('Jul', 62),
  ('Aug', 54),
  ('Sep', 78),
  ('Oct', 88),
  ('Nov', 120),
];

// ---------------------------------------------------------------------------
// COLLECTION: adminUsers (admin "Users" tab directory)
// ---------------------------------------------------------------------------
final List<AdminUserEntry> adminUsersCollection = [
  AdminUserEntry(
    id: 'u1',
    name: 'Maria Santos',
    email: 'maria.santos@email.com',
    role: 'Customer',
    status: 'Active',
    joinedAt: DateTime(2026, 11, 12),
  ),
  AdminUserEntry(
    id: 'u2',
    name: 'Jun Reyes',
    email: 'jun.reyes@email.com',
    role: 'Technician',
    status: 'Verified',
    joinedAt: DateTime(2026, 10, 28),
  ),
  AdminUserEntry(
    id: 'u3',
    name: 'FixTech Shop',
    email: 'contact@fixtechshop.com',
    role: 'Shop',
    status: 'Verified',
    joinedAt: DateTime(2026, 10, 3),
  ),
  AdminUserEntry(
    id: 'u4',
    name: 'Mark Dela Cruz',
    email: 'mark.delacruz@email.com',
    role: 'Technician',
    status: 'Unverified',
    joinedAt: DateTime(2026, 11, 30),
  ),
  AdminUserEntry(
    id: 'u5',
    name: 'Kim Cruz',
    email: 'kim.cruz@email.com',
    role: 'Customer',
    status: 'Suspended',
    joinedAt: DateTime(2026, 9, 14),
  ),
  AdminUserEntry(
    id: 'u6',
    name: 'Ana Cruz',
    email: 'ana.cruz@email.com',
    role: 'Technician',
    status: 'Verified',
    joinedAt: DateTime(2026, 9, 2),
  ),
  AdminUserEntry(
    id: 'u7',
    name: 'Paolo Reyes',
    email: 'paolo.reyes@email.com',
    role: 'Customer',
    status: 'Active',
    joinedAt: DateTime(2026, 8, 21),
  ),
  AdminUserEntry(
    id: 'u8',
    name: 'Carla Mendoza',
    email: 'carla.mendoza@email.com',
    role: 'Technician',
    status: 'Verified',
    joinedAt: DateTime(2026, 8, 9),
  ),
];

// ---------------------------------------------------------------------------
// COLLECTION: adminReports (admin "Reports" tab)
// A getter, because the timestamps are relative to "now".
// ---------------------------------------------------------------------------
List<AdminReport> get adminReportsCollection {
  final now = DateTime.now();
  return [
    // Open reports (3)
    AdminReport(
      id: 'rep1',
      type: 'Shop report',
      title: 'CoolCare Services',
      description:
          'Overcharged after the agreed quote. Final bill was higher than ₱1,200.',
      reporter: 'Maria Santos',
      createdAt: now.subtract(const Duration(hours: 2)),
      status: 'Open',
    ),
    AdminReport(
      id: 'rep2',
      type: 'Review flagged',
      title: 'Review on FixTech Shop',
      description: 'Flagged for abusive language in the written review.',
      reporter: 'Kim Cruz',
      createdAt: now.subtract(const Duration(hours: 6)),
      status: 'Open',
    ),
    AdminReport(
      id: 'rep3',
      type: 'Technician report',
      title: 'Ana Cruz',
      description: 'Did not show up for the booked aircon cleaning.',
      reporter: 'Ken Villanueva',
      createdAt: now.subtract(const Duration(days: 1)),
      status: 'Open',
    ),

    // Resolved reports (12)
    for (int i = 1; i <= 12; i++)
      AdminReport(
        id: 'rep_res_$i',
        type: i.isEven ? 'Review flagged' : 'Shop report',
        title: i.isEven ? 'Review on PhoneDoc' : 'FixTech Shop',
        description: i.isEven
            ? 'Flagged comment reviewed and moderated.'
            : 'Billing dispute resolved with customer and shop.',
        reporter: 'Customer #$i',
        createdAt: now.subtract(Duration(days: i + 2)),
        status: 'Resolved',
        resolution: i.isEven ? 'Review removed' : 'Action taken',
      ),
  ];
}

// ---------------------------------------------------------------------------
// Admin Report Action Modal defaults
// ---------------------------------------------------------------------------
const List<String> adminSuspensionLengths = [
  '3 days',
  '7 days',
  '30 days',
  'Permanent',
];

const String adminDefaultShopWarningMessage =
    'We received a report that the final bill was higher than the agreed '
    'quote. Please keep to the quoted price. Another report may lead to a '
    'longer suspension.';

const String adminDefaultTechnicianWarningMessage =
    'We received a report regarding a missed booking. Please ensure timely '
    'communication and attendance for scheduled appointments.';


// const List<AdminAnnouncement> adminAnnouncementsCollection = [
//   AdminAnnouncement(
//     id: 'ann1',
//     audience: 'All users',
//     status: AnnouncementStatus.scheduled,
//     title: 'Scheduled maintenance on Dec 12',
//     message:
//         'RepairLink will be offline for about 30 minutes while we upgrade our servers.',
//     footerLabel: 'Goes out Dec 12 · 11:00 PM',
//     actionLabel: 'Edit',
//   ),
//   AdminAnnouncement(
//     id: 'ann2',
//     audience: 'Customers',
//     status: AnnouncementStatus.published,
//     title: 'Send photos with quote requests',
//     message:
//         'You can now attach up to 6 photos when you ask a shop or technician for a quote.',
//     footerLabel: 'Sent Dec 2 · 936 recipients',
//     actionLabel: 'View',
//   ),
//   AdminAnnouncement(
//     id: 'ann3',
//     audience: 'Providers',
//     status: AnnouncementStatus.published,
//     title: 'Holiday hours reminder',
//     message:
//         'Update your opening days and hours in Services and rates before the holidays.',
//     footerLabel: 'Sent Nov 28 · 312 recipients',
//     actionLabel: 'View',
//   ),
//   AdminAnnouncement(
//     id: 'ann4',
//     audience: 'Providers',
//     status: AnnouncementStatus.draft,
//     title: 'How verification works',
//     message:
//         'Upload a clear permit or ID and a selfie. Most reviews finish within 3 days.',
//     footerLabel: 'Edited 2d ago',
//     actionLabel: 'Continue editing',
//   ),
// ];


// Customer
const List<(String, int)> customerStatusCounts = [
  ('Pending', 1),
  ('Repairing', 2),
  ('Complete', 5),
  ('Issue', 1),
];

const List<(String, int)> customerRepairsPerMonth = [
  ('Jun', 2),
  ('Jul', 3),
  ('Aug', 2),
  ('Sep', 4),
  ('Oct', 3),
  ('Nov', 6),
];

const List<(String, int)> customerProfileStats = [
  ('Repairs', 8),
  ('Reviews', 5),
  ('Saved', 4),
];

// Shop owner
const List<(String, int)> shopStatusCounts = [
  ('Quotes', 3),
  ('Repairing', 4),
  ('Ready', 1),
  ('Issue', 1),
];

const List<(String, int)> shopRepairsPerMonth = [
  ('Jun', 8),
  ('Jul', 11),
  ('Aug', 9),
  ('Sep', 14),
  ('Oct', 12),
  ('Nov', 18),
];

const List<(String, int)> shopProfileStats = [
  ('Repairs', 24),
  ('Reviews', 18),
  ('Staffs', 3),
];

const double shopEarningsThisMonth = 48500;
const int shopEarningsChangePercent = 12;


// ---------------------------------------------------------------------------
// Technician statistics
// ---------------------------------------------------------------------------

const List<(String, int)> techStatusCounts = [
  ('Repairing', 2),
  ('Pending', 1),
  ('Complete', 1),
  ('Issue', 1),
];

const double techEarningsThisMonth = 12500;
const int techEarningsChangePercent = 8;



// ---------------------------------------------------------------------------
// Technician profile
// ---------------------------------------------------------------------------
const String techSampleName = 'Jun Reyes';
const String techSampleEmail = 'jun.reyes@email.com';
const String techSpecialty = 'Phone repair';
const bool techVerified = true;
const int techShopInvitationCount = 1;

const List<(String, num)> techProfileStats = [
  ('Repairs', 24),
  ('Reviews', 18),
  ('Rating', 4.8),
];

// Technician reviews: reuses the shop sample reviews for now.
final List<ShopReview> techReviewsCollection = shopReviewsCollection;

// Technician shop invitations.
// 'received' = a shop invited you, 'sent' = you asked to join.
List<StaffRequest> get techShopRequestsCollection => [
      StaffRequest(
        id: 'ts1',
        name: 'FixTech Shop',
        direction: 'received',
        message: "We'd like you to join our shop as a technician.",
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      StaffRequest(
        id: 'ts2',
        name: 'PhoneDoc',
        direction: 'sent',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];