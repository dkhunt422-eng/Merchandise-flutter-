import 'package:flutter/material.dart';

class OrdersBillingScreen extends StatefulWidget {
  const OrdersBillingScreen({super.key});

  @override
  State<OrdersBillingScreen> createState() => _OrdersBillingScreenState();
}

class _OrdersBillingScreenState extends State<OrdersBillingScreen> {
  static const Color primaryBlue = Color(0xFF2864F0);
  static const Color pageColor = Color(0xFFF3F4F6);
  static const Color borderColor = Color(0xFFE1E4E9);
  static const Color textColor = Color(0xFF202124);
  static const Color secondaryColor = Color(0xFF697386);

  int selectedTab = 0;

  final customerNameController = TextEditingController();
  final phoneController = TextEditingController();

  final itemNameController = TextEditingController();
  final weightController = TextEditingController(text: '85');
  final makingController = TextEditingController();

  final List<BillItem> items = [];
  final List<BillRecord> history = [];

  bool showItemForm = true;

  @override
  void dispose() {
    customerNameController.dispose();
    phoneController.dispose();
    itemNameController.dispose();
    weightController.dispose();
    makingController.dispose();
    super.dispose();
  }

  double get totalWeight => items.fold(0, (sum, item) => sum + item.weight);

  double get totalMakingCharges =>
      items.fold(0, (sum, item) => sum + item.makingCharges);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: selectedTab == 0 ? _buildCreateBill() : _buildHistory(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Container(
      height: 95,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Orders & Billing',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: textColor,
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 26,
                color: secondaryColor,
              ),
              Positioned(
                top: -1,
                right: -1,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF4050),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // CREATE BILL / HISTORY TABS

  Widget _buildTabs() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE5E7EB),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            _tabButton(
              'Create Bill',
              selectedTab == 0,
              () => setState(() => selectedTab = 0),
            ),
            _tabButton(
              'History',
              selectedTab == 1,
              () => setState(() => selectedTab = 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF8F9FA) : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x10000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? textColor : secondaryColor,
            ),
          ),
        ),
      ),
    );
  }

  // CREATE BILL CONTENT

  Widget _buildCreateBill() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Customer Details'),
          const SizedBox(height: 14),
          _buildCustomerCard(),
          const SizedBox(height: 25),
          _sectionTitle('Items (${items.length})'),
          const SizedBox(height: 14),
          if (showItemForm) _buildAddItemCard(),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...items.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildItemCard(entry.key, entry.value),
              ),
            ),
            const SizedBox(height: 12),
            _buildBillSummary(),
          ],
          if (!showItemForm)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => showItemForm = true),
                icon: const Icon(Icons.add),
                label: const Text('Add Another Item'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryBlue,
                  side: const BorderSide(color: primaryBlue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _createBill,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: const Text(
                'Create Bill',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: textColor,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  // CUSTOMER DETAILS

  Widget _buildCustomerCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldLabel('Customer Name'),
          _textField(
            controller: customerNameController,
            hint: 'Enter name',
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          _fieldLabel('Phone Number'),
          _textField(
            controller: phoneController,
            hint: 'Enter phone number',
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
    );
  }

  // ADD ITEM FORM

  Widget _buildAddItemCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Add Item',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    showItemForm = false;
                    _clearItemForm();
                  });
                },
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          _textField(
            controller: itemNameController,
            hint: 'Item Name (e.g., Silver Ring)',
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: _textField(
                  controller: _weightFieldController(),
                  hint: 'Weight (g)',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _textField(
                  controller: _makingFieldController(),
                  hint: 'Making Charges (₹)',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            height: 47,
            child: ElevatedButton.icon(
              onPressed: _addItem,
              icon: const Icon(Icons.add, size: 19),
              label: const Text(
                'Add Item',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ITEM FORM CONTROLLERS
  // These methods return the existing controllers.

  TextEditingController _weightFieldController() => weightController;

  TextEditingController _makingFieldController() => makingController;

  Widget _buildItemCard(int index, BillItem item) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.diamond_outlined, color: primaryBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${_formatNumber(item.weight)} g · Making ₹${_formatNumber(item.makingCharges)}',
                  style: const TextStyle(fontSize: 11, color: secondaryColor),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove item',
            onPressed: () => setState(() => items.removeAt(index)),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFFF4050),
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  // BILL SUMMARY

  Widget _buildBillSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bill Summary',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 15),
          _summaryRow('Total Items', '${items.length}'),
          const SizedBox(height: 10),
          _summaryRow('Total Weight', '${_formatNumber(totalWeight)} g'),
          const SizedBox(height: 10),
          _summaryRow(
            'Total Making Charges',
            '₹${_formatNumber(totalMakingCharges)}',
          ),
          const Divider(height: 24),
          _summaryRow(
            'Making Charges Total',
            '₹${_formatNumber(totalMakingCharges)}',
            bold: true,
          ),
          const SizedBox(height: 6),
          const Text(
            'Metal value and taxes are not included in this total.',
            style: TextStyle(fontSize: 10, color: secondaryColor),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: bold ? textColor : secondaryColor,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            color: textColor,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // HISTORY

  Widget _buildHistory() {
    if (history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8EDFF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 30,
                  color: primaryBlue,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No bills yet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your created bills will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: secondaryColor),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => setState(() => selectedTab = 0),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Create Bill'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bill = history[index];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.customerName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${bill.itemCount} items · ${bill.phone}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: secondaryColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      bill.createdAt,
                      style: const TextStyle(
                        fontSize: 10,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '₹${_formatNumber(bill.totalMakingCharges)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // INPUT HELPERS

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: secondaryColor,
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        style: const TextStyle(fontSize: 13, color: textColor),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF8A8A8A)),
          filled: true,
          fillColor: pageColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: primaryBlue),
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      border: Border.all(color: borderColor),
    );
  }

  // ACTIONS

  void _addItem() {
    final name = itemNameController.text.trim();
    final weight = double.tryParse(weightController.text.trim());
    final making = double.tryParse(makingController.text.trim());

    if (name.isEmpty ||
        weight == null ||
        weight <= 0 ||
        making == null ||
        making < 0) {
      _showMessage(
        'Invalid Item',
        'Enter an item name, a valid weight, and making charges.',
      );
      return;
    }

    setState(() {
      items.add(BillItem(name: name, weight: weight, makingCharges: making));
      showItemForm = false;
      _clearItemForm();
    });
  }

  void _clearItemForm() {
    itemNameController.clear();
    weightController.text = '85';
    makingController.clear();
  }

  void _createBill() {
    final name = customerNameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      _showMessage(
        'Customer Details Required',
        'Please enter the customer name and phone number.',
      );
      return;
    }

    if (items.isEmpty) {
      _showMessage(
        'No Items Added',
        'Add at least one item before creating a bill.',
      );
      return;
    }

    setState(() {
      history.insert(
        0,
        BillRecord(
          customerName: name,
          phone: phone,
          itemCount: items.length,
          totalMakingCharges: totalMakingCharges,
          createdAt: _currentDateTime(),
        ),
      );

      items.clear();
      customerNameController.clear();
      phoneController.clear();
      showItemForm = true;
      selectedTab = 1;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Bill created successfully.')));
  }

  String _currentDateTime() {
    final now = DateTime.now();
    final date =
        '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';

    return '$date · $hour:$minute $period';
  }

  String _formatNumber(double number) {
    return number == number.roundToDouble()
        ? number.toInt().toString()
        : number.toStringAsFixed(2);
  }

  void _showMessage(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // BOTTOM NAVIGATION

  Widget _buildBottomNavigation() {
    return Container(
      height: 73,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          _navItem(Icons.grid_view_rounded, 'Home'),
          _navItem(Icons.inventory_2_outlined, 'Inventory'),
          _navItem(Icons.factory_outlined, 'Production'),
          _navItem(Icons.people_outline_rounded, 'Team'),
          _navItem(Icons.menu_rounded, 'Menu'),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label) {
    return Expanded(
      child: InkWell(
        onTap: () {
          // Connect to the shared app navigation in main.dart.
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: secondaryColor),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: secondaryColor),
            ),
          ],
        ),
      ),
    );
  }
}

// BILL ITEM MODEL

class BillItem {
  final String name;
  final double weight;
  final double makingCharges;

  const BillItem({
    required this.name,
    required this.weight,
    required this.makingCharges,
  });
}

// BILL HISTORY MODEL

class BillRecord {
  final String customerName;
  final String phone;
  final int itemCount;
  final double totalMakingCharges;
  final String createdAt;

  const BillRecord({
    required this.customerName,
    required this.phone,
    required this.itemCount,
    required this.totalMakingCharges,
    required this.createdAt,
  });
}
