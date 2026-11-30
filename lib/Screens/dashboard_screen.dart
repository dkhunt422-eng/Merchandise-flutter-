import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      body: SafeArea(
        child: Column(
          children: [
            // =========================================================
            // HEADER
            // =========================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 38, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE4E5E8))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Greeting
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Good Morning, Raj",
                          style: TextStyle(
                            color: Color(0xFF202124),
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          "Owner Overview",
                          style: TextStyle(
                            color: Color(0xFF697386),
                            fontSize: 14,
                          ),
                        ),
                      ],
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

            // =========================================================
            // BODY
            // =========================================================
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // =================================================
                    // STAT CARDS
                    // =================================================
                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            icon: Icons.inventory_2_outlined,
                            iconColor: const Color(0xFF1769FF),
                            iconBackground: const Color(0xFFEAF2FF),
                            title: "Daily Production",
                            value: "12.5 kg",
                          ),
                        ),

                        const SizedBox(width: 16),

                        Expanded(
                          child: _statCard(
                            icon: Icons.verified_user_outlined,
                            iconColor: const Color(0xFF00A878),
                            iconBackground: const Color(0xFFE9FAF3),
                            title: "Total Inventory",
                            value: "19.2 kg",
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // =================================================
                    // ATTENTION NEEDED
                    // =================================================
                    const Text(
                      "Attention Needed",
                      style: TextStyle(
                        color: Color(0xFF202124),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Low Stock
                    _attentionCard(
                      icon: Icons.arrow_downward_rounded,
                      iconColor: const Color(0xFFFF3E4D),
                      iconBackground: const Color(0xFFFFF0F1),
                      title: "Low Stock Alert",
                      subtitle: "1 items below threshold.",
                      action: "Order",
                      onTap: () {
                        // TODO: Open order screen
                      },
                    ),

                    const SizedBox(height: 12),

                    // Pending Approval
                    _attentionCard(
                      icon: Icons.access_time_rounded,
                      iconColor: const Color(0xFFFFA000),
                      iconBackground: const Color(0xFFFFF8E7),
                      title: "Pending Approval",
                      subtitle: "1 jobs waiting to start.",
                      action: "Review",
                      onTap: () {
                        // TODO: Open pending approval screen
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===============================================================
  // STAT CARD
  // ===============================================================

  Widget _statCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String value,
  }) {
    return Container(
      height: 139,
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE1E3E7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),

          const Spacer(),

          // Title
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF697386),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 5),

          // Value
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF202124),
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ===============================================================
  // ATTENTION CARD
  // ===============================================================

  Widget _attentionCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String subtitle,
    required String action,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE1E3E7)),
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
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),

          const SizedBox(width: 16),

          // Text
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF202124),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF7B8494),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Action
          GestureDetector(
            onTap: onTap,
            child: Text(
              action,
              style: const TextStyle(
                color: Color(0xFF2463E9),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
