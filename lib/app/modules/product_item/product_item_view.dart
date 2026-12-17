import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';
import '../../routes/app_routes.dart';
import 'product_item_controller.dart';

class ProductItemView extends GetView<ProductItemController> {
  const ProductItemView({super.key});

  void _showAddEditDialog(BuildContext context, {Map<String, dynamic>? item}) {
    Get.toNamed(Routes.ADD_PRODUCT_ITEM, arguments: item);
  }

  void _confirmDelete(BuildContext context, String id) {
    Get.dialog(
      AlertDialog(
        title: Text("delete_product".tr),
        content: Text("confirm_delete_product".tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text("cancel".tr),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              controller.deleteItem(id);
              Get.back();
            },
            child: Text("delete".tr, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('products'.tr),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.items.isEmpty) {
          return Center(child: Text("no_products_found".tr));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: controller.items.length,
          itemBuilder: (context, index) {
            final item = controller.items[index];
            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 12),
              child: Obx(() {
                final localizedName = controller.getLocalizedName(item);
                final localizedCat = controller.getLocalizedCategory(item);
                return ListTile(
                  title: Text(
                    localizedName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "${"service_label".tr}: $localizedCat | ${"price".tr}: ₹${item['price']}",
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: AppColors.primary),
                        onPressed: () => _showAddEditDialog(context, item: item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(context, item["id"]),
                      ),
                    ],
                  ),
                );
              }),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
