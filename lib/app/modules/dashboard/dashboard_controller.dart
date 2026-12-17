import 'package:get/get.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../data/models/appointment_model.dart';
import '../../data/services/appointment_service.dart';

class DashboardController extends GetxController {
  final _appointmentService = Get.find<AppointmentService>();
  final dailyAppointments = <AppointmentModel>[].obs;
  final upcomingAppointments = <AppointmentModel>[].obs;
  final focusedDay = DateTime.now().obs;
  final selectedDay = DateTime.now().obs;
  final isExpanded = false.obs;
  final calendarFormat = CalendarFormat.month.obs;
  final statusFilter = 'All'.obs;

  void toggleExpand() {
    isExpanded.value = !isExpanded.value;
  }

  void toggleCalendarFormat() {
    calendarFormat.value = calendarFormat.value == CalendarFormat.month
        ? CalendarFormat.week
        : CalendarFormat.month;
  }

  void setStatusFilter(String filter) {
    statusFilter.value = filter;
  }

  void goToToday() {
    final now = DateTime.now();
    selectedDay.value = now;
    focusedDay.value = now;
    statusFilter.value = 'All';
    _filterAppointments();
  }

  /// Normalizes any stored status alias (e.g. 'Advance Booked' -> 'Advance')
  static String normalizeStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'advance':
      case 'advance booked':
        return 'Advance';
      case 'inprogress':
      case 'in progress':
      case 'in-progress':
        return 'InProgress';
      case 'confirm':
      case 'confirmed':
        return 'Confirm';
      case 'waiting':
        return 'Waiting';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'inquiry':
      default:
        return 'Inquiry';
    }
  }

  /// Returns allowed statuses based on whether [date] is Past, Today, or Future:
  /// - Past Dates: Completed, Cancelled
  /// - Future Dates: Advance, Inquiry
  /// - Today: Live operational statuses
  List<String> getAllowedStatusesForDate(DateTime date, {String? currentStatus}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(date.year, date.month, date.day);

    final List<String> base;
    if (targetDay.isBefore(today)) {
      base = ['Completed', 'Cancelled'];
    } else if (targetDay.isAfter(today)) {
      base = ['Advance', 'Inquiry'];
    } else {
      base = [
        'InProgress',
        'Waiting',
        'Confirm',
        'Inquiry',
        'Advance',
        'Completed',
        'Cancelled',
      ];
    }

    if (currentStatus != null && currentStatus.trim().isNotEmpty) {
      final norm = normalizeStatus(currentStatus);
      if (!base.contains(norm)) {
        return [...base, norm];
      }
    }
    return base;
  }

  /// Dynamically builds ONLY statuses present (`count > 0`) on the selected date,
  /// ordered by Past / Today / Future priority.
  List<Map<String, dynamic>> get availableStatusFilters {
    if (dailyAppointments.isEmpty) return [];

    final Map<String, int> counts = {};
    for (final app in dailyAppointments) {
      final key = normalizeStatus(app.status);
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final preferredOrder = getAllowedStatusesForDate(selectedDay.value);
    final List<Map<String, dynamic>> result = [];

    for (final statusKey in preferredOrder) {
      final c = counts[statusKey] ?? 0;
      if (c > 0) {
        result.add({'key': statusKey, 'count': c});
      }
    }

    // Include any leftover legacy status present in today's/past data if > 0
    for (final entry in counts.entries) {
      if (entry.value > 0 && !preferredOrder.contains(entry.key)) {
        result.add({'key': entry.key, 'count': entry.value});
      }
    }

    return result;
  }

  List<AppointmentModel> get filteredDailyAppointments {
    if (statusFilter.value == 'All') {
      return dailyAppointments;
    }
    return dailyAppointments
        .where((a) => normalizeStatus(a.status) == statusFilter.value)
        .toList();
  }

  List<AppointmentModel> getEventsForDay(DateTime day) {
    return _appointmentService.allAppointments
        .where((app) =>
            isSameDay(app.bookingDateTime, day) ||
            isSameDay(app.visitingDateTime, day))
        .toList();
  }

  double get dailyRevenue => dailyAppointments
      .where((a) => a.status.toLowerCase() != 'cancelled')
      .fold(0.0, (sum, a) => sum + a.amount);

  int get pendingCount => dailyAppointments
      .where((a) {
        final s = a.status.toLowerCase();
        return s != 'completed' && s != 'cancelled';
      })
      .length;

  int get completedCount => dailyAppointments
      .where((a) => a.status.toLowerCase() == 'completed')
      .length;

  @override
  void onInit() {
    super.onInit();
    // Ensure stream is actively bound
    _appointmentService.bindAppointmentsStream();
    // Listen to changes in all appointments to update daily view
    ever(_appointmentService.allAppointments, (_) => _filterAppointments());
    _filterAppointments();
  }

  @override
  void onReady() {
    super.onReady();
    _filterAppointments();
  }

  void _filterAppointments() {
    final list = _appointmentService.allAppointments
        .where((app) =>
            isSameDay(app.bookingDateTime, selectedDay.value) ||
            isSameDay(app.visitingDateTime, selectedDay.value))
        .toList();
    list.sort((a, b) => a.bookingDateTime.compareTo(b.bookingDateTime));
    dailyAppointments.assignAll(list);

    // Upcoming appointments strictly from tomorrow onwards (non-completed, non-cancelled)
    final now = DateTime.now();
    final startOfTomorrow = DateTime(now.year, now.month, now.day + 1);
    final upcoming = _appointmentService.allAppointments.where((app) {
      final s = app.status.toLowerCase();
      if (s == 'completed' || s == 'cancelled') return false;
      return !app.visitingDateTime.isBefore(startOfTomorrow);
    }).toList();
    upcoming.sort((a, b) => a.visitingDateTime.compareTo(b.visitingDateTime));
    upcomingAppointments.assignAll(upcoming.take(5).toList());
  }

  /// Public method to refresh filter when screen or tab changes
  void filterAppointments() {
    _filterAppointments();
  }

  void onDaySelected(DateTime selected, DateTime focused) {
    selectedDay.value = selected;
    focusedDay.value = focused;
    statusFilter.value = 'All';
    _filterAppointments();
  }

  void addAppointment(AppointmentModel appointment) {
    _appointmentService.addAppointment(appointment);
  }

  void updateAppointment(AppointmentModel updatedApp) {
    _appointmentService.updateAppointment(updatedApp);
  }

  void deleteAppointment(String id) {
    _appointmentService.deleteAppointment(id);
  }
}
