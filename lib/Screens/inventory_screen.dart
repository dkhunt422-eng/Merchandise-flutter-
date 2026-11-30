import 'package:flutter/material.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int selectedCategory = 0;

  final List<String> categories = [
    "All",
    "Raw Material",
    "Finished",
    "Semi-Finished",
  ];

  final List<InventoryItem> items = [
    InventoryItem(
      name: "999 Fine Silver Granules",
      sku: "RM-001",
      type: "Raw Material",
      quantity: "12.5 kg",
      status: "In Stock",
      statusColor: Color(0xFF00A878),
    ),
    InventoryItem(
      name: "92.5 Sterling Alloy",
      sku: "RM-002",
      type: "Alloy",
      quantity: "4.2 kg",
      status: "Low Stock",
      statusColor: Color(0xFFFF3D4D),
    ),
    InventoryItem(
      name: "Silver Chains (22 inch)",
      sku: "FG-104",
      type: "Finished",
      quantity: "850 g",
      status: "In Stock",
      statusColor: Color(0xFF00A878),
    ),
    InventoryItem(
      name: "Silver Anklets (Traditional)",
      sku: "FG-105",
      type: "Finished",
      quantity: "1.2 kg",
      status: "In Stock",
      statusColor: Color(0xFF00A878),
    ),
    InventoryItem(
      name: "Unpolished Rings",
      sku: "SF-050",
      type: "Semi-Finished",
      quantity: "450 g",
      status: "In Process",
      statusColor: Color(0xFFFFA000),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      body: SafeArea(
        child: Column(
          children: [
            // ============================================================
            // HEADER
            // ============================================================
            Container(
              height: 96,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 35, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE3E5E8))),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      "Inventory",
                      style: TextStyle(
                        color: Color(0xFF202124),
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),

                  // Notification
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: Color(0xFF697386),
                        size: 26,
                      ),
                      Positioned(
                        right: -1,
                        top: -1,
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
            ),

            // ============================================================
            // SEARCH + FILTER + CATEGORIES
            // ============================================================
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Search
                      Expanded(
                        child: Container(
                          height: 41,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F2F4),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const TextField(
                            decoration: InputDecoration(
                              hintText: "Search SKU or Name...",
                              hintStyle: TextStyle(
                                color: Color(0xFF737C8D),
                                fontSize: 14,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: Color(0xFF687386),
                                size: 21,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 9),

                      // Filter button
                      Container(
                        width: 41,
                        height: 41,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F2F4),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            _showFilterSheet();
                          },
                          icon: const Icon(
                            Icons.filter_alt_outlined,
                            color: Color(0xFF202124),
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Categories
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final selected = selectedCategory == index;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedCategory = index;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 17),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFF191919)
                                  : const Color(0xFFF1F2F4),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              categories[index],
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF697386),
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ============================================================
            // INVENTORY LIST
            // ============================================================
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _inventoryCard(items[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // ================================================================
      // FLOATING ADD BUTTON
      // ================================================================
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Add inventory item
        },
        backgroundColor: const Color(0xFF2867E8),
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 29),
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      // ================================================================
      // BOTTOM NAVIGATION
      // ================================================================
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  // ====================================================================
  // INVENTORY CARD
  // ====================================================================

  Widget _inventoryCard(InventoryItem item) {
    return Container(
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE0E2E6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // --------------------------------------------------------------
          // PRODUCT ICON
          // --------------------------------------------------------------
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFE9ECF1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: Color(0xFF737D8D),
              size: 24,
            ),
          ),

          const SizedBox(width: 16),

          // --------------------------------------------------------------
          // PRODUCT INFORMATION
          // --------------------------------------------------------------
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF202124),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 6),

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9ECF1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.sku,
                        style: const TextStyle(
                          color: Color(0xFF687386),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Flexible(
                      child: Text(
                        item.type,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF737C8D),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // --------------------------------------------------------------
          // QUANTITY + STATUS
          // --------------------------------------------------------------
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.quantity,
                style: const TextStyle(
                  color: Color(0xFF202124),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                item.status,
                style: TextStyle(
                  color: item.statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ====================================================================
  // BOTTOM NAVIGATION
  // ====================================================================

  Widget _bottomNavigation() {
    return Container(
      height: 73,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE0E2E6))),
      ),
      child: Row(
        children: [
          _navItem(
            icon: Icons.menu_rounded,
            label: "Menu",
            selected: false,
            onTap: () {},
          ),
          _navItem(
            icon: Icons.inventory_2_outlined,
            label: "Inventory",
            selected: true,
            onTap: () {},
          ),
          _navItem(
            icon: Icons.analytics_outlined,
            label: "Production",
            selected: false,
            onTap: () {},
          ),
          _navItem(
            icon: Icons.people_outline_rounded,
            label: "Team",
            selected: false,
            onTap: () {},
          ),
          _navItem(
            icon: Icons.menu_rounded,
            label: "Menu",
            selected: false,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected
                  ? const Color(0xFF2867E8)
                  : const Color(0xFF687386),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? const Color(0xFF2867E8)
                    : const Color(0xFF687386),
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ====================================================================
  // FILTER SHEET
  // ====================================================================

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Filter Inventory",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              const Text(
                "Stock Status",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),

              _filterOption("In Stock"),
              _filterOption("Low Stock"),
              _filterOption("In Process"),
            ],
          ),
        );
      },
    );
  }

  Widget _filterOption(String title) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.circle_outlined, color: Color(0xFF697386)),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      onTap: () {
        Navigator.pop(context);
      },
    );
  }
}

// ========================================================================
// INVENTORY MODEL
// ========================================================================

class InventoryItem {
  final String name;
  final String sku;
  final String type;
  final String quantity;
  final String status;
  final Color statusColor;

  InventoryItem({
    required this.name,
    required this.sku,
    required this.type,
    required this.quantity,
    required this.status,
    required this.statusColor,
  });
}
