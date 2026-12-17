import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/translations/dynamic_translation_service.dart';
import '../../core/utils/parlor_session.dart';
import 'product_category_controller.dart';

class ProductCategoryView extends GetView<ProductCategoryController> {
  const ProductCategoryView({super.key});

  void _showAddEditDialog(
    BuildContext context, {
    Map<String, dynamic>? category,
  }) {
    final bool isEdit = category != null;
    final textController = TextEditingController(
      text: isEdit ? (category["name"] ?? "") : "",
    );
    final RxBool isActive = RxBool(
      isEdit ? (category["status"] ?? true) : true,
    );

    final List<String> suggestions = ParlorSession.isMale
        ? [
            "Hair Cut",
            "Beard Trim",
            "Royal Shave",
            "Head Massage",
            "D-Tan Pack",
            "Gold Facial",
            "Hair Color",
          ]
        : ParlorSession.isUnisex
        ? [
            "Haircut",
            "Hair Spa",
            "Gold Facial",
            "Fruit Cleanup",
            "Waxing",
            "Threading",
            "Manicure & Pedicure",
          ]
        : [
            "Hair Cut",
            "Eyebrow",
            "Waxing",
            "Fruit Facial",
            "Gold Facial",
            "D-Tan & Bleach Treatment",
            "Hair Spa",
          ];

    Get.bottomSheet(
      isScrollControlled: true,
      Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle Drag Handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Header Row
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isEdit
                          ? Icons.edit_note_rounded
                          : Icons.add_circle_outline_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEdit ? "edit_service".tr : "add_new_service".tr,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryLight,
                          ),
                        ),
                        Text(
                          isEdit
                              ? "update_service_subtitle".tr
                              : "add_service_subtitle".tr,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: Colors.grey,
                    ),
                    onPressed: () => Get.back(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(height: 1, thickness: 0.8, color: Colors.grey.shade200),
              const SizedBox(height: 14),

              // Service Name
              Text(
                "service_name".tr,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: textController,
                autofocus: true,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  color: AppColors.textPrimaryLight,
                ),
                decoration: InputDecoration(
                  hintText: ParlorSession.serviceNameHint,
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey.shade400,
                  ),
                  prefixIcon: const Icon(
                    Icons.spa_outlined,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF7F8FA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: Colors.grey.shade200,
                      width: 0.8,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: Colors.grey.shade200,
                      width: 0.8,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.2,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Quick Popular Suggestions Chips
              Text(
                "quick_suggestions".tr,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: suggestions.map((s) {
                  return InkWell(
                    onTap: () {
                      textController.text = s;
                      textController.selection = TextSelection.fromPosition(
                        TextPosition(offset: s.length),
                      );
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 0.6,
                        ),
                      ),
                      child: Obx(
                        () => Text(
                          DynamicTranslationService.translate(s),
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimaryLight,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 14),

              // Active Status Toggle
              Obx(
                () => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isActive.value
                            ? Icons.check_circle_rounded
                            : Icons.pause_circle_outline_rounded,
                        color: isActive.value ? AppColors.success : Colors.grey,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isActive.value
                                  ? "active_in_salon_menu".tr
                                  : "inactive_hidden".tr,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimaryLight,
                              ),
                            ),
                            Text(
                              isActive.value
                                  ? "visible_for_bookings".tr
                                  : "hidden_from_list".tr,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: isActive.value,
                        activeTrackColor: AppColors.primary,
                        onChanged: (val) => isActive.value = val,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        side: BorderSide(
                          color: Colors.grey.shade300,
                          width: 0.8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => Get.back(),
                      child: Text(
                        "cancel".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        final trimmed = textController.text.trim();
                        if (trimmed.isEmpty) return;
                        if (isEdit) {
                          controller.editCategory(
                            category["id"],
                            trimmed,
                            status: isActive.value,
                          );
                        } else {
                          controller.addCategory(
                            trimmed,
                            status: isActive.value,
                          );
                        }
                        Get.back();
                      },
                      child: Text(
                        isEdit ? "update_service".tr : "save_service".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id, String displayName) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "delete_service".tr,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "${"confirm_remove_service".tr} '$displayName'?",
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(
                      "cancel".tr,
                      style: GoogleFonts.poppins(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                      controller.deleteCategory(id);
                      Get.back();
                    },
                    child: Text(
                      "delete".tr,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppColors.textPrimaryLight,
          onPressed: () => Get.back(),
        ),
        title: Text(
          "services_and_treatments".tr,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimaryLight,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.shade200, height: 1.0),
        ),
        actions: [
          Obx(() {
            final count = controller.categories.length;
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  "$count ${count == 1 ? 'service_singular'.tr : 'services_plural'.tr}",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      body: Column(
        children: [
          // Search Box (Ultra Compact Flat)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FA),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200, width: 0.8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    size: 17,
                    color: AppColors.textSecondaryLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      onChanged: (val) => controller.setSearchQuery(val),
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: AppColors.textPrimaryLight,
                      ),
                      decoration: InputDecoration(
                        hintText: "search_services_hint".tr,
                        hintStyle: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: Colors.grey.shade400,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  Obx(() {
                    if (controller.searchQuery.value.isNotEmpty) {
                      return InkWell(
                        onTap: () => controller.setSearchQuery(''),
                        child: const Padding(
                          padding: EdgeInsets.all(4.0),
                          child: Icon(
                            Icons.clear_rounded,
                            size: 15,
                            color: Colors.grey,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                ],
              ),
            ),
          ),

          const Divider(height: 1, thickness: 0.8, color: Color(0xFFEEEEEE)),

          // Seamless Flat List (No Cards, Zero Blank Gap)
          Expanded(
            child: Obx(() {
              final list = controller.filteredCategories;

              if (controller.categories.isEmpty) {
                return _buildEmptyState(
                  context,
                  title: "no_services_added".tr,
                  subtitle: "add_salon_services_sub".tr,
                  buttonText: "add_first_service".tr,
                  onAction: () => _showAddEditDialog(context),
                );
              }

              if (list.isEmpty) {
                return _buildEmptyState(
                  context,
                  title: "no_matching_services".tr,
                  subtitle: "no_service_found_for".tr,
                  buttonText: "clear_search".tr,
                  onAction: () => controller.setSearchQuery(''),
                );
              }

              return ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(top: 2, bottom: 80),
                itemCount: list.length,
                itemBuilder: (context, index) {
                  final category = list[index];
                  final isLast = index == list.length - 1;
                  return _buildCategoryRow(context, category, isLast);
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "prod_cat_fab",
        onPressed: () => _showAddEditDialog(context),
        backgroundColor: AppColors.primary,
        elevation: 2,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
      ),
    );
  }

  // Flat Seamless Row with Divider (Zero Cards, Tight Spacing)
  Widget _buildCategoryRow(
    BuildContext context,
    Map<String, dynamic> category,
    bool isLast,
  ) {
    final String id = category["id"] ?? "";
    final bool isActive = category["status"] ?? true;

    return InkWell(
      onTap: () => _showAddEditDialog(context, category: category),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            child: Row(
              children: [
                // Minimal Accent Bullet
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primary : Colors.grey.shade400,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),

                // Name & Status (Reactively localized!)
                Expanded(
                  child: Obx(() {
                    final localizedName = controller.getLocalizedName(category);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localizedName,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryLight,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          isActive ? "active_in_salon_menu".tr : "inactive".tr,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: isActive ? AppColors.success : Colors.grey,
                          ),
                        ),
                      ],
                    );
                  }),
                ),

                // Edit Action
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  color: AppColors.primary,
                  tooltip: "edit".tr,
                  onPressed: () =>
                      _showAddEditDialog(context, category: category),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                ),
                const SizedBox(width: 4),

                // Delete Action
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  color: AppColors.error,
                  tooltip: "delete".tr,
                  onPressed: () => _confirmDelete(
                    context,
                    id,
                    controller.getLocalizedName(category),
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                ),
              ],
            ),
          ),
          if (!isLast)
            Divider(
              height: 1,
              thickness: 0.6,
              indent: 32,
              endIndent: 16,
              color: Colors.grey.shade100,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.spa_outlined, size: 36, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                side: const BorderSide(color: AppColors.primary, width: 0.8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(
                buttonText,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
