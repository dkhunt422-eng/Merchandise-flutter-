import 'package:flutter/material.dart';

class StartNewJob extends StatefulWidget {
  const StartNewJob({super.key});

  @override
  State<StartNewJob> createState() => _StartNewJobState();
}

class _StartNewJobState extends State<StartNewJob> {
  final TextEditingController productNameController = TextEditingController();

  final TextEditingController quantityController = TextEditingController();

  @override
  void dispose() {
    productNameController.dispose();
    quantityController.dispose();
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
                        "Start New Job",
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
                          color: Color(0xFF202124),
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 27),

                // ========================================================
                // PRODUCT NAME
                // ========================================================
                _fieldLabel("PRODUCT NAME"),

                const SizedBox(height: 8),

                _textField(
                  controller: productNameController,
                  hintText: "e.g. Silver Chains (22 inch)",
                  keyboardType: TextInputType.text,
                ),

                const SizedBox(height: 17),

                // ========================================================
                // QUANTITY
                // ========================================================
                _fieldLabel("QUANTITY TO PRODUCE"),

                const SizedBox(height: 8),

                _textField(
                  controller: quantityController,
                  hintText: "e.g. 50 pcs",
                  keyboardType: TextInputType.text,
                ),

                const SizedBox(height: 25),

                // ========================================================
                // CREATE JOB
                // ========================================================
                SizedBox(
                  width: double.infinity,
                  height: 53,
                  child: ElevatedButton(
                    onPressed: _createJob,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF191919),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      "Create Job",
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
  // CREATE JOB
  // ======================================================================

  void _createJob() {
    final productName = productNameController.text.trim();
    final quantity = quantityController.text.trim();

    if (productName.isEmpty || quantity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter product name and quantity."),
        ),
      );
      return;
    }

    // TODO:
    // Send new production job to your backend/API.

    Navigator.pop(context, {"productName": productName, "quantity": quantity});
  }
}
