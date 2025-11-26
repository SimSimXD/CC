import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'AddDependent.dart';

class ManageDependent extends StatefulWidget {
  const ManageDependent({super.key});

  @override
  State<ManageDependent> createState() => _ManageDependentState();
}

class _ManageDependentState extends State<ManageDependent>
    with SingleTickerProviderStateMixin {

  final List<String> dependents = [
    'Mother',
    'Father',
    'Grandfather'
  ];

  final Color primaryColor = const Color(0xFF2E96B2);

  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  bool _showSlideDrawer = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<double>(begin: -500, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleSlideDrawer() {
    setState(() {
      _showSlideDrawer = !_showSlideDrawer;

      if (_showSlideDrawer) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [

        // Main Scaffold (AppBar + body)
        Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leadingWidth: 75, // <-- important, allows more space for leading widget
            leading: Padding(
              padding: const EdgeInsets.only(left: 20.0), // padding from screen edge
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 51,
                  height: 51,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E96B2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/upbutton.svg',
                      width: 19,
                      height: 38,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            title: const Text(
              'Dependent List',
              style: TextStyle(
                color: Colors.black,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 20.0), // add padding from right edge
                child: IconButton(
                  icon: SvgPicture.asset(
                    'assets/icons/Plus.svg',
                    width: 40,
                    height: 40,
                    color: primaryColor,
                  ),
                  onPressed: _toggleSlideDrawer,
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              _buildMainContent(),

              // Overlay inside the body but drawer is outside
              if (_showSlideDrawer)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _toggleSlideDrawer,
                    child: Container(color: Colors.black.withOpacity(0.0)),
                  ),
                ),
            ],
          ),
        ),

        // Drawer (THIS IS NOW ABOVE THE APPBAR)
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Positioned(
              top: _slideAnimation.value,
              left: 0,
              right: 0,
              child: child!,
            );
          },
          child: _buildSlideDownDrawer(),
        ),
      ],
    );
  }

  // 📌 MAIN CONTENT
  Widget _buildMainContent() {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        if (_showSlideDrawer) _toggleSlideDrawer();
      },
      child: Container(
        padding: const EdgeInsets.only(top: 20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: dependents.length,
                  itemBuilder: (context, index) {
                    return _buildDependentItem(dependents[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 📌 DRAWER UI (unchanged visually)
  Widget _buildSlideDownDrawer() {
    return Material(
      elevation: 8,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.only(top: 40, left: 20, right: 20, bottom: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF2E96B2),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: Text(
                      "What would you like to add?",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    padding: const EdgeInsets.only(top: 20),
                    icon:
                    const Icon(Icons.close, color: Colors.white, size: 28),
                    onPressed: _toggleSlideDrawer,
                  ),
                ],
              ),
            ),

            _buildSlideDrawerItem(
              title: "Invite Care Member",
              onTap: () {
                _toggleSlideDrawer();
              },
            ),

            _buildSlideDrawerItem(
              title: "Add Dependent",
              onTap: () {
                _toggleSlideDrawer();
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddDependent()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Slide Drawer Action Item
  Widget _buildSlideDrawerItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 0),
          alignment: Alignment.centerLeft,
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  // Dependent Item
  Widget _buildDependentItem(String name) {
    return Container(
      margin: const EdgeInsets.only(bottom: 25),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // User icon
          SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 2,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/user.svg',
                    width: 31,
                    height: 32,
                    color: primaryColor,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              name,
              textAlign: TextAlign.center, // ✅ Correct property
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
