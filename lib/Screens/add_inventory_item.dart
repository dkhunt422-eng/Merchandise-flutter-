import 'package:flutter/material.dart';

class AddInventoryItem extends StatefulWidget {
  const AddInventoryItem({super.key});

  @override
  State<AddInventoryItem> createState() => _AddInventoryItemState();
}

class _AddInventoryItemState extends State<AddInventoryItem> {
  final TextEditingController itemNameController = TextEditingController();

  final TextEditingController weightController = TextEditingController();

  String selectedCategory = "Raw Material";

  final List<String> categories = [
    "Raw Material",
    "Finished",
    "Semi-Finished",
    "Alloy",
  ];

  @override
  void dispose() {
    itemNameController.dispose();
    weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ========================================================
                // TITLE + CLOSE
                // ========================================================
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Add Inventory Item",
                        style: TextStyle(
                          color: Color(0xFF202124),
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),

                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE8EBEF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 21,
                          color: Color(0xFF202124),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 26),

                // ========================================================
                // ITEM NAME
                // ========================================================
                _fieldLabel("ITEM NAME"),

                const SizedBox(height: 8),

                _textField(
                  controller: itemNameController,
                  hintText: "e.g. 999 Fine Silver Granules",
                  keyboardType: TextInputType.text,
                ),

                const SizedBox(height: 17),

                // ========================================================
                // CATEGORY
                // ========================================================
                _fieldLabel("CATEGORY"),

                const SizedBox(height: 8),

                GestureDetector(
                  onTap: _showCategoryPicker,
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 17),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F2F4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE1E3E7)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedCategory,
                            style: const TextStyle(
                              color: Color(0xFF202124),
                              fontSize: 14,
                            ),
                          ),
                        ),

                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF687386),
                          size: 21,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 17),

                // ========================================================
                // INITIAL WEIGHT
                // ========================================================
                _fieldLabel("INITIAL WEIGHT (KG)"),

                const SizedBox(height: 8),

                _textField(
                  controller: weightController,
                  hintText: "e.g. 5.5",
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),

                const SizedBox(height: 25),

                // ========================================================
                // ADD BUTTON
                // ========================================================
                SizedBox(
                  width: double.infinity,
                  height: 53,
                  child: ElevatedButton(
                    onPressed: _addInventoryItem,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF191919),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      "Add to Inventory",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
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

  // ======================================================================
  // FIELD LABEL
  // ======================================================================

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF687386),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    );
  }

  // ======================================================================
  // TEXT FIELD
  // ======================================================================

  Widget _textField({
    required TextEditingController controller,
    required String hintText,
    required TextInputType keyboardType,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE1E3E7)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Color(0xFF8A909B), fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 13,
          ),
        ),
        style: const TextStyle(color: Color(0xFF202124), fontSize: 14),
      ),
    );
  }

  // ======================================================================
  // CATEGORY PICKER
  // ======================================================================

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Select Category",
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),

                const SizedBox(height: 15),

                ...categories.map((category) {
                  final isSelected = category == selectedCategory;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      category,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF2867E8),
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        selectedCategory = category;
                      });

                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  // ======================================================================
  // ADD ITEM
  // ======================================================================

  void _addInventoryItem() {
    final itemName = itemNameController.text.trim();
    final weight = weightController.text.trim();

    if (itemName.isEmpty || weight.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter item name and initial weight."),
        ),
      );
      return;
    }

    // TODO:
    // Send item to backend/API here.

    Navigator.pop(context, {
      "name": itemName,
      "category": selectedCategory,
      "weight": weight,
    });
  }
}
