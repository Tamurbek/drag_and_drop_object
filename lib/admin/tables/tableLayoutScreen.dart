import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'set_table_controller.dart';

class TableLayoutScreen extends StatefulWidget {
  const TableLayoutScreen({super.key});

  @override
  State<TableLayoutScreen> createState() => _TableLayoutScreenState();
}

class _TableLayoutScreenState extends State<TableLayoutScreen> {
  final controller = Get.put(SetTableController());
  double gridSize = 2.0;

  double _calculateGridSize(double screenWidth) {
    if (screenWidth < 600) return screenWidth / 60;
    if (screenWidth < 1200) return screenWidth / 70;
    return screenWidth / 100;
  }

  double _calculateScale(double screenWidth) {
    if (screenWidth < 600) return 0.8;
    if (screenWidth < 1200) return 1.0;
    return 1.2;
  }

  double _calculateTableSize(double baseSize, double screenWidth, double scale) {
    const minSize = 60.0;
    final maxSize = screenWidth * 0.2;
    return (baseSize * scale).clamp(minSize, maxSize);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final screenWidth = MediaQuery.of(context).size.width;
      setState(() {
        gridSize = _calculateGridSize(screenWidth);
      });
      controller.loadInitialTables(context, gridSize);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = _calculateScale(screenWidth);
    gridSize = _calculateGridSize(screenWidth);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Restaurant Table Layout", style: TextStyle(color: Colors.black)),
        backgroundColor: isDark ? Colors.grey[800] : Colors.blue,
        actions: [
          Obx(() => IconButton(
            icon: Icon(Icons.add, color: Colors.white),
            tooltip: 'Add table',
            onPressed: controller.isLoadingTables.value
                ? null
                : () => controller.addTable(context, gridSize),
          )),
          Obx(() => IconButton(
            icon: controller.isLoadingTables.value
                ? const CircularProgressIndicator(color: Colors.blue)
                : const Icon(Icons.save, color: Colors.white),
            tooltip: 'Save changes',
            onPressed: controller.isLoadingTables.value
                ? () => debugPrint('Cannot save: loading in progress')
                : controller.saveChanges,
          )),
        ],
      ),
      body: Obx(() {
        if (controller.isLoadingTables.value) {
          return const Center(child: CircularProgressIndicator(color: Colors.blue));
        }

        final tables = controller.tables;
        debugPrint('Rendering ${tables.length} tables');

        return LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: _GridPainter(gridSize: gridSize, isDark: isDark),
                ),
                ...tables.map((table) {
                  final x = (table.x / gridSize).round() * gridSize;
                  final y = (table.y / gridSize).round() * gridSize;
                  final scaledWidth = _calculateTableSize(table.width, screenWidth, scale);
                  final scaledHeight = _calculateTableSize(table.height, screenWidth, scale);
                  final clampedX = x.clamp(0.0, double.infinity);
                  final clampedY = y.clamp(0.0, double.infinity);
                  debugPrint(
                      'Table ${table.name}: x=$clampedX, y=$clampedY, width=$scaledWidth, height=$scaledHeight');

                  return Positioned(
                    left: clampedX,
                    top: clampedY,
                    child: GestureDetector(
                      onDoubleTap: () => controller.toggleTableShape(table.id),
                      onLongPress: () => controller.editTable(context, table),
                      child: Draggable(
                        feedback: Material(
                          color: Colors.transparent,
                          child: _buildTableWidget(
                            context,
                            table,
                            scaledWidth,
                            scaledHeight,
                            showDelete: false,
                            showResize: false,
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.5,
                          child: _buildTableWidget(context, table, scaledWidth, scaledHeight, showResize: false),
                        ),
                        onDragEnd: (details) {
                          final renderBox = context.findRenderObject() as RenderBox;
                          final localOffset = renderBox.globalToLocal(details.offset);
                          final newX = (localOffset.dx / gridSize).round() * gridSize;
                          final newY = (localOffset.dy / gridSize).round() * gridSize;
                          if (controller.tables.any((t) => t.id == table.id)) {
                            controller.updatePosition(table.id, newX, newY);
                          } else {
                            Get.snackbar(
                              'Error',
                              'Table ${table.name} not found',
                              backgroundColor: Colors.blue[100],
                              colorText: Colors.black,
                            );
                          }
                        },
                        child: _buildTableWidget(context, table, scaledWidth, scaledHeight),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        );
      }),
    );
  }

  Widget _buildTableWidget(
      BuildContext context,
      TableModel table,
      double width,
      double height, {
        bool showDelete = true,
        bool showResize = true,
      }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final fontSize = screenWidth < 600 ? 12.0 : screenWidth < 1200 ? 14.0 : 16.0;
    final scale = _calculateScale(screenWidth);

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withOpacity(0.85),
                  Colors.blue.withOpacity(0.95),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: table.is_circle ? BorderRadius.circular(width / 2) : BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue[200]!.withOpacity(0.4),
                  blurRadius: 8,
                  spreadRadius: 1,
                  offset: const Offset(3, 4),
                ),
              ],
              border: Border.all(color: Colors.blue, width: 2.0),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                child: Text(
                  table.name.isNotEmpty ? table.name : "Table ${table.id}",
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: fontSize,
                    color: Colors.black,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),
          if (showDelete)
            Positioned(
              right: 4,
              top: 4,
              child: GestureDetector(
                onTap: () => controller.deleteTable(table.id),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Center(
                    child: Text(
                      '×',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showResize)
            Positioned(
              right: 4,
              bottom: 4,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final newWidth = ((table.width + details.delta.dx / scale).clamp(60.0 / scale, 300.0 / scale)).toDouble();
                  final newHeight = ((table.height + details.delta.dy / scale).clamp(60.0 / scale, 300.0 / scale)).toDouble();
                  controller.updateSize(table.id, newWidth, newHeight);
                },
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.aspect_ratio,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final double gridSize;
  final bool isDark;

  _GridPainter({required this.gridSize, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.grey[600] : Colors.grey[300])!.withOpacity(0.3)
      ..strokeWidth = size.width < 600 ? 0.6 : 0.8;

    for (var y = 0.0; y <= size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (var x = 0.0; x <= size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}