import 'package:flutter/material.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  static const Color pageColor = Color(0xFFF3F4F6);
  static const Color textColor = Color(0xFF202124);
  static const Color secondaryColor = Color(0xFF697386);
  static const Color borderColor = Color(0xFFE0E3E8);
  static const Color blueColor = Color(0xFF2867E8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBusinessProfile(context),
                    const SizedBox(height: 25),

                    _buildSection(
                      context,
                      title: 'Business',
                      items: [
                        MenuItemData(
                          title: 'Billing & Orders',
                          icon: Icons.receipt_long_outlined,
                          color: const Color(0xFFFF3658),
                          background: const Color(0xFFFFF0F2),
                        ),
                        MenuItemData(
                          title: 'Purchases & Suppliers',
                          icon: Icons.shopping_cart_outlined,
                          color: const Color(0xFF3985FF),
                          background: const Color(0xFFEDF5FF),
                        ),
                        MenuItemData(
                          title: 'Customers & Directory',
                          icon: Icons.people_outline_rounded,
                          color: const Color(0xFF655BFF),
                          background: const Color(0xFFEEF0FF),
                        ),
                        MenuItemData(
                          title: 'Finance & Accounts',
                          icon: Icons.credit_card_outlined,
                          color: const Color(0xFF00B982),
                          background: const Color(0xFFE9FBF4),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    _buildSection(
                      context,
                      title: 'Operations',
                      items: [
                        MenuItemData(
                          title: 'Task Management',
                          icon: Icons.work_outline_rounded,
                          color: const Color(0xFFFF9800),
                          background: const Color(0xFFFFF8E7),
                        ),
                        MenuItemData(
                          title: 'Internal Communication',
                          icon: Icons.chat_bubble_outline_rounded,
                          color: const Color(0xFFAD42FF),
                          background: const Color(0xFFF8F0FF),
                        ),
                        MenuItemData(
                          title: 'Reports & Analytics',
                          icon: Icons.description_outlined,
                          color: const Color(0xFFFF4F9A),
                          background: const Color(0xFFFFEFF6),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    _buildSection(
                      context,
                      title: 'System',
                      items: [
                        MenuItemData(
                          title: 'Settings & Permissions',
                          icon: Icons.settings_outlined,
                          color: const Color(0xFF697386),
                          background: const Color(0xFFF0F2F5),
                        ),
                        MenuItemData(
                          title: 'Help & Support',
                          icon: Icons.help_outline_rounded,
                          color: const Color(0xFF697386),
                          background: const Color(0xFFF0F2F5),
                        ),
                      ],
                    ),

                    const SizedBox(height: 23),

                    _buildSignOutButton(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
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
              'Menu',
              style: TextStyle(
                color: textColor,
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                color: secondaryColor,
                size: 26,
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

  // BUSINESS PROFILE

  Widget _buildBusinessProfile(BuildContext context) {
    return InkWell(
      onTap: () => _showMessage(
        context,
        'Business profile',
        'Business profile details will be available here.',
      ),
      borderRadius: BorderRadius.circular(25),
      child: Container(
        height: 88,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF222222), Color(0xFF292929)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: const [
            BoxShadow(
              color: Color(0x18000000),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF393939),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF555555)),
              ),
              alignment: Alignment.center,
              child: const Text(
                'RS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Raj Silver Industries',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Business Owner (Admin)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Color(0xFFB9B9B9), fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SECTION WITH MENU ROWS

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<MenuItemData> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 13),
          child: Text(
            title,
            style: const TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: borderColor),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  _buildMenuRow(context, items[i]),
                  if (i != items.length - 1)
                    const Divider(height: 1, thickness: 1, color: borderColor),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuRow(BuildContext context, MenuItemData item) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () => _openMenuItem(context, item.title),
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.background,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(item.icon, size: 21, color: item.color),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      color: textColor,
                      fontSize: 14,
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

  // SIGN OUT

  Widget _buildSignOutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 57,
      child: OutlinedButton.icon(
        onPressed: () => _confirmSignOut(context),
        icon: const Icon(
          Icons.logout_rounded,
          size: 19,
          color: Color(0xFFFF2638),
        ),
        label: const Text(
          'Sign Out',
          style: TextStyle(
            color: Color(0xFFFF2638),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xFFFFF1F2),
          side: const BorderSide(color: Color(0xFFFFDCDD)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sign Out'),
        content: const Text(
          'Are you sure you want to sign out of your account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _showMessage(
                context,
                'Sign Out',
                'Connect your authentication service here to complete sign out.',
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF2638),
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  // MENU ITEM ACTIONS

  void _openMenuItem(BuildContext context, String title) {
    _showMessage(context, title, 'The $title screen can be connected here.');
  }

  void _showMessage(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // BOTTOM NAVIGATION

  Widget _buildBottomNavigation(BuildContext context) {
    return Container(
      height: 73,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          _navItem(context, Icons.grid_view_rounded, 'Home'),
          _navItem(context, Icons.inventory_2_outlined, 'Inventory'),
          _navItem(context, Icons.factory_outlined, 'Production'),
          _navItem(context, Icons.people_outline_rounded, 'Team'),
          _navItem(context, Icons.menu_rounded, 'Menu', selected: true),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    IconData icon,
    String label, {
    bool selected = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () {
          // Connect this item to the main app navigation.
          if (!selected) {
            _showMessage(
              context,
              label,
              'Connect $label to your app navigation.',
            );
          }
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFEAF0FF) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected ? blueColor : secondaryColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: selected ? blueColor : secondaryColor,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// MENU ITEM MODEL

class MenuItemData {
  final String title;
  final IconData icon;
  final Color color;
  final Color background;

  const MenuItemData({
    required this.title,
    required this.icon,
    required this.color,
    required this.background,
  });
}
