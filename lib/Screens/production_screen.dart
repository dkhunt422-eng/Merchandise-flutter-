import 'package:flutter/material.dart';

class ProductionScreen extends StatefulWidget {
  const ProductionScreen({super.key});

  @override
  State<ProductionScreen> createState() => _ProductionScreenState();
}

class _ProductionScreenState extends State<ProductionScreen> {
  final List<ProductionJob> jobs = [
    ProductionJob(
      jobId: "JOB-4012",
      name: "Silver Chains (22 inch)",
      quantity: "Quantity: 100 pcs",
      process: "Polishing (Running)",
      progress: 0.85,
      progressText: "85%",
      remaining: "2h remaining",
      progressColor: const Color(0xFF00BE83),
    ),
    ProductionJob(
      jobId: "JOB-4013",
      name: "Traditional Anklets",
      quantity: "Quantity: 50 pairs",
      process: "Casting (Running)",
      progress: 0.30,
      progressText: "30%",
      remaining: "5h remaining",
      progressColor: const Color(0xFF2867E8),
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
            _header(),

            // ============================================================
            // BODY
            // ============================================================
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 17, 16, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ----------------------------------------------------
                    // PRODUCTION SUMMARY
                    // ----------------------------------------------------
                    _summaryCards(),

                    const SizedBox(height: 32),

                    // ----------------------------------------------------
                    // CURRENT FLOOR JOBS
                    // ----------------------------------------------------
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Current Floor Jobs",
                            style: TextStyle(
                              color: Color(0xFF202124),
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () {
                            // TODO: View all production jobs
                          },
                          child: const Text(
                            "View All",
                            style: TextStyle(
                              color: Color(0xFF2867E8),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 17),

                    // ----------------------------------------------------
                    // JOB CARDS
                    // ----------------------------------------------------
                    ...jobs.map(
                      (job) => Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: _jobCard(job),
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
      // ADD JOB BUTTON
      // ================================================================
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Add production job
        },
        backgroundColor: const Color(0xFF191919),
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 29),
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      // ================================================================
      // BOTTOM NAVIGATION
      // ================================================================
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  // ======================================================================
  // HEADER
  // ======================================================================

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 35, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E4E8))),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Production",
                  style: TextStyle(
                    color: Color(0xFF202124),
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  "Factory Floor Status",
                  style: TextStyle(color: Color(0xFF697386), fontSize: 14),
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
    );
  }

  // ======================================================================
  // SUMMARY CARDS
  // ======================================================================

  Widget _summaryCards() {
    return SizedBox(
      height: 123,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _summaryCard(
            width: 141,
            value: "3",
            label: "Active Jobs",
            icon: Icons.factory_outlined,
            iconColor: Colors.white,
            iconBackground: const Color(0xFF191919),
            cardColor: const Color(0xFF191919),
            valueColor: Colors.white,
            labelColor: const Color(0xFFB8BBC0),
          ),

          const SizedBox(width: 15),

          _summaryCard(
            width: 141,
            value: "0",
            label: "Completed Today",
            icon: Icons.check_circle_outline_rounded,
            iconColor: const Color(0xFF00A878),
            iconBackground: Colors.white,
            cardColor: Colors.white,
            valueColor: const Color(0xFF202124),
            labelColor: const Color(0xFF697386),
          ),

          const SizedBox(width: 15),

          _summaryCard(
            width: 141,
            value: "1",
            label: "Delayed",
            icon: Icons.access_time_rounded,
            iconColor: const Color(0xFFFFA000),
            iconBackground: Colors.white,
            cardColor: Colors.white,
            valueColor: const Color(0xFF202124),
            labelColor: const Color(0xFF697386),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard({
    required double width,
    required String value,
    required String label,
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required Color cardColor,
    required Color valueColor,
    required Color labelColor,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(17, 15, 15, 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: cardColor == Colors.white
              ? const Color(0xFFE0E2E6)
              : const Color(0xFF191919),
        ),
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
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),

          const SizedBox(height: 3),

          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 30,
              height: 1,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: labelColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ======================================================================
  // PRODUCTION JOB CARD
  // ======================================================================

  Widget _jobCard(ProductionJob job) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 15),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --------------------------------------------------------------
          // JOB ID + PAUSE BUTTON
          // --------------------------------------------------------------
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9ECF1),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  job.jobId,
                  style: const TextStyle(
                    color: Color(0xFF687386),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const Spacer(),

              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFFEAF1FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pause,
                  color: Color(0xFF2867E8),
                  size: 21,
                ),
              ),
            ],
          ),

          const SizedBox(height: 1),

          // --------------------------------------------------------------
          // JOB NAME
          // --------------------------------------------------------------
          Text(
            job.name,
            style: const TextStyle(
              color: Color(0xFF202124),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            job.quantity,
            style: const TextStyle(color: Color(0xFF737C8D), fontSize: 12),
          ),

          const SizedBox(height: 12),

          // --------------------------------------------------------------
          // PROCESS + PERCENTAGE
          // --------------------------------------------------------------
          Row(
            children: [
              Expanded(
                child: Text(
                  job.process,
                  style: const TextStyle(
                    color: Color(0xFF2867E8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              Text(
                job.progressText,
                style: const TextStyle(
                  color: Color(0xFF687386),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // --------------------------------------------------------------
          // PROGRESS BAR
          // --------------------------------------------------------------
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: job.progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE3E6EB),
              valueColor: AlwaysStoppedAnimation<Color>(job.progressColor),
            ),
          ),

          const SizedBox(height: 7),

          // --------------------------------------------------------------
          // REMAINING
          // --------------------------------------------------------------
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              job.remaining,
              style: const TextStyle(color: Color(0xFF7B8494), fontSize: 10),
            ),
          ),
        ],
      ),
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
            selected: true,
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
}

// ==========================================================================
// PRODUCTION JOB MODEL
// ==========================================================================

class ProductionJob {
  final String jobId;
  final String name;
  final String quantity;
  final String process;
  final double progress;
  final String progressText;
  final String remaining;
  final Color progressColor;

  ProductionJob({
    required this.jobId,
    required this.name,
    required this.quantity,
    required this.process,
    required this.progress,
    required this.progressText,
    required this.remaining,
    required this.progressColor,
  });
}
