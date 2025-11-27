import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'medicationModel.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class MedicationReportPage extends StatefulWidget {
  final List<Medication> medications;

  const MedicationReportPage({required this.medications, Key? key})
      : super(key: key);

  @override
  State<MedicationReportPage> createState() => _MedicationReportPageState();
}

class _MedicationReportPageState extends State<MedicationReportPage> {
  late List<Medication> filteredMedications;
  bool _showCriticalOnly = false;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    filteredMedications = widget.medications;
  }

  void _applyFilters() {
    setState(() {
      filteredMedications = widget.medications.where((med) {
        final stockCondition = _showCriticalOnly
            ? med.stock <= (med.refillThreshold * 0.5)
            : true;
        final categoryCondition = _selectedCategory == 'All' ||
            (med.categories?.contains(_selectedCategory) ?? false); // Updated this line
        return stockCondition && categoryCondition;
      }).toList();
    });
  }

  List<String> get _availableCategories {
    final categories = <String>{};
    for (final med in widget.medications) {
      if (med.categories != null) {
        categories.addAll(med.categories!);
      }
    }
    final categoryList = categories.toList();
    categoryList.insert(0, 'All');
    return categoryList;
  }

  @override
  Widget build(BuildContext context) {
    final totalMeds = filteredMedications.length;
    final lowStockCount = filteredMedications
        .where((m) => m.stock <= m.refillThreshold && m.stock > (m.refillThreshold * 0.5))
        .length;
    final criticalStockCount = filteredMedications
        .where((m) => m.stock <= (m.refillThreshold * 0.5))
        .length;
    final goodStockCount = totalMeds - lowStockCount - criticalStockCount;

    // Category distribution - updated for multiple categories
    final categoryCounts = <String, int>{};
    for (final med in filteredMedications) {
      if (med.categories != null) {
        for (final category in med.categories!) {
          categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
        }
      } else {
        final uncategorized = "Uncategorized";
        categoryCounts[uncategorized] = (categoryCounts[uncategorized] ?? 0) + 1;
      }
    }

    return Scaffold(
      backgroundColor: Color(0xFF2E96B2),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Inventory Report",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 27,
          ),),
        backgroundColor: Color(0xFF2E96B2),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.filter_alt,color: Colors.white),
            onPressed: _showFilterDialog,
            tooltip: 'Filter Medications',
          ),
          IconButton(
            icon: Icon(Icons.share, color: Colors.white),
            onPressed: _exportReport,
            tooltip: 'Export Report',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 24, left: 16, right: 16),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Filter indicator
                      if (_showCriticalOnly || _selectedCategory != 'All')
                        _buildFilterIndicator(),
                      // Analytics Section
                      _buildAnalyticsSection(
                        totalMeds,
                        lowStockCount,
                        criticalStockCount,
                        goodStockCount,
                        categoryCounts,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsSection(
      int totalMeds,
      int lowStockCount,
      int criticalStockCount,
      int goodStockCount,
      Map<String, int> categoryCounts
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        _buildSectionTitle("Analytics Overview", Icons.analytics),
        SizedBox(height: 16),

        // Quick Stats Cards - Now in one row
        _buildStatsSection(totalMeds, lowStockCount, criticalStockCount),
        SizedBox(height: 24),

        // Charts Row
        Row(
          children: [
            Expanded(
              child: _buildStockStatusCard(goodStockCount, lowStockCount, criticalStockCount, totalMeds),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _buildCategoryChartCard(categoryCounts),
            ),
          ],
        ),
        SizedBox(height: 24),

        // Category Distribution
        _buildCategorySection(categoryCounts, totalMeds),
        SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Color(0xFF2E96B2).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Color(0xFF2E96B2), size: 20),
        ),
        SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
      ],
    );
  }

  Widget _buildStockStatusCard(int good, int low, int critical, int total) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.pie_chart, color: Color(0xFF2E96B2), size: 18),
              SizedBox(width: 8),
              Text(
                "Stock Status",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Container(
            height: 120,
            child: SfCircularChart(
              margin: EdgeInsets.zero,
              series: <PieSeries<ChartData, String>>[
                PieSeries<ChartData, String>(
                  dataSource: [
                    ChartData('Good', good, Color(0xFF10B981)),
                    ChartData('Low', low, Color(0xFFF59E0B)),
                    ChartData('Critical', critical, Color(0xFFEF4444)),
                  ],
                  xValueMapper: (ChartData data, _) => data.x,
                  yValueMapper: (ChartData data, _) => data.y,
                  pointColorMapper: (ChartData data, _) => data.color,
                  dataLabelMapper: (ChartData data, _) => '${data.x}',
                  dataLabelSettings: DataLabelSettings(isVisible: true),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChartCard(Map<String, int> categoryCounts) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category, color: Color(0xFF2E96B2), size: 18),
              SizedBox(width: 8),
              Text(
                "By Category",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Container(
            height: 120,
            child: SfCartesianChart(
              margin: EdgeInsets.zero,
              primaryXAxis: CategoryAxis(),
              series: <ColumnSeries<ChartData, String>>[
                ColumnSeries<ChartData, String>(
                  dataSource: categoryCounts.entries
                      .map((e) => ChartData(e.key, e.value, Color(0xFF2E96B2)))
                      .toList(),
                  xValueMapper: (ChartData data, _) => data.x,
                  yValueMapper: (ChartData data, _) => data.y,
                  color: Color(0xFF2E96B2),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterIndicator() {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.filter_alt, color: Colors.orange, size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              _getFilterDescription(),
              style: TextStyle(
                color: Colors.orange[800],
                fontSize: 12,
              ),
            ),
          ),
          InkWell(
            onTap: _clearFilters,
            child: Text(
              "Clear",
              style: TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getFilterDescription() {
    List<String> filters = [];
    if (_showCriticalOnly) filters.add('Critical Stock Only');
    if (_selectedCategory != 'All') filters.add('Category: $_selectedCategory');
    return filters.join(' • ');
  }

  void _clearFilters() {
    setState(() {
      _showCriticalOnly = false;
      _selectedCategory = 'All';
      filteredMedications = widget.medications;
    });
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Filter Medications"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: Text("Show Critical Stock Only"),
              value: _showCriticalOnly,
              onChanged: (value) {
                setState(() {
                  _showCriticalOnly = value;
                });
              },
            ),
            Divider(),
            Text("Filter by Category:", style: TextStyle(fontWeight: FontWeight.bold)),
            ..._availableCategories.map((category) => RadioListTile(
              title: Text(category),
              value: category,
              groupValue: _selectedCategory,
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value.toString();
                });
              },
            )).toList(),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _clearFilters();
            },
            child: Text("Clear All"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _applyFilters();
            },
            child: Text("Apply Filters"),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(int totalMeds, int lowStockCount, int criticalStockCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Quick Stats",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                "Total Meds",
                totalMeds.toString(),
                Icons.medication,
                Color(0xFF2E96B2),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                "Low Stock",
                lowStockCount.toString(),
                Icons.warning_amber,
                Color(0xFFF59E0B),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                "Critical Stock",
                criticalStockCount.toString(),
                Icons.error,
                Color(0xFFEF4444),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection(Map<String, int> categoryCounts, int total) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category, color: Color(0xFF2E96B2), size: 18),
              SizedBox(width: 8),
              Text(
                "Category Distribution",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          ...categoryCounts.entries.map((entry) =>
              _buildCategoryRow(entry.key, entry.value, total)),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(String category, int count, int total) {
    final percentage = (count / total * 100).toStringAsFixed(1);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.medication, size: 14, color: Colors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(category,
                style: const TextStyle(
                    fontWeight: FontWeight.w500, color: Color(0xFF1A1A1A))),
          ),
          Text("$count ($percentage%)",
              style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _exportReport() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Export Report As", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.picture_as_pdf, color: Colors.red),
              title: Text("PDF Document"),
              onTap: () {
                Navigator.pop(context);
                _generateAndSharePdf();
              },
            ),
            ListTile(
              leading: Icon(Icons.table_chart, color: Colors.green),
              title: Text("Excel Spreadsheet"),
              onTap: () {
                Navigator.pop(context);
                _showExportMessage("Excel export would require additional packages");
              },
            ),
            ListTile(
              leading: Icon(Icons.image, color: Colors.blue),
              title: Text("Image"),
              onTap: () {
                Navigator.pop(context);
                _showExportMessage("Image capture functionality would need to be implemented");
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateAndSharePdf() async {
    try {
      final pdf = pw.Document();
      final totalMeds = filteredMedications.length;
      final lowStockCount = filteredMedications
          .where((m) => m.stock <= m.refillThreshold && m.stock > (m.refillThreshold * 0.5))
          .length;
      final criticalStockCount = filteredMedications
          .where((m) => m.stock <= (m.refillThreshold * 0.5))
          .length;

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Padding(
              padding: pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Header
                  pw.Container(
                    width: double.infinity,
                    padding: pw.EdgeInsets.all(20),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFF2E96B2),
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          "Medication Inventory Report",
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 10),
                        pw.Text(
                          "Generated on: ${DateTime.now().toString().split('.').first}",
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 20),

                  // Quick Stats
                  pw.Text(
                    "Quick Statistics",
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    children: [
                      _buildPdfStatCard("Total Meds", totalMeds.toString(), PdfColors.blue),
                      pw.SizedBox(width: 10),
                      _buildPdfStatCard("Low Stock", lowStockCount.toString(), PdfColors.orange),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    children: [
                      _buildPdfStatCard("Critical Stock", criticalStockCount.toString(), PdfColors.red),
                      pw.SizedBox(width: 10),
                      pw.Expanded(child: pw.Container()),
                    ],
                  ),
                  pw.SizedBox(height: 20),

                  // Medication List
                  pw.Text(
                    "Medication Details (${filteredMedications.length} items)",
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),

                  if (filteredMedications.isEmpty)
                    pw.Text("No medications found", style: pw.TextStyle(fontSize: 12)),

                  if (filteredMedications.isNotEmpty)
                    pw.Table(
                      border: pw.TableBorder.all(),
                      columnWidths: {
                        0: pw.FlexColumnWidth(2),
                        1: pw.FlexColumnWidth(1.5),
                        2: pw.FlexColumnWidth(1),
                        3: pw.FlexColumnWidth(1.5),
                        4: pw.FlexColumnWidth(1),
                      },
                      children: [
                        // Table Header
                        pw.TableRow(
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                          ),
                          children: [
                            pw.Padding(
                              child: pw.Text(
                                "Name",
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                              ),
                              padding: pw.EdgeInsets.all(8),
                            ),
                            pw.Padding(
                              child: pw.Text(
                                "Dosage",
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                              ),
                              padding: pw.EdgeInsets.all(8),
                            ),
                            pw.Padding(
                              child: pw.Text(
                                "Stock",
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                              ),
                              padding: pw.EdgeInsets.all(8),
                            ),
                            pw.Padding(
                              child: pw.Text(
                                "Categories", // Updated header
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                              ),
                              padding: pw.EdgeInsets.all(8),
                            ),
                            pw.Padding(
                              child: pw.Text(
                                "Status",
                                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                              ),
                              padding: pw.EdgeInsets.all(8),
                            ),
                          ],
                        ),
                        // Table Rows
                        ...filteredMedications.map((med) {
                          final isCritical = med.stock <= (med.refillThreshold * 0.5);
                          final isLow = med.stock <= med.refillThreshold && !isCritical;
                          final status = isCritical ? "Critical" : isLow ? "Low" : "Good";
                          final categoriesText = med.categories?.join(', ') ?? "Uncategorized"; // Updated this line

                          return pw.TableRow(
                            children: [
                              pw.Padding(
                                child: pw.Text(med.name, style: pw.TextStyle(fontSize: 10)),
                                padding: pw.EdgeInsets.all(6),
                              ),
                              pw.Padding(
                                child: pw.Text("${med.dosageQuantity} ${med.dosageUnit}", style: pw.TextStyle(fontSize: 10)), // Fixed dosage display
                                padding: pw.EdgeInsets.all(6),
                              ),
                              pw.Padding(
                                child: pw.Text(med.stock.toString(), style: pw.TextStyle(fontSize: 10)),
                                padding: pw.EdgeInsets.all(6),
                              ),
                              pw.Padding(
                                child: pw.Text(categoriesText, style: pw.TextStyle(fontSize: 10)), // Updated this line
                                padding: pw.EdgeInsets.all(6),
                              ),
                              pw.Padding(
                                child: pw.Container(
                                  padding: pw.EdgeInsets.all(4),
                                  decoration: pw.BoxDecoration(
                                    color: _getStatusBackgroundColor(status),
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                  child: pw.Text(
                                    status,
                                    style: pw.TextStyle(
                                      color: _getStatusTextColor(status),
                                      fontSize: 8,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                ),
                                padding: pw.EdgeInsets.all(6),
                              ),
                            ],
                          );
                        }).toList(),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );

    } catch (e) {
      print("PDF Generation Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to generate PDF: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  pw.Widget _buildPdfStatCard(String label, String value, PdfColor color) {
    PdfColor backgroundColor;
    PdfColor borderColor;

    if (color == PdfColors.blue) {
      backgroundColor = PdfColor.fromInt(0xFFE3F2FD);
      borderColor = PdfColor.fromInt(0xFF90CAF9);
    } else if (color == PdfColors.orange) {
      backgroundColor = PdfColor.fromInt(0xFFFFF3E0);
      borderColor = PdfColor.fromInt(0xFFFFCC80);
    } else if (color == PdfColors.red) {
      backgroundColor = PdfColor.fromInt(0xFFFFEBEE);
      borderColor = PdfColor.fromInt(0xFFFF8A80);
    } else {
      backgroundColor = PdfColors.grey100;
      borderColor = PdfColors.grey300;
    }

    return pw.Expanded(
      child: pw.Container(
        padding: pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: backgroundColor,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: borderColor),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: color,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  PdfColor _getStatusBackgroundColor(String status) {
    switch (status) {
      case "Critical":
        return PdfColor.fromInt(0xFFFFCDD2);
      case "Low":
        return PdfColor.fromInt(0xFFFFE0B2);
      case "Good":
      default:
        return PdfColor.fromInt(0xFFC8E6C9);
    }
  }

  PdfColor _getStatusTextColor(String status) {
    switch (status) {
      case "Critical":
        return PdfColors.red;
      case "Low":
        return PdfColor.fromInt(0xFFFF8C00);
      case "Good":
      default:
        return PdfColors.green;
    }
  }

  void _showExportMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
      ),
    );
  }
}

class ChartData {
  final String x;
  final int y;
  final Color color;

  ChartData(this.x, this.y, this.color);
}