import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../services/firebase_service.dart';
import '../database/food_database.dart';

// Export this class to be used by HomePage
class NutritionMealPage extends StatefulWidget {
  const NutritionMealPage({super.key});

  @override
  State<NutritionMealPage> createState() => _NutritionMealPageState();
}

class _NutritionMealPageState extends State<NutritionMealPage> {
  Map<String, List<MealLog>> mealLogs = {
    "Breakfast": [],
    "Lunch": [],
    "Dinner": [],
    "Snacks": [],
  };

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadMealLogsFromFirebase();
    _loadCustomFoodsFromFirebase();
  }

  // Load meal logs from Firebase
  Future<void> _loadMealLogsFromFirebase() async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        print("No user logged in");
        return;
      }

      final mealsCollection = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('mealLogs');

      final snapshot = await mealsCollection.get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          // Reset meal logs
          mealLogs = {
            "Breakfast": [],
            "Lunch": [],
            "Dinner": [],
            "Snacks": [],
          };

          for (var doc in snapshot.docs) {
            final data = doc.data();
            final mealType = data['mealType'] as String;
            final meal = MealLog(
              date: (data['date'] as Timestamp).toDate(),
              mealType: mealType,
              foodName: data['foodName'] as String,
              portion: (data['portion'] as num).toDouble(),
              calories: data['calories'] as int,
              protein: (data['protein'] as num).toDouble(),
              carbs: (data['carbs'] as num).toDouble(),
              fat: (data['fat'] as num).toDouble(),
              id: doc.id, // Store the Firestore document ID
            );

            if (mealLogs.containsKey(mealType)) {
              mealLogs[mealType]!.add(meal);
            }
          }
        });
      }
    } catch (e) {
      print('Error loading meal logs from Firebase: $e');
    }
  }

  // Load custom foods from Firebase
  Future<void> _loadCustomFoodsFromFirebase() async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        print("No user logged in");
        return;
      }

      final customFoodsCollection = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('customFoods');

      final snapshot = await customFoodsCollection.get();

      if (snapshot.docs.isNotEmpty) {
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final foodName = data['name'] as String;
          final foodData = {
            "calories": data['calories'] as int,
            "protein": (data['protein'] as num).toDouble(),
            "carbs": (data['carbs'] as num).toDouble(),
            "fat": (data['fat'] as num).toDouble(),
          };

          // Add to local FoodDatabase
          FoodDatabase.foods[foodName.toLowerCase()] = foodData;
        }
        print("Loaded ${snapshot.docs.length} custom foods from Firebase");
      }
    } catch (e) {
      print('Error loading custom foods from Firebase: $e');
    }
  }

  // Save custom food to Firebase
  Future<void> _saveCustomFoodToFirebase({
    required String name,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }

      final customFoodsCollection = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('customFoods');

      final foodData = {
        'name': name,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Use food name as document ID for easy lookup
      await customFoodsCollection.doc(name.toLowerCase()).set(foodData);

      // Also add to local FoodDatabase
      FoodDatabase.foods[name.toLowerCase()] = {
        "calories": calories,
        "protein": protein,
        "carbs": carbs,
        "fat": fat,
      };

      print("Custom food saved to Firebase: $name");
    } catch (e) {
      print('Error saving custom food to Firebase: $e');
      rethrow;
    }
  }

  // Save meal logs to Firebase
  Future<void> _saveMealToFirebase(MealLog meal) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }

      final mealsCollection = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('mealLogs');

      final mealData = {
        'date': Timestamp.fromDate(meal.date),
        'mealType': meal.mealType,
        'foodName': meal.foodName,
        'portion': meal.portion,
        'calories': meal.calories,
        'protein': meal.protein,
        'carbs': meal.carbs,
        'fat': meal.fat,
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (meal.id == null) {
        // New meal - add to Firestore
        final docRef = await mealsCollection.add(mealData);
        meal.id = docRef.id; // Update the meal object with Firestore ID
      } else {
        // Existing meal - update in Firestore
        await mealsCollection.doc(meal.id).update(mealData);
      }

      print("Meal saved to Firebase for user ${user.uid}");
    } catch (e) {
      print('Error saving meal to Firebase: $e');
      rethrow;
    }
  }

  // Delete meal from Firebase
  Future<void> _deleteMealFromFirebase(MealLog meal) async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) {
        throw Exception("No user logged in");
      }

      if (meal.id == null) {
        throw Exception("Meal has no Firestore ID");
      }

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('mealLogs')
          .doc(meal.id)
          .delete();

      print("Meal deleted from Firebase: ${meal.id}");
    } catch (e) {
      print('Error deleting meal from Firebase: $e');
      rethrow;
    }
  }

  // Add a meal and save to Firebase
  Future<void> _addMeal(String mealType, MealLog meal) async {
    setState(() {
      mealLogs[mealType]!.add(meal);
    });
    await _saveMealToFirebase(meal); // Save to Firebase after adding
  }

  // Update a meal and save to Firebase
  Future<void> _updateMeal(MealLog existingMeal, MealLog updatedMeal) async {
    setState(() {
      final index = mealLogs[existingMeal.mealType]!.indexWhere((m) => m.id == existingMeal.id);
      if (index != -1) {
        updatedMeal.id = existingMeal.id; // Keep the same Firestore ID
        mealLogs[existingMeal.mealType]![index] = updatedMeal;
      }
    });
    await _saveMealToFirebase(updatedMeal); // Save to Firebase after updating
  }

  // Delete a meal and save to Firebase
  Future<void> _deleteMeal(MealLog meal) async {
    setState(() {
      mealLogs[meal.mealType]!.removeWhere((m) => m.id == meal.id);
    });
    await _deleteMealFromFirebase(meal); // Delete from Firebase
  }

  @override
  Widget build(BuildContext context) {
    // Calculate statistics
    final totalMeals = mealLogs.values.fold(0, (sum, meals) => sum + meals.length);
    final today = DateTime.now();
    final todayMeals = mealLogs.values.expand((meals) => meals).where((meal) {
      return meal.date.year == today.year &&
          meal.date.month == today.month &&
          meal.date.day == today.day;
    }).length;

    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      body: Column(
        children: [
          // MODERN HEADER (Same as Medication page)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF2E96B2).withOpacity(0.3),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Bar
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: IconButton(
                            icon: Icon(
                              Icons.arrow_back_ios_new,
                              color: Colors.white,
                              size: 24,
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                            },
                          ),
                        ),
                        Spacer(),
                        Text(
                          "Nutrition & Meals",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Spacer(),
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.restaurant_menu_outlined,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),

                    // Statistics Cards
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.today_rounded,
                            count: todayMeals.toString(),
                            label: "Today's Meals",
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.history_rounded,
                            count: totalMeals.toString(),
                            label: "Total Logged",
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // MEAL BUTTONS GRID
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildMealCard(
                    mealType: "Breakfast",
                    iconPath: "assets/icons/breakfast.png",
                    color: Color(0xFFFF6B6B),
                    gradient: LinearGradient(
                      colors: [Color(0xFFFF6B6B), Color(0xFFFF8E8E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  _buildMealCard(
                    mealType: "Lunch",
                    iconPath: "assets/icons/lunch.png",
                    color: Color(0xFF4EAFA4),
                    gradient: LinearGradient(
                      colors: [Color(0xFF4EAFA4), Color(0xFF5AECE2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  _buildMealCard(
                    mealType: "Dinner",
                    iconPath: "assets/icons/dinner.png",
                    color: Color(0xFFFF6B9D),
                    gradient: LinearGradient(
                      colors: [Color(0xFFFF6B9D), Color(0xFFFF8FB3)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  _buildMealCard(
                    mealType: "Snacks",
                    iconPath: "assets/icons/snacks.png",
                    color: Color(0xFF5AC8FF),
                    gradient: LinearGradient(
                      colors: [Color(0xFF5AC8FF), Color(0xFF82D1F6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      // FLOATING ACTION BUTTON for Summary with summary.png icon
      floatingActionButton: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(34),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF2E96B2).withOpacity(0.4),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(34),
            onTap: () {
              _navigateToSummaryPage();
            },
            child: Center(
              child: Image.asset(
                "assets/icons/summary.png",
                width: 32,
                height: 32,
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  // Method to navigate to summary page
  void _navigateToSummaryPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DailySummaryPage(
          mealLogs: mealLogs,
          showEditDialog: _showAddMealDialog,
          onDeleteMeal: _deleteMeal,
        ),
      ),
    ).then((_) {
      // When returning from summary page, refresh the main page
      setState(() {});
    });
  }

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFF2E96B2).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Color(0xFF2E96B2), size: 24),
          ),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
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
        ],
      ),
    );
  }

  Widget _buildMealCard({
    required String mealType,
    required String iconPath,
    required Color color,
    required Gradient gradient,
  }) {
    final mealCount = mealLogs[mealType]?.length ?? 0;
    final today = DateTime.now();
    final todayMealCount = mealLogs[mealType]?.where((meal) =>
    meal.date.year == today.year &&
        meal.date.month == today.month &&
        meal.date.day == today.day
    ).length ?? 0;

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            _showAddMealDialog(mealType, redirectToSummary: true);
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Image.asset(
                      iconPath,
                      width: 32,
                      height: 32,
                    ),
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  mealType,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "$todayMealCount today • $mealCount total",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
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

  Future<void> _showAddMealDialog(String mealType, {MealLog? existingMeal, bool redirectToSummary = false}) {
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Color(0xFF2E96B2).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.restaurant_menu_rounded,
                              color: Color(0xFF2E96B2),
                              size: 24,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            existingMeal == null ? "Add $mealType" : "Edit $mealType",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: foodController,
                                decoration: InputDecoration(
                                  labelText: "Food Name",
                                  hintText: "Type food name...",
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Color(0xFF2E96B2)),
                                  ),
                                  prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[500]),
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

                              const SizedBox(height: 12),

                              // Suggestions list with fixed height
                              if (suggestions.isNotEmpty && foodController.text.isNotEmpty)
                                Container(
                                  height: 150,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: suggestions.length,
                                    itemBuilder: (context, index) {
                                      final item = suggestions[index];
                                      return ListTile(
                                        leading: Icon(Icons.fastfood_rounded, color: Color(0xFF2E96B2)),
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
                                decoration: InputDecoration(
                                  labelText: "Portion Size",
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Color(0xFF2E96B2)),
                                  ),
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

                              // Nutrition information card
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: calories > 0 ? Color(0xFFE8F5E8) : Color(0xFFFFF0F0),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: calories > 0 ? Colors.green.shade200 : Colors.red.shade200,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          calories > 0 ? Icons.check_circle_rounded : Icons.info_rounded,
                                          color: calories > 0 ? Colors.green : Colors.red,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          calories > 0 ? "Nutrition Information" : "Food Not Found",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: calories > 0 ? Colors.green : Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      calories > 0
                                          ? "🔥 $calories cal • 🥩 ${protein.toStringAsFixed(1)}g • 🍚 ${carbs.toStringAsFixed(1)}g • 🥑 ${fat.toStringAsFixed(1)}g"
                                          : "This food is not in our database",
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: calories > 0 ? Colors.green.shade800 : Colors.red.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // only show the custom-add card if user typed something and food not found
                              if (foodController.text.trim().isNotEmpty && calories == 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12.0),
                                  child: Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Icon(Icons.info_outline_rounded, color: Colors.orange, size: 28),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  "Add Custom Food",
                                                  style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 16
                                                  ),
                                                ),
                                                SizedBox(height: 4),
                                                Text(
                                                  "Add this food manually to save it for later",
                                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                                ),
                                              ],
                                            ),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Color(0xFF2E96B2),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                            ),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => AddCustomFoodPage(
                                                    mealType: mealType,
                                                    onSave:
                                                        (name, cal, protein, carbs, fat, portion) async {
                                                      // Save custom food to Firebase
                                                      await _saveCustomFoodToFirebase(
                                                        name: name,
                                                        calories: cal,
                                                        protein: protein,
                                                        carbs: carbs,
                                                        fat: fat,
                                                      );

                                                      // Create and add the meal
                                                      final newMeal = MealLog(
                                                        date: DateTime.now(),
                                                        mealType: mealType,
                                                        foodName: name,
                                                        portion: portion,
                                                        calories: cal,
                                                        protein: protein,
                                                        carbs: carbs,
                                                        fat: fat,
                                                      );
                                                      await _addMeal(mealType, newMeal);

                                                      // Close the add food page
                                                      Navigator.pop(context);

                                                      // Close the meal dialog
                                                      Navigator.pop(context);

                                                      // Navigate to summary page if redirectToSummary is true
                                                      if (redirectToSummary) {
                                                        _navigateToSummaryPage();
                                                      }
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

                      const SizedBox(height: 20),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.grey[600],
                              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text("Cancel"),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF2E96B2),
                              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              String foodName = foodController.text.trim();
                              if (calories > 0 && foodName.isNotEmpty) {
                                if (existingMeal != null) {
                                  // Update existing meal
                                  final updatedMeal = MealLog(
                                    date: existingMeal.date,
                                    mealType: existingMeal.mealType,
                                    foodName: foodName,
                                    portion: portionMultiplier,
                                    calories: calories,
                                    protein: protein,
                                    carbs: carbs,
                                    fat: fat,
                                    id: existingMeal.id, // Keep the same ID
                                  );
                                  await _updateMeal(existingMeal, updatedMeal);
                                } else {
                                  // Add new meal
                                  final newMeal = MealLog(
                                    date: DateTime.now(),
                                    mealType: mealType,
                                    foodName: foodName,
                                    portion: portionMultiplier,
                                    calories: calories,
                                    protein: protein,
                                    carbs: carbs,
                                    fat: fat,
                                  );
                                  await _addMeal(mealType, newMeal);
                                }

                                Navigator.of(context).pop();

                                if (existingMeal == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text("✅ Added $foodName to $mealType"),
                                      backgroundColor: Colors.green,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  );
                                }

                                // Navigate to summary page if redirectToSummary is true
                                if (redirectToSummary) {
                                  _navigateToSummaryPage();
                                }
                              }
                            },
                            child: Text(existingMeal == null ? "Add Meal" : "Save Changes"),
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

//Meal log
class MealLog {
  DateTime date;
  String mealType;
  String foodName;
  double portion;
  int calories;
  double protein;
  double carbs;
  double fat;
  String? id; // Firestore document ID

  MealLog({
    required this.date,
    required this.mealType,
    required this.foodName,
    required this.portion,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.id,
  });

  // Optional: Add a toMap method for Firebase
  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'mealType': mealType,
      'foodName': foodName,
      'portion': portion,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }
}

//Daily Summary Page
class DailySummaryPage extends StatefulWidget {
  final Map<String, List<MealLog>> mealLogs;
  final Future<void> Function(String mealType, {MealLog? existingMeal}) showEditDialog;
  final Future<void> Function(MealLog meal) onDeleteMeal;

  const DailySummaryPage({
    super.key,
    required this.mealLogs,
    required this.showEditDialog,
    required this.onDeleteMeal,
  });

  @override
  State<DailySummaryPage> createState() => _DailySummaryPageState();
}

class _DailySummaryPageState extends State<DailySummaryPage> {
  // Filter options
  String _selectedFilter = 'Today'; // Default filter
  DateTime? _selectedDate;

  // Filter options list
  final List<String> _filterOptions = [
    'Today',
    'Yesterday',
    'Last 7 Days',
    'This Month',
    'Custom Date',
    'All Time'
  ];

  @override
  Widget build(BuildContext context) {
    final allMeals = widget.mealLogs.entries.expand((entry) => entry.value).toList();

    // Apply filter based on selection
    List<MealLog> filteredMeals = _applyFilter(allMeals);

    // Group filtered meals by date
    Map<String, List<MealLog>> mealsByDate = {};
    for (var meal in filteredMeals) {
      String dateStr = "${meal.date.year}-${meal.date.month}-${meal.date.day}";
      mealsByDate[dateStr] = mealsByDate[dateStr] ?? [];
      mealsByDate[dateStr]!.add(meal);
    }

    // Sort dates in descending order (newest first)
    final sortedDates = mealsByDate.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          "Nutrition Summary",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Color(0xFF2E96B2),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Section
          _buildFilterSection(),

          // Summary Content
          Expanded(
            child: sortedDates.isEmpty
                ? _buildEmptyState()
                : _buildSummaryList(sortedDates, mealsByDate),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Filter by Date",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              if (_selectedDate != null && _selectedFilter == 'Custom Date')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Color(0xFF2E96B2).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: Color(0xFF2E96B2),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatCustomDate(_selectedDate!),
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF2E96B2),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Filter Chips - FIXED with SingleChildScrollView
          SizedBox(
            height: 80, // Fixed height to contain all chips
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filterOptions.map((filter) {
                  bool isSelected = _selectedFilter == filter;
                  return Container(
                    margin: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(filter),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (filter == 'Custom Date') {
                          _selectCustomDate();
                        } else {
                          setState(() {
                            _selectedFilter = filter;
                            _selectedDate = null;
                          });
                        }
                      },
                      backgroundColor: Colors.grey[100],
                      selectedColor: Color(0xFF2E96B2),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[700],
                      ),
                      checkmarkColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected ? Color(0xFF2E96B2) : Colors.grey[300]!,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Method to apply filters
  List<MealLog> _applyFilter(List<MealLog> allMeals) {
    final now = DateTime.now();

    switch (_selectedFilter) {
      case 'Today':
        return allMeals.where((meal) {
          return meal.date.year == now.year &&
              meal.date.month == now.month &&
              meal.date.day == now.day;
        }).toList();

      case 'Yesterday':
        final yesterday = now.subtract(Duration(days: 1));
        return allMeals.where((meal) {
          return meal.date.year == yesterday.year &&
              meal.date.month == yesterday.month &&
              meal.date.day == yesterday.day;
        }).toList();

      case 'Last 7 Days':
        final sevenDaysAgo = now.subtract(Duration(days: 7));
        return allMeals.where((meal) {
          return meal.date.isAfter(sevenDaysAgo) ||
              meal.date.isAtSameMomentAs(sevenDaysAgo);
        }).toList();

      case 'This Month':
        return allMeals.where((meal) {
          return meal.date.year == now.year &&
              meal.date.month == now.month;
        }).toList();

      case 'Custom Date':
        if (_selectedDate == null) {
          return [];
        }
        return allMeals.where((meal) {
          return meal.date.year == _selectedDate!.year &&
              meal.date.month == _selectedDate!.month &&
              meal.date.day == _selectedDate!.day;
        }).toList();

      case 'All Time':
      default:
        return allMeals;
    }
  }

  // Method to select custom date
  Future<void> _selectCustomDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: Color(0xFF2E96B2),
            colorScheme: ColorScheme.light(
              primary: Color(0xFF2E96B2),
              onPrimary: Colors.white,
            ),
            buttonTheme: ButtonThemeData(
              textTheme: ButtonTextTheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedFilter = 'Custom Date';
      });
    }
  }

  // Format custom date for display
  String _formatCustomDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  Widget _buildEmptyState() {
    String message = _getEmptyStateMessage();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Color(0xFF2E96B2).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.restaurant_menu_outlined,
              size: 60,
              color: Color(0xFF2E96B2).withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "No meals found",
            style: TextStyle(
              fontSize: 20,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              message,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  String _getEmptyStateMessage() {
    switch (_selectedFilter) {
      case 'Today':
        return "No meals logged for today. Add a meal to start tracking your nutrition!";
      case 'Yesterday':
        return "No meals logged for yesterday.";
      case 'Last 7 Days':
        return "No meals logged in the last 7 days.";
      case 'This Month':
        return "No meals logged this month.";
      case 'Custom Date':
        if (_selectedDate != null) {
          return "No meals logged on ${_formatCustomDate(_selectedDate!)}";
        }
        return "Please select a date to view meals.";
      case 'All Time':
        return "No meals logged yet. Add your first meal to see your nutrition summary!";
      default:
        return "No meals found for the selected filter.";
    }
  }

  Widget _buildSummaryList(List<String> sortedDates, Map<String, List<MealLog>> mealsByDate) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary Statistics Card - SIMPLIFIED VERSION
          _buildSummaryStatsCard(mealsByDate),
          const SizedBox(height: 16),

          // Date-wise meal entries
          ...sortedDates.map((dateStr) {
            final meals = mealsByDate[dateStr]!;

            // Calculate totals for this date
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

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatDate(dateStr),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E96B2),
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
                          if (meals.where((meal) => meal.mealType == mealType).isNotEmpty)
                            _buildMealTypeSection(mealType, meals.where((meal) => meal.mealType == mealType).toList()),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),

          // Nutrition Legend Card
          const SizedBox(height: 16),
          _buildNutritionLegend(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Summary Statistics Card - SIMPLIFIED VERSION
  Widget _buildSummaryStatsCard(Map<String, List<MealLog>> mealsByDate) {
    int totalDays = mealsByDate.length;
    int totalMeals = mealsByDate.values.fold(0, (sum, meals) => sum + meals.length);

    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    mealsByDate.values.forEach((meals) {
      for (var meal in meals) {
        totalCalories += meal.calories;
        totalProtein += meal.protein;
        totalCarbs += meal.carbs;
        totalFat += meal.fat;
      }
    });

    double avgCaloriesPerDay = totalDays > 0 ? totalCalories / totalDays : 0;
    double avgMealsPerDay = totalDays > 0 ? totalMeals / totalDays : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Clean Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Viewing:",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    _selectedFilter,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E96B2),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Color(0xFF2E96B2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "$totalDays ${totalDays == 1 ? 'day' : 'days'}",
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF2E96B2),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // MEALS SECTION - Clearer grouping
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  "MEALS",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildSimpleStatItem(
                      value: totalMeals.toString(),
                      label: "Total Meals",
                      icon: Icons.restaurant_menu_rounded,
                      color: Color(0xFF2E96B2),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildSimpleStatItem(
                      value: avgMealsPerDay.toStringAsFixed(0),
                      label: "Average Per Day",
                      icon: Icons.timeline_rounded,
                      color: Color(0xFF4ECDC4),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // CALORIES SECTION - Clearer grouping
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  "CALORIES",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _buildSimpleStatItem(
                      value: "${totalCalories.toInt()}",
                      label: "Total Calories",
                      icon: Icons.local_fire_department_rounded,
                      color: Colors.orange,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildSimpleStatItem(
                      value: avgCaloriesPerDay.toInt().toString(),
                      label: "Average Per Day",
                      icon: Icons.timeline_rounded,
                      color: Color(0xFFFF6B6B),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 24),
          Divider(color: Colors.grey.shade300),
          const SizedBox(height: 16),

          // NUTRITION SECTION - Clearer title
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  "NUTRITION TOTALS",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNutritionTotalItem(
                    value: "${totalProtein.toStringAsFixed(0)}g",
                    label: "Protein",
                    icon: Icons.fitness_center_rounded,
                    color: Colors.blue,
                  ),
                  _buildNutritionTotalItem(
                    value: "${totalCarbs.toStringAsFixed(0)}g",
                    label: "Carbs",
                    icon: Icons.grain_rounded,
                    color: Colors.orange,
                  ),
                  _buildNutritionTotalItem(
                    value: "${totalFat.toStringAsFixed(0)}g",
                    label: "Fat",
                    icon: Icons.water_drop_rounded,
                    color: Colors.green,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleStatItem({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: color,
              ),
              const SizedBox(width: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionTotalItem({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionLegend() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF2E96B2),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                "Nutrition Legend",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E96B2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildLegendItem("🔥", "Calories", "Energy from food"),
              _buildLegendItem("🥩", "Protein", "Builds & repairs tissues"),
              _buildLegendItem("🍚", "Carbs", "Main energy source"),
              _buildLegendItem("🥑", "Fats", "Stored energy & vitamins"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String emoji, String title, String description) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                emoji,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            description,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMealTypeSection(String mealType, List<MealLog> meals) {
    Color getMealColor(String type) {
      switch (type.toLowerCase()) {
        case "breakfast":
          return const Color(0xFFFF6B6B);
        case "lunch":
          return const Color(0xFF4ECDC4);
        case "dinner":
          return const Color(0xFFFF6B9D);
        case "snacks":
          return const Color(0xFFFFE66D);
        default:
          return const Color(0xFF2E96B2);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: getMealColor(mealType),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getMealTypeIcon(mealType),
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                mealType.toUpperCase(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: getMealColor(mealType),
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

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          meal.foodName,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Portion: $portionText",
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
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
              icon: const Icon(Icons.edit_rounded, color: Color(0xFF2E96B2), size: 20),
              onPressed: () async {
                await widget.showEditDialog(meal.mealType, existingMeal: meal);
                setState(() {});
              },
            ),
            IconButton(
              icon: Icon(Icons.delete_rounded, color: Colors.red.shade400, size: 20),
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
  }) {
    final textStyle = compact
        ? TextStyle(fontSize: 12, color: Colors.grey.shade700)
        : const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: Colors.grey,
    );

    if (compact) {
      return Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          Text("🔥 $calories cal", style: textStyle.copyWith(
            color: Colors.red.shade600,
            fontWeight: FontWeight.bold,
          )),
          Text("🥩 ${protein.toStringAsFixed(1)}g", style: textStyle),
          Text("🍚 ${carbs.toStringAsFixed(1)}g", style: textStyle),
          Text("🥑 ${fat.toStringAsFixed(1)}g", style: textStyle),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "🔥 $calories calories",
            style: textStyle.copyWith(
              color: Colors.red.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              Text("🥩 ${protein.toStringAsFixed(1)}g protein", style: textStyle),
              Text("🍚 ${carbs.toStringAsFixed(1)}g carbs", style: textStyle),
              Text("🥑 ${fat.toStringAsFixed(1)}g fat", style: textStyle),
            ],
          ),
        ],
      );
    }
  }

  IconData _getMealTypeIcon(String mealType) {
    switch (mealType.toLowerCase()) {
      case "breakfast":
        return Icons.breakfast_dining_rounded;
      case "lunch":
        return Icons.lunch_dining_rounded;
      case "dinner":
        return Icons.dinner_dining_rounded;
      case "snacks":
        return Icons.local_cafe_rounded;
      default:
        return Icons.restaurant_rounded;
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
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return '';
    }
  }

  void _showDeleteConfirmation(MealLog meal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.delete_rounded, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Text(
              "Delete Meal",
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to delete ${meal.foodName} from ${meal.mealType}?",
          style: TextStyle(color: Colors.grey[600]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(context);
              await widget.onDeleteMeal(meal);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Deleted ${meal.foodName}"),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
            child: const Text("Delete"),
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
      backgroundColor: Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text("Add Custom Food", style: TextStyle(color: Colors.white)),
        backgroundColor: Color(0xFF2E96B2),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 15,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: "Food Name",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF2E96B2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: caloriesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Calories",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF2E96B2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: proteinController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Protein (g)",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF2E96B2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: carbsController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Carbs (g)",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF2E96B2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: fatController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Fat (g)",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF2E96B2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField(
                    value: portionSize,
                    items: ["Small", "Medium", "Large"]
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) => setState(() => portionSize = v!),
                    decoration: InputDecoration(
                      labelText: "Portion Size",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF2E96B2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF2E96B2),
                      padding: EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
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

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "✅ Added $name ($calories kcal)",
                            style: const TextStyle(fontSize: 16),
                          ),
                          backgroundColor: Colors.green,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );

                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    child: const Text("Save Food", style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}