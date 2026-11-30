import 'package:flutter/material.dart';

class WorkforceScreen extends StatelessWidget {
  const WorkforceScreen({super.key});

  final List<Worker> workers = const [
    Worker(
      name: "Amit Sharma",
      role: "Master Craftsman",
      time: "08:50 AM",
      status: WorkerStatus.present,
      imageUrl: "",
    ),
    Worker(
      name: "Suresh Kumar",
      role: "Quality Check",
      time: "08:55 AM",
      status: WorkerStatus.present,
      imageUrl: "",
    ),
    Worker(
      name: "Vikram Singh",
      role: "Casting Operator",
      time: "09:30 AM",
      status: WorkerStatus.late,
      imageUrl: "",
    ),
    Worker(
      name: "Rahul Verma",
      role: "Inventory Manager",
      time: "—",
      status: WorkerStatus.absent,
      imageUrl: "",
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
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 35, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE1E3E7))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Workforce",
                          style: TextStyle(
                            color: Color(0xFF202124),
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),

                        SizedBox(height: 5),

                        Text(
                          "Today's Attendance",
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

            // ============================================================
            // CONTENT
            // ============================================================
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ====================================================
                    // ATTENDANCE SUMMARY
                    // ====================================================
                    Row(
                      children: [
                        Expanded(
                          child: _attendanceCard(
                            icon: Icons.person_outline_rounded,
                            iconColor: const Color(0xFF00B982),
                            value: "2",
                            label: "PRESENT",
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _attendanceCard(
                            icon: Icons.access_time_rounded,
                            iconColor: const Color(0xFFFFA000),
                            value: "1",
                            label: "LATE",
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: _attendanceCard(
                            icon: Icons.person_remove_outlined,
                            iconColor: const Color(0xFFFF4050),
                            value: "1",
                            label: "ABSENT",
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 23),

                    // ====================================================
                    // ACTION BUTTONS
                    // ====================================================
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 51,
                            child: ElevatedButton(
                              onPressed: () {
                                _markAllPresent(context);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF191919),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: const Text(
                                "Mark All Present",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: SizedBox(
                            height: 51,
                            child: OutlinedButton(
                              onPressed: () {
                                _showLeaveRequests(context);
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF202124),
                                side: const BorderSide(
                                  color: Color(0xFFE0E2E6),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: const Text(
                                "Leave Requests",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 26),

                    // ====================================================
                    // DIRECTORY TITLE
                    // ====================================================
                    const Text(
                      "Directory",
                      style: TextStyle(
                        color: Color(0xFF202124),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ====================================================
                    // WORKER LIST
                    // ====================================================
                    ...workers.map(
                      (worker) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _workerCard(context, worker),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // ================================================================
      // BOTTOM NAVIGATION
      // ================================================================
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  // ======================================================================
  // ATTENDANCE CARD
  // ======================================================================

  Widget _attendanceCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      height: 117,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE0E2E6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 24),

          const SizedBox(height: 7),

          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF202124),
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF697386),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================================
  // WORKER CARD
  // ======================================================================

  Widget _workerCard(BuildContext context, Worker worker) {
    final Color statusColor;

    switch (worker.status) {
      case WorkerStatus.present:
        statusColor = const Color(0xFF00B982);
        break;

      case WorkerStatus.late:
        statusColor = const Color(0xFFFFA000);
        break;

      case WorkerStatus.absent:
        statusColor = const Color(0xFFFF4050);
        break;
    }

    return Container(
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 13),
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
          // EMPLOYEE PHOTO
          // --------------------------------------------------------------
          _employeeAvatar(worker),

          const SizedBox(width: 13),

          // --------------------------------------------------------------
          // EMPLOYEE INFORMATION
          // --------------------------------------------------------------
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  worker.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF202124),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  worker.role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF697386),
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 4),

                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 6),

                    Text(
                      worker.time,
                      style: const TextStyle(
                        color: Color(0xFF697386),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --------------------------------------------------------------
          // CALL BUTTON
          // --------------------------------------------------------------
          GestureDetector(
            onTap: () {
              _callEmployee(context, worker);
            },
            child: Container(
              width: 41,
              height: 41,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F2F4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.phone_outlined,
                color: Color(0xFF202124),
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================================
  // EMPLOYEE AVATAR
  // ======================================================================

  Widget _employeeAvatar(Worker worker) {
    // Replace imageUrl with the actual employee image later.
    //
    // If imageUrl is empty, a placeholder avatar is displayed.

    if (worker.imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          worker.imageUrl,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _avatarPlaceholder();
          },
        ),
      );
    }

    return _avatarPlaceholder();
  }

  Widget _avatarPlaceholder() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7EA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.person, color: Color(0xFF8A919D), size: 25),
    );
  }

  // ======================================================================
  // BOTTOM NAVIGATION
  // ======================================================================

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
            icon: Icons.grid_view_rounded,
            label: "Home",
            selected: false,
            onTap: () {},
          ),

          _navItem(
            icon: Icons.inventory_2_outlined,
            label: "Inventory",
            selected: false,
            onTap: () {},
          ),

          _navItem(
            icon: Icons.factory_outlined,
            label: "Production",
            selected: false,
            onTap: () {},
          ),

          _navItem(
            icon: Icons.people_outline_rounded,
            label: "Team",
            selected: true,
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
            Container(
              width: selected ? 36 : 30,
              height: selected ? 32 : 27,
              decoration: selected
                  ? const BoxDecoration(
                      color: Color(0xFFEAF1FF),
                      shape: BoxShape.circle,
                    )
                  : null,
              child: Icon(
                icon,
                size: 21,
                color: selected
                    ? const Color(0xFF2867E8)
                    : const Color(0xFF687386),
              ),
            ),

            const SizedBox(height: 3),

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

  // ======================================================================
  // ACTIONS
  // ======================================================================

  void _markAllPresent(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("All employees marked as present.")),
    );
  }

  void _showLeaveRequests(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Leave Requests",
                  style: TextStyle(
                    color: Color(0xFF202124),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 18),

                const Center(
                  child: Text(
                    "No pending leave requests.",
                    style: TextStyle(color: Color(0xFF697386), fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _callEmployee(BuildContext context, Worker worker) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Calling ${worker.name}...")));
  }
}

// ==========================================================================
// WORKER MODEL
// ==========================================================================

enum WorkerStatus { present, late, absent }

class Worker {
  final String name;
  final String role;
  final String time;
  final WorkerStatus status;
  final String imageUrl;

  const Worker({
    required this.name,
    required this.role,
    required this.time,
    required this.status,
    required this.imageUrl,
  });
}
