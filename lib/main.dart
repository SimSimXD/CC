import 'package:flutter/material.dart';
import 'database/food_database.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FoodDatabase.loadCSV(); // Load CSV at app start
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareCompanion',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.lightBlue),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'CareCompanion'),
    );
  }
}

class MealLog {
  DateTime date;
  String mealType;
  String foodName;
  double portion;
  int calories;
  double protein;
  double carbs;
  double fat;

  MealLog({
    required this.date,
    required this.mealType,
    required this.foodName,
    required this.portion,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  Map<String, List<MealLog>> mealLogs = {
    "Breakfast": [],
    "Lunch": [],
    "Dinner": [],
    "Snacks": [],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: Image.asset("assets/icons/summary.png", width: 32, height: 32),
            tooltip: "View Daily Summary",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DailySummaryPage(
                    mealLogs: mealLogs,
                    showEditDialog: _showAddMealDialog,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildMealButton("Breakfast"),
              _buildMealButton("Lunch"),
              _buildMealButton("Dinner"),
              _buildMealButton("Snacks"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMealButton(String mealType) {
    String iconPath = "assets/icons/${mealType.toLowerCase()}.png";

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: SizedBox(
        width: MediaQuery.of(context).size.width * 0.85,
        child: ElevatedButton(
          onPressed: () {
            _showAddMealDialog(mealType);
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(iconPath, width: 40, height: 40),
              const SizedBox(width: 20),
              Text(
                mealType,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddMealDialog(String mealType, {MealLog? existingMeal}) {
    final TextEditingController foodController =
    TextEditingController(text: existingMeal?.foodName ?? "");

    String portionSize = existingMeal == null
        ? "Medium"
        : existingMeal.portion == 0.5
        ? "Small"
        : existingMeal.portion == 1.0
        ? "Medium"
        : "Large";

    double portionMultiplier = existingMeal?.portion ?? 1.0;

    int calories = existingMeal?.calories ?? 0;
    double protein = existingMeal?.protein ?? 0;
    double carbs = existingMeal?.carbs ?? 0;
    double fat = existingMeal?.fat ?? 0;

    List<String> suggestions = [];

    void updateNutrition() {
      final data =
      FoodDatabase.foods[foodController.text.trim().toLowerCase()];
      if (data != null) {
        calories = (data["calories"] * portionMultiplier).toInt();
        protein = data["protein"] * portionMultiplier;
        carbs = data["carbs"] * portionMultiplier;
        fat = data["fat"] * portionMultiplier;
      } else {
        calories = 0;
        protein = 0;
        carbs = 0;
        fat = 0;
      }
    }

    return showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        existingMeal == null ? "Add $mealType" : "Edit $mealType",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: foodController,
                                decoration: const InputDecoration(
                                  labelText: "Food Name",
                                  hintText: "Type food name...",
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (value) {
                                  setStateDialog(() {
                                    final query = value.trim().toLowerCase();
                                    if (query.isEmpty) {
                                      suggestions = [];
                                    } else {
                                      suggestions = FoodDatabase.foods.keys
                                          .where((item) => item
                                          .toLowerCase()
                                          .contains(query))
                                          .take(6)
                                          .toList();
                                    }
                                    updateNutrition();
                                  });
                                },
                              ),

                              const SizedBox(height: 10),

                              // Suggestions list with fixed height
                              if (suggestions.isNotEmpty && foodController.text.isNotEmpty)
                                Container(
                                  height: 150,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: suggestions.length,
                                    itemBuilder: (context, index) {
                                      final item = suggestions[index];
                                      return ListTile(
                                        title: Text(item),
                                        onTap: () {
                                          setStateDialog(() {
                                            foodController.text =
                                                item[0].toUpperCase() + item.substring(1);
                                            suggestions.clear();
                                            updateNutrition();
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ),

                              const SizedBox(height: 16),

                              DropdownButtonFormField<String>(
                                value: portionSize,
                                decoration: const InputDecoration(
                                  labelText: "Portion Size",
                                  border: OutlineInputBorder(),
                                ),
                                items: ["Small", "Medium", "Large"]
                                    .map((portion) => DropdownMenuItem(
                                  value: portion,
                                  child: Text(portion),
                                ))
                                    .toList(),
                                onChanged: (value) {
                                  setStateDialog(() {
                                    portionSize = value!;
                                    portionMultiplier = portionSize == "Small"
                                        ? 0.5
                                        : portionSize == "Medium"
                                        ? 1.0
                                        : 1.5;
                                    updateNutrition();
                                  });
                                },
                              ),

                              const SizedBox(height: 16),

                              // Show nutrition box or "not found" message only when appropriate
                              Container(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  calories > 0
                                      ? "Calories: $calories cal\nProtein: ${protein.toStringAsFixed(1)} g\nCarbs: ${carbs.toStringAsFixed(1)} g\nFat: ${fat.toStringAsFixed(1)} g"
                                      : (foodController.text.trim().isEmpty
                                      ? "" // show nothing when the user hasn't typed
                                      : "Food not found in database"),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: calories > 0 ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              // only show the custom-add card if user typed something and food not found
                              if (foodController.text.trim().isNotEmpty && calories == 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12.0),
                                  child: Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12, horizontal: 12),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.info_outline, color: Colors.orange),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: const [
                                                Text(
                                                  "Add Custom Food",
                                                  style: TextStyle(
                                                      fontWeight: FontWeight.bold),
                                                ),
                                                SizedBox(height: 4),
                                                Text("Add this food manually to save it for later"),
                                              ],
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => AddCustomFoodPage(
                                                    mealType: mealType,
                                                    onSave:
                                                        (name, cal, protein, carbs, fat, portion) {
                                                      setState(() {
                                                        mealLogs[mealType]!.add(MealLog(
                                                          date: DateTime.now(),
                                                          mealType: mealType,
                                                          foodName: name,
                                                          portion: portion,
                                                          calories: cal,
                                                          protein: protein,
                                                          carbs: carbs,
                                                          fat: fat,
                                                        ));

                                                        FoodDatabase.foods[name.toLowerCase()] = {
                                                          "calories": cal,
                                                          "protein": protein,
                                                          "carbs": carbs,
                                                          "fat": fat,
                                                        };
                                                      });
                                                    },
                                                  ),
                                                ),
                                              );
                                            },
                                            child: const Text("Add"),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text("Cancel"),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              String foodName = foodController.text.trim();
                              if (calories > 0 && foodName.isNotEmpty) {
                                setState(() {
                                  if (existingMeal != null) {
                                    existingMeal.foodName = foodName;
                                    existingMeal.portion = portionMultiplier;
                                    existingMeal.calories = calories;
                                    existingMeal.protein = protein;
                                    existingMeal.carbs = carbs;
                                    existingMeal.fat = fat;
                                  } else {
                                    mealLogs[mealType]!.add(MealLog(
                                      date: DateTime.now(),
                                      mealType: mealType,
                                      foodName: foodName,
                                      portion: portionMultiplier,
                                      calories: calories,
                                      protein: protein,
                                      carbs: carbs,
                                      fat: fat,
                                    ));
                                  }
                                });

                                Navigator.of(context).pop();

                                if (existingMeal == null) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DailySummaryPage(
                                        mealLogs: mealLogs,
                                        showEditDialog: _showAddMealDialog,
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            child: Text(existingMeal == null ? "Add" : "Save"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class DailySummaryPage extends StatefulWidget {
  final Map<String, List<MealLog>> mealLogs;
  final Future<void> Function(String mealType, {MealLog? existingMeal})
  showEditDialog;

  const DailySummaryPage({
    super.key,
    required this.mealLogs,
    required this.showEditDialog,
  });

  @override
  State<DailySummaryPage> createState() => _DailySummaryPageState();
}

class _DailySummaryPageState extends State<DailySummaryPage> {
  @override
  Widget build(BuildContext context) {
    final allMeals =
    widget.mealLogs.entries.expand((entry) => entry.value).toList();

    Map<String, List<MealLog>> mealsByDate = {};
    for (var meal in allMeals) {
      String dateStr = "${meal.date.year}-${meal.date.month}-${meal.date.day}";
      mealsByDate[dateStr] = mealsByDate[dateStr] ?? [];
      mealsByDate[dateStr]!.add(meal);
    }

    // Sort dates in descending order (newest first)
    final sortedDates = mealsByDate.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Daily Nutrition Summary",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.lightBlue[400],
        foregroundColor: Colors.white,
      ),
      body: sortedDates.isEmpty ? _buildEmptyState() : _buildSummaryList(sortedDates, mealsByDate),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 20),
          Text(
            "No meals logged yet",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Add your first meal to see your nutrition summary",
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryList(List<String> sortedDates, Map<String, List<MealLog>> mealsByDate) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: sortedDates.map((dateStr) {
        final meals = mealsByDate[dateStr]!;

        // Calculate totals
        double totalCalories = 0;
        double totalProtein = 0;
        double totalCarbs = 0;
        double totalFat = 0;

        for (var meal in meals) {
          totalCalories += meal.calories;
          totalProtein += meal.protein;
          totalCarbs += meal.carbs;
          totalFat += meal.fat;
        }

        // Group meals by meal type
        final mealsByType = <String, List<MealLog>>{};
        for (var meal in meals) {
          mealsByType[meal.mealType] = mealsByType[meal.mealType] ?? [];
          mealsByType[meal.mealType]!.add(meal);
        }

        return Card(
          elevation: 4,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(dateStr),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.lightBlue,
                  ),
                ),
                const SizedBox(height: 8),
                _buildNutritionRow(
                  calories: totalCalories.toInt(),
                  protein: totalProtein,
                  carbs: totalCarbs,
                  fat: totalFat,
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    // Meal type sections
                    for (final mealType in ["Breakfast", "Lunch", "Dinner", "Snacks"])
                      if (mealsByType.containsKey(mealType))
                        _buildMealTypeSection(mealType, mealsByType[mealType]!),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMealTypeSection(String mealType, List<MealLog> meals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(
                _getMealTypeIcon(mealType),
                color: Colors.orange.shade800,
                size: 25,
              ),
              const SizedBox(width: 8),
              Text(
                mealType.toUpperCase(),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700,
                ),
              ),
            ],
          ),
        ),
        ...meals.map((meal) => _buildMealItem(meal)),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildMealItem(MealLog meal) {
    String portionText = meal.portion == 0.5
        ? "Small"
        : meal.portion == 1.0
        ? "Medium"
        : "Large";

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          meal.foodName,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Portion: $portionText",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            _buildNutritionRow(
              calories: meal.calories,
              protein: meal.protein,
              carbs: meal.carbs,
              fat: meal.fat,
              compact: true,
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: Colors.blue.shade700, size: 24),
              onPressed: () async {
                await widget.showEditDialog(meal.mealType, existingMeal: meal);
                setState(() {});
              },
            ),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red.shade700, size: 24),
              onPressed: () {
                _showDeleteConfirmation(meal);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionRow({
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    bool compact = false,
    bool isTotal = false,
  }) {
    final textStyle = compact
        ? TextStyle(fontSize: 13, color: Colors.grey.shade700)
        : TextStyle(
      fontSize: 15,
      fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
      color: isTotal ? Colors.blue.shade800 : Colors.grey.shade800,
    );

    if (compact) {
      // For compact view (meal items), use a column layout
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "🔥 $calories cal",
            style: textStyle.copyWith(
              color: Colors.red.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text("🥩 ${protein.toStringAsFixed(1)}g", style: textStyle),
              Text("🍚 ${carbs.toStringAsFixed(1)}g", style: textStyle),
              Text("🥑 ${fat.toStringAsFixed(1)}g", style: textStyle),
            ],
          ),
        ],
      );
    } else {
      // For regular view (daily totals), use a responsive row layout
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "🔥 $calories calories",
            style: textStyle.copyWith(
              color: isTotal ? Colors.red.shade700 : Colors.red.shade600,
              fontWeight: FontWeight.bold,
              fontSize: isTotal ? 16 : 15,
            ),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              // Use Wrap for smaller screens, Row for larger screens
              if (constraints.maxWidth < 300) {
                return Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text("🥩 Protein: ${protein.toStringAsFixed(1)}g", style: textStyle),
                    Text("🍚 Carbs: ${carbs.toStringAsFixed(1)}g", style: textStyle),
                    Text("🥑 Fat: ${fat.toStringAsFixed(1)}g", style: textStyle),
                  ],
                );
              } else {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        "🥩 ${protein.toStringAsFixed(1)}g protein",
                        style: textStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "🍚 ${carbs.toStringAsFixed(1)}g carbs",
                        style: textStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "🥑 ${fat.toStringAsFixed(1)}g fat",
                        style: textStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              }
            },
          ),
        ],
      );
    }
  }

  IconData _getMealTypeIcon(String mealType) {
    switch (mealType.toLowerCase()) {
      case "breakfast":
        return Icons.breakfast_dining;
      case "lunch":
        return Icons.lunch_dining;
      case "dinner":
        return Icons.dinner_dining;
      case "snacks":
        return Icons.local_cafe;
      default:
        return Icons.restaurant;
    }
  }

  String _formatDate(String dateStr) {
    try {
      final parts = dateStr.split('-');
      if (parts.length == 3) {
        final year = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final day = int.parse(parts[2]);
        final date = DateTime(year, month, day);
        return "${_getWeekday(date.weekday)}, ${day.toString().padLeft(2, '0')}/${month.toString().padLeft(2, '0')}/$year";
      }
    } catch (e) {
      // If parsing fails, return the original string
    }
    return dateStr;
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case 1: return 'Monday';
      case 2: return 'Tuesday';
      case 3: return 'Wednesday';
      case 4: return 'Thursday';
      case 5: return 'Friday';
      case 6: return 'Saturday';
      case 7: return 'Sunday';
      default: return '';
    }
  }

  void _showDeleteConfirmation(MealLog meal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Meal?"),
        content: Text("Are you sure you want to delete '${meal.foodName}' from ${meal.mealType}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                widget.mealLogs[meal.mealType]!.remove(meal);
              });
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Deleted ${meal.foodName}"),
                  backgroundColor: Colors.green.shade700,
                ),
              );
            },
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

/// ADD CUSTOM FOOD PAGE
class AddCustomFoodPage extends StatefulWidget {
  final String mealType;
  final Function(
      String name,
      int calories,
      double protein,
      double carbs,
      double fat,
      double portion,
      ) onSave;

  const AddCustomFoodPage({
    super.key,
    required this.mealType,
    required this.onSave,
  });

  @override
  State<AddCustomFoodPage> createState() => _AddCustomFoodPageState();
}

class _AddCustomFoodPageState extends State<AddCustomFoodPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController caloriesController = TextEditingController();
  final TextEditingController proteinController = TextEditingController();
  final TextEditingController carbsController = TextEditingController();
  final TextEditingController fatController = TextEditingController();

  String portionSize = "Medium";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Custom Food")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "Food Name"),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: caloriesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Calories"),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: proteinController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Protein (g)"),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: carbsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Carbs (g)"),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: fatController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Fat (g)"),
            ),
            const SizedBox(height: 20),

            DropdownButtonFormField(
              value: portionSize,
              items: ["Small", "Medium", "Large"]
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) => setState(() => portionSize = v!),
              decoration: const InputDecoration(labelText: "Portion Size"),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                String name = nameController.text.trim();
                int calories = int.tryParse(caloriesController.text) ?? 0;
                double protein = double.tryParse(proteinController.text) ?? 0;
                double carbs = double.tryParse(carbsController.text) ?? 0;
                double fat = double.tryParse(fatController.text) ?? 0;

                if (name.isEmpty || calories <= 0) return;

                double portion = portionSize == "Small"
                    ? 0.5
                    : portionSize == "Medium"
                    ? 1.0
                    : 1.5;

                widget.onSave(name, calories, protein, carbs, fat, portion);

                FoodDatabase.foods[name.toLowerCase()] = {
                  "calories": calories,
                  "protein": protein,
                  "carbs": carbs,
                  "fat": fat,
                };

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "Added $name ($calories kcal)",
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                );

                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text("Save Food"),
            ),
          ],
        ),
      ),
    );
  }
}