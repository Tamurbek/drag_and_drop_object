import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TableModel {
  final String id;
  final String name;
  final double x;
  final double y;
  final double width;
  final double height;
  final bool is_circle;

  TableModel({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.is_circle,
  });

  TableModel copyWith({
    String? name,
    double? x,
    double? y,
    double? width,
    double? height,
    bool? is_circle,
  }) {
    return TableModel(
      id: id,
      name: name ?? this.name,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      is_circle: is_circle ?? this.is_circle,
    );
  }
}

class TableCreateDto {
  final String name;
  final double x;
  final double y;
  final double width;
  final double height;
  final bool is_circle;

  TableCreateDto({
    required this.name,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.is_circle,
  });
}

class TableService {
  // Mock service for creating a table
  Future<TableModel?> createTable(TableCreateDto dto) async {
    await Future.delayed(Duration(milliseconds: 500)); // Simulate API call
    return TableModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: dto.name,
      x: dto.x,
      y: dto.y,
      width: dto.width,
      height: dto.height,
      is_circle: dto.is_circle,
    );
  }

  // Mock service for fetching tables
  Future<List<TableModel>> getAllTables() async {
    await Future.delayed(Duration(milliseconds: 500)); // Simulate API call
    return []; // Return empty list initially
  }

  // Mock service for updating a table
  Future<TableModel?> updateTable(String id, TableUpdateDto dto) async {
    await Future.delayed(Duration(milliseconds: 500)); // Simulate API call
    return TableModel(
      id: id,
      name: dto.name,
      x: dto.x,
      y: dto.y,
      width: dto.width,
      height: dto.height,
      is_circle: dto.isCircle,
    );
  }

  // Mock service for deleting a table
  Future<bool> deleteTable(String id) async {
    await Future.delayed(Duration(milliseconds: 500)); // Simulate API call
    return true;
  }
}

class TableUpdateDto {
  final String name;
  final double x;
  final double y;
  final double width;
  final double height;
  final bool isCircle;

  TableUpdateDto({
    required this.name,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.isCircle,
  });
}

class SetTableController extends GetxController {
  var tables = <TableModel>[].obs;
  var isLoadingTables = true.obs;
  var pendingChanges = <String, TableModel>{}.obs;

  final TableService _tableService = TableService();

  @override
  void onInit() {
    super.onInit();
    loadTables();
  }

  Future<void> loadTables() async {
    try {
      isLoadingTables.value = true;
      final fetchedTables = await _tableService.getAllTables();
      tables.assignAll(fetchedTables);
      tables.refresh();
    } catch (e) {
      Get.snackbar('Error', 'Failed to load tables: $e');
      debugPrint('Error loading tables: $e');
    } finally {
      isLoadingTables.value = false;
    }
  }

  Future<void> updatePosition(String id, double x, double y) async {
    final index = tables.indexWhere((t) => t.id == id);
    if (index != -1) {
      final table = tables[index];
      final updatedTable = table.copyWith(x: x, y: y);
      tables[index] = updatedTable;
      pendingChanges[id] = updatedTable;
      tables.refresh();
    } else {
      Get.snackbar('Error', 'Table not found');
    }
  }

  Future<void> updateSize(String id, double width, double height) async {
    final index = tables.indexWhere((t) => t.id == id);
    if (index != -1) {
      final table = tables[index];
      final updatedTable = table.copyWith(width: width, height: height);
      tables[index] = updatedTable;
      pendingChanges[id] = updatedTable;
      tables.refresh();
    }
  }

  Future<void> toggleTableShape(String id) async {
    final index = tables.indexWhere((t) => t.id == id);
    if (index != -1) {
      final table = tables[index];
      final updatedTable = table.copyWith(is_circle: !table.is_circle);
      tables[index] = updatedTable;
      pendingChanges[id] = updatedTable;
      tables.refresh();
    }
  }

  Future<void> updateTableName(String id, String newName) async {
    final index = tables.indexWhere((t) => t.id == id);
    if (index != -1) {
      final table = tables[index];
      final updatedTable = table.copyWith(name: newName);
      tables[index] = updatedTable;
      pendingChanges[id] = updatedTable;
      tables.refresh();
    }
  }

  Future<void> saveChanges() async {
    if (pendingChanges.isEmpty) {
      Get.snackbar('Info', 'No changes to save');
      return;
    }

    try {
      isLoadingTables.value = true;
      for (var entry in pendingChanges.entries) {
        final table = entry.value;
        final updateData = TableUpdateDto(
          name: table.name,
          x: table.x,
          y: table.y,
          width: table.width,
          height: table.height,
          isCircle: table.is_circle,
        );
        final updatedTable = await _tableService.updateTable(table.id, updateData);
        if (updatedTable != null) {
          final index = tables.indexWhere((t) => t.id == table.id);
          if (index != -1) {
            tables[index] = updatedTable;
          }
        }
      }
      pendingChanges.clear();
      tables.refresh();
      Get.snackbar('Success', 'Changes saved successfully');
    } catch (e) {
      Get.snackbar('Error', 'Failed to save changes: $e');
      debugPrint('Error saving changes: $e');
    } finally {
      isLoadingTables.value = false;
    }
  }

  Future<void> deleteTable(String id) async {
    try {
      final success = await _tableService.deleteTable(id);
      if (success) {
        tables.removeWhere((table) => table.id == id);
        pendingChanges.remove(id);
        tables.refresh();
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete table: $e');
    }
  }

  Future<void> addTable(BuildContext context, double gridSize) async {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height -
        AppBar().preferredSize.height -
        mediaQuery.padding.top;

    final initialX = (screenWidth * 0.2 / gridSize).round() * gridSize;
    final initialY = (screenHeight * 0.2 / gridSize).round() * gridSize;

    try {
      final newTable = await _tableService.createTable(TableCreateDto(
        name: 'Table ${tables.length + 1}',
        x: initialX,
        y: initialY,
        width: 100.0,
        height: 100.0,
        is_circle: false,
      ));
      if (newTable != null) {
        tables.add(newTable);
        tables.refresh();
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to create table: $e');
    }
  }

  Future<void> loadInitialTables(BuildContext context, double gridSize) async {
    if (tables.isNotEmpty) return;
    await loadTables();
  }

  void editTable(BuildContext context, TableModel table) {
    final nameController = TextEditingController(text: table.name);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Edit Table ${table.id}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Table Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () async {
                    await deleteTable(table.id);
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('DELETE'),
                ),
                TextButton(
                  onPressed: () async {
                    await updateTableName(table.id, nameController.text);
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(foregroundColor: Colors.blue),
                  child: const Text('SAVE'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}