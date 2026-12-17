import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/translations/dynamic_translation_service.dart';
import '../../data/models/appointment_model.dart';
import '../../routes/app_routes.dart';
import 'dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  Future<void> _openBookAppointment({AppointmentModel? appointment}) async {
    await Get.toNamed(
      Routes.BOOK_APPOINTMENT,
      arguments: appointment ?? controller.selectedDay.value,
    );
    controller.filterAppointments();
  }

  @override
  Widget build(BuildContext context) {
    final storage = GetStorage();
    final parlorName =
        (storage.read('parlorName')?.toString().trim().isNotEmpty ?? false)
        ? storage.read('parlorName').toString().trim()
        : 'Maans Salon';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.primary,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "dashboard".tr,
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryLight,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    parlorName,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondaryLight,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Obx(() {
            final isToday = isSameDay(
              controller.selectedDay.value,
              DateTime.now(),
            );
            if (isToday) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: InkWell(
                onTap: controller.goToToday,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    "today".tr,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            );
          }),
          Obx(() {
            final isWeek =
                controller.calendarFormat.value == CalendarFormat.week;
            return Padding(
              padding: const EdgeInsets.only(right: 14),
              child: InkWell(
                onTap: controller.toggleCalendarFormat,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F6F8),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isWeek
                            ? Icons.calendar_view_month_rounded
                            : Icons.calendar_view_week_rounded,
                        size: 14,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isWeek ? "month".tr : "week".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.shade200, height: 1.0),
        ),
      ),
      body: Column(
        children: [
          // Collapsible Compact Calendar Surface
          Obx(
            () => AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: controller.isExpanded.value
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: _buildCalendar(),
              secondChild: const SizedBox(width: double.infinity, height: 0),
            ),
          ),

          // Bottom Orders / Schedule Workspace
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Drag Handle + Selected Date + Meaningful Filter/Summary Bar
                  GestureDetector(
                    onVerticalDragUpdate: (details) {
                      if (details.delta.dy < -3) {
                        controller.isExpanded.value = true;
                      } else if (details.delta.dy > 3) {
                        controller.isExpanded.value = false;
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.grey.shade200,
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: controller.toggleExpand,
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 2,
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 3.5,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  Obx(
                                    () => Icon(
                                      controller.isExpanded.value
                                          ? Icons.keyboard_arrow_down_rounded
                                          : Icons.keyboard_arrow_up_rounded,
                                      color: Colors.grey.shade500,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _buildHeaderRow(),
                          Obx(() {
                            if (controller.dailyAppointments.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _buildFilterAndRevenueBar(),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                  // Orders Content (Selected Day Orders OR Meaningful Empty + Upcoming + Shortcuts)
                  Expanded(child: _buildMainContent()),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: "dashboard_fab",
        onPressed: () => _openBookAppointment(),
        backgroundColor: AppColors.primary,
        elevation: 3,
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        label: Text(
          "book_order".tr,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      child: Obx(() {
        return TableCalendar<AppointmentModel>(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: controller.focusedDay.value,
          calendarFormat: controller.calendarFormat.value,
          availableGestures: AvailableGestures.horizontalSwipe,
          rowHeight: 37,
          daysOfWeekHeight: 22,
          selectedDayPredicate: (day) =>
              isSameDay(controller.selectedDay.value, day),
          onDaySelected: controller.onDaySelected,
          onFormatChanged: (format) => controller.calendarFormat.value = format,
          onPageChanged: (focused) => controller.focusedDay.value = focused,
          eventLoader: controller.getEventsForDay,
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            headerPadding: const EdgeInsets.symmetric(vertical: 4),
            leftChevronMargin: const EdgeInsets.only(left: 4),
            rightChevronMargin: const EdgeInsets.only(right: 4),
            leftChevronIcon: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.secondary,
              size: 22,
            ),
            rightChevronIcon: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondary,
              size: 22,
            ),
            titleTextStyle: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary,
            ),
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
            weekendStyle: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary.withValues(alpha: 0.75),
            ),
          ),
          calendarStyle: CalendarStyle(
            cellMargin: const EdgeInsets.all(3),
            defaultTextStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.secondary,
            ),
            weekendTextStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
            outsideTextStyle: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
            todayDecoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            todayTextStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
            selectedDecoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            selectedTextStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            markersMaxCount: 3,
            markerSize: 4.5,
            markerMargin: const EdgeInsets.symmetric(horizontal: 1),
            markerDecoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildHeaderRow() {
    return Obx(() {
      final selected = controller.selectedDay.value;
      final isToday = isSameDay(selected, DateTime.now());
      final totalRevenue = controller.dailyRevenue;
      final hasOrders = controller.dailyAppointments.isNotEmpty;

      return Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    DateFormat('EEE, dd MMM yyyy').format(selected),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryLight,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isToday) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      "today".tr,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF9A7812),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (hasOrders)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E7B68).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "₹${totalRevenue.toStringAsFixed(0)}",
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E7B68),
                ),
              ),
            ),
        ],
      );
    });
  }

  /// Dynamic filter chips: ONLY statuses actually present on the selected date (`count > 0`)
  Widget _buildFilterAndRevenueBar() {
    return Obx(() {
      final total = controller.dailyAppointments.length;
      final filters = controller.availableStatusFilters;
      final current = controller.statusFilter.value;

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _buildFilterChip(
              keyName: 'All',
              label: "${"all_filter".tr} ($total)",
              isSelected: current == 'All',
              color: AppColors.secondary,
            ),
            ...filters.map((item) {
              final statusKey = item['key'] as String;
              final count = item['count'] as int;
              final dummyApp = AppointmentModel(
                id: '',
                clientName: '',
                mobileNumber: '',
                serviceName: '',
                category: '',
                visitingDateTime: DateTime.now(),
                bookingDateTime: DateTime.now(),
                status: statusKey,
                amount: 0,
              );
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: _buildFilterChip(
                  keyName: statusKey,
                  label:
                      "${dummyApp.statusKey.tr.replaceAll('\n', ' ')} ($count)",
                  isSelected: current == statusKey,
                  color: dummyApp.statusColor,
                  showDot: true,
                ),
              );
            }),
          ],
        ),
      );
    });
  }

  Widget _buildFilterChip({
    required String keyName,
    required String label,
    required bool isSelected,
    required Color color,
    bool showDot = false,
  }) {
    return InkWell(
      onTap: () => controller.setStatusFilter(keyName),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? color : const Color(0xFFF6F7F9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    return Obx(() {
      if (controller.dailyAppointments.isEmpty) {
        final isToday = isSameDay(controller.selectedDay.value, DateTime.now());
        if (!isToday || controller.upcomingAppointments.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: Text(
                isToday ? "no_appointments".tr : "no_orders_selected_date".tr,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ),
          );
        }

        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "upcoming_bookings".tr,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryLight,
                  ),
                ),
                Text(
                  "${controller.upcomingAppointments.length}",
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...controller.upcomingAppointments.map((app) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildUpcomingTile(app),
              );
            }),
          ],
        );
      }

      final list = controller.filteredDailyAppointments;
      if (list.isEmpty) {
        return Center(
          child: TextButton.icon(
            onPressed: () => controller.setStatusFilter('All'),
            icon: const Icon(Icons.filter_list_off_rounded, size: 18),
            label: Text(
              "show_all_orders".tr,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        );
      }

      return ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          return _buildAppointmentCard(list[index]);
        },
      );
    });
  }

  Widget _buildUpcomingTile(AppointmentModel app) {
    return InkWell(
      onTap: () =>
          controller.onDaySelected(app.visitingDateTime, app.visitingDateTime),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    DateFormat('dd').format(app.visitingDateTime),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    DateFormat('MMM').format(app.visitingDateTime),
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Obx(() {
                    final _ = DynamicTranslationService.cacheVersion.value;
                    return Text(
                      DynamicTranslationService.translate(
                        app.serviceName.isNotEmpty
                            ? app.serviceName
                            : app.category,
                      ),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    );
                  }),
                  Text(
                    "${app.clientName} • ${DateFormat('hh:mm a').format(app.visitingDateTime)}",
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textSecondaryLight,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              "₹${app.amount.toStringAsFixed(0)}",
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(AppointmentModel appointment) {
    final statusColor = appointment.statusColor;
    final isCancelled = appointment.status.toLowerCase() == 'cancelled';
    final localizedService = DynamicTranslationService.translate(
      appointment.serviceName.isNotEmpty
          ? appointment.serviceName
          : appointment.category,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openBookAppointment(appointment: appointment),
          borderRadius: BorderRadius.circular(14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status Accent Bar
                Container(
                  width: 4.5,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(14),
                    ),
                  ),
                ),

                // Time Column
                Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFC),
                    border: Border(
                      right: BorderSide(color: Colors.grey.shade100, width: 1),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('hh:mm').format(appointment.bookingDateTime),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.textPrimaryLight,
                          decoration: isCancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      Text(
                        DateFormat('a').format(appointment.bookingDateTime),
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Details Column
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Obx(() {
                                final _ = DynamicTranslationService
                                    .cacheVersion
                                    .value;
                                return Text(
                                  DynamicTranslationService.translate(
                                    appointment.serviceName.isNotEmpty
                                        ? appointment.serviceName
                                        : appointment.category,
                                  ),
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                    color: AppColors.textPrimaryLight,
                                    decoration: isCancelled
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                );
                              }),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "₹${appointment.amount.toStringAsFixed(0)}",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              size: 13,
                              color: Colors.grey.shade500,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                appointment.clientName.isNotEmpty
                                    ? appointment.clientName
                                    : localizedService,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondaryLight,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (appointment.allocatedStaffName != null &&
                                appointment.allocatedStaffName!
                                    .trim()
                                    .isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.badge_outlined,
                                size: 12,
                                color: Colors.grey.shade500,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                appointment.allocatedStaffName!,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            InkWell(
                              onTap: () => _showStatusPicker(appointment),
                              borderRadius: BorderRadius.circular(8),
                              child: _buildStatusBadge(appointment),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: () => _confirmDelete(appointment.id),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error.withValues(alpha: 0.8),
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStatusPicker(AppointmentModel appointment) {
    final statuses = controller.getAllowedStatusesForDate(
      appointment.visitingDateTime,
      currentStatus: appointment.status,
    );
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "status".tr,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            ...statuses.map((s) {
              final dummyApp = AppointmentModel(
                id: '',
                clientName: '',
                mobileNumber: '',
                serviceName: '',
                category: '',
                visitingDateTime: DateTime.now(),
                bookingDateTime: DateTime.now(),
                status: s,
                amount: 0,
              );
              final isSelected = appointment.status == s;
              return ListTile(
                dense: true,
                leading: Icon(
                  Icons.circle,
                  color: dummyApp.statusColor,
                  size: 14,
                ),
                title: Text(
                  dummyApp.statusKey.tr.replaceAll('\n', ' '),
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.textPrimaryLight,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.primary,
                        size: 20,
                      )
                    : null,
                onTap: () {
                  Get.back();
                  controller.updateAppointment(
                    AppointmentModel(
                      id: appointment.id,
                      clientName: appointment.clientName,
                      mobileNumber: appointment.mobileNumber,
                      serviceName: appointment.serviceName,
                      category: appointment.category,
                      visitingDateTime: appointment.visitingDateTime,
                      bookingDateTime: appointment.bookingDateTime,
                      status: s,
                      amount: appointment.amount,
                      notes: appointment.notes,
                      referenceBy: appointment.referenceBy,
                      allocatedStaffId: appointment.allocatedStaffId,
                      allocatedStaffName: appointment.allocatedStaffName,
                      bookingType: appointment.bookingType,
                      clientAge: appointment.clientAge,
                      clientGender: appointment.clientGender,
                      clientOtherInfo: appointment.clientOtherInfo,
                      selectedProducts: appointment.selectedProducts,
                      paymentStatus: appointment.paymentStatus,
                      serviceAllocations: appointment.serviceAllocations,
                    ),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(AppointmentModel appointment) {
    final color = appointment.statusColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            appointment.statusKey.tr.replaceAll('\n', ' '),
            style: GoogleFonts.poppins(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 2),
          Icon(Icons.keyboard_arrow_down_rounded, size: 13, color: color),
        ],
      ),
    );
  }

  void _confirmDelete(String id) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "confirm_delete".tr,
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text("cancel".tr)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              controller.deleteAppointment(id);
              Get.back();
            },
            child: Text("delete".tr),
          ),
        ],
      ),
    );
  }
}
