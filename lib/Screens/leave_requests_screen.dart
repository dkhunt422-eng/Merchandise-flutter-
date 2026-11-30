import 'package:flutter/material.dart';

class LeaveRequestsScreen extends StatefulWidget {
  const LeaveRequestsScreen({super.key});

  @override
  State<LeaveRequestsScreen> createState() => _LeaveRequestsScreenState();
}

class _LeaveRequestsScreenState extends State<LeaveRequestsScreen> {
  int selectedTab = 0;

  final List<LeaveRequest> requests = [
    LeaveRequest(
      id: 'LR-001',
      name: 'Vikram Singh',
      role: 'Casting Operator',
      dates: '30 Jul – 31 Jul',
      duration: '2d',
      reason: "Fever and doctor's appointment",
      leaveType: 'Sick',
      time: 'Today, 8:45 AM',
      status: LeaveStatus.pending,
    ),
    LeaveRequest(
      id: 'LR-002',
      name: 'Rahul Verma',
      role: 'Inventory Manager',
      dates: '29 Jul – 29 Jul',
      duration: '1d',
      reason: 'Family emergency — travel required',
      leaveType: 'Emergency',
      time: 'Today, 7:10 AM',
      status: LeaveStatus.pending,
    ),
  ];

  List<LeaveRequest> get visibleRequests {
    if (selectedTab == 0) {
      return requests.where((r) => r.status == LeaveStatus.pending).toList();
    }

    return requests.where((r) => r.status != LeaveStatus.pending).toList();
  }

  int get pendingCount =>
      requests.where((r) => r.status == LeaveStatus.pending).length;

  int get approvedCount =>
      requests.where((r) => r.status == LeaveStatus.approved).length;

  int get approvedDays => requests
      .where((r) => r.status == LeaveStatus.approved)
      .fold(0, (sum, r) => sum + r.days);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 17, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummary(),
                    const SizedBox(height: 16),
                    if (visibleRequests.isEmpty)
                      _buildEmptyState()
                    else
                      ...visibleRequests.map(
                        (request) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildRequestCard(request),
                        ),
                      ),
                  ],
                ),
              ),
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
        border: Border(bottom: BorderSide(color: Color(0xFFE2E4E8))),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Leave Requests',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: Color(0xFF202124),
                letterSpacing: -0.5,
              ),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 25,
                color: Color(0xFF697386),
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

  // TABS AND ADD BUTTON

  Widget _buildTabs() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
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
                    label: 'Pending',
                    selected: selectedTab == 0,
                    count: pendingCount,
                    onTap: () => setState(() => selectedTab = 0),
                  ),
                  _tabButton(
                    label: 'History',
                    selected: selectedTab == 1,
                    onTap: () => setState(() => selectedTab = 1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 42,
            height: 42,
            child: ElevatedButton(
              onPressed: _showNewLeaveDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF191919),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Icon(Icons.add, size: 23),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    int? count,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF8F9FA) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? const Color(0xFF202124)
                      : const Color(0xFF697386),
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFA000),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // SUMMARY CARDS

  Widget _buildSummary() {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            icon: Icons.access_time_rounded,
            color: const Color(0xFFFF9800),
            value: '$pendingCount',
            label: 'PENDING',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            icon: Icons.check_rounded,
            color: const Color(0xFF00C389),
            value: '$approvedCount',
            label: 'APPROVED',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            icon: Icons.calendar_month_outlined,
            color: const Color(0xFF3478F6),
            value: '$approvedDays',
            label: 'DAYS OFF',
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
  }) {
    return Container(
      height: 93,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE0E3E8)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: Color(0xFF202124),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              letterSpacing: 0.3,
              fontWeight: FontWeight.w700,
              color: Color(0xFF697386),
            ),
          ),
        ],
      ),
    );
  }

  // LEAVE REQUEST CARD

  Widget _buildRequestCard(LeaveRequest request) {
    final isPending = request.status == LeaveStatus.pending;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE0E3E8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Employee details and status
          Row(
            children: [
              _employeeAvatar(request.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF202124),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      request.role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF697386),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _pill(request.leaveType, _leaveTypeColor(request.leaveType)),
                  const SizedBox(height: 5),
                  _pill(
                    _statusLabel(request.status),
                    _statusColor(request.status),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Date range
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2F4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 16,
                  color: Color(0xFF697386),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    request.dates,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF202124),
                    ),
                  ),
                ),
                Text(
                  request.duration,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF202124),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Reason
          Text(
            '"${request.reason}"',
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: Color(0xFF697386),
            ),
          ),

          const SizedBox(height: 12),

          // Request ID, timestamp and actions
          Row(
            children: [
              Expanded(
                child: Text(
                  '${request.id} · ${request.time}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF80899A),
                  ),
                ),
              ),
              if (isPending) ...[
                _actionButton(
                  icon: Icons.close_rounded,
                  color: const Color(0xFFFF4050),
                  background: const Color(0xFFFFF0F1),
                  onTap: () => _updateStatus(request, LeaveStatus.rejected),
                ),
                const SizedBox(width: 8),
                _actionButton(
                  icon: Icons.check_rounded,
                  color: const Color(0xFF00AD7A),
                  background: const Color(0xFFE9FBF4),
                  onTap: () => _updateStatus(request, LeaveStatus.approved),
                ),
              ] else
                _pill(
                  _statusLabel(request.status),
                  _statusColor(request.status),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _employeeAvatar(String name) {
    // Replace with your employee image assets when available.
    final initials = name
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0])
        .take(2)
        .join();

    return Container(
      width: 45,
      height: 45,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EBF0),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: Color(0xFF596579),
        ),
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required Color background,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 38,
      height: 38,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
  }

  Color _leaveTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'sick':
        return const Color(0xFFFF4050);
      case 'emergency':
        return const Color(0xFFE89A00);
      default:
        return const Color(0xFF3478F6);
    }
  }

  Color _statusColor(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return const Color(0xFFFF9800);
      case LeaveStatus.approved:
        return const Color(0xFF00AD7A);
      case LeaveStatus.rejected:
        return const Color(0xFFFF4050);
    }
  }

  String _statusLabel(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return 'Pending';
      case LeaveStatus.approved:
        return 'Approved';
      case LeaveStatus.rejected:
        return 'Rejected';
    }
  }

  // EMPTY HISTORY STATE

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 20),
      child: const Column(
        children: [
          Icon(Icons.event_note_outlined, size: 40, color: Color(0xFF9AA2B1)),
          SizedBox(height: 12),
          Text(
            'No leave requests here',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF202124),
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Requests will appear here when available.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF697386)),
          ),
        ],
      ),
    );
  }

  // APPROVE OR REJECT

  void _updateStatus(LeaveRequest request, LeaveStatus status) {
    setState(() {
      request.status = status;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${request.name}: ${_statusLabel(status).toLowerCase()}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ADD LEAVE REQUEST

  void _showNewLeaveDialog() {
    final nameController = TextEditingController();
    final reasonController = TextEditingController();
    final daysController = TextEditingController(text: '1');
    String leaveType = 'Sick';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'New Leave Request',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _inputLabel('EMPLOYEE NAME'),
                        TextField(
                          controller: nameController,
                          decoration: _inputDecoration('Enter employee name'),
                        ),
                        const SizedBox(height: 14),
                        _inputLabel('LEAVE TYPE'),
                        DropdownButtonFormField<String>(
                          initialValue: leaveType,
                          decoration: _inputDecoration('Select leave type'),
                          items: const [
                            DropdownMenuItem(
                              value: 'Sick',
                              child: Text('Sick'),
                            ),
                            DropdownMenuItem(
                              value: 'Emergency',
                              child: Text('Emergency'),
                            ),
                            DropdownMenuItem(
                              value: 'Casual',
                              child: Text('Casual'),
                            ),
                            DropdownMenuItem(
                              value: 'Personal',
                              child: Text('Personal'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setSheetState(() => leaveType = value);
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        _inputLabel('NUMBER OF DAYS'),
                        TextField(
                          controller: daysController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('e.g. 2'),
                        ),
                        const SizedBox(height: 14),
                        _inputLabel('REASON'),
                        TextField(
                          controller: reasonController,
                          maxLines: 2,
                          decoration: _inputDecoration('Enter leave reason'),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () {
                              final name = nameController.text.trim();
                              final reason = reasonController.text.trim();
                              final days = int.tryParse(
                                daysController.text.trim(),
                              );

                              if (name.isEmpty ||
                                  reason.isEmpty ||
                                  days == null ||
                                  days < 1) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a name, valid days, and reason.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setState(() {
                                requests.insert(
                                  0,
                                  LeaveRequest(
                                    id: 'LR-${(requests.length + 1).toString().padLeft(3, '0')}',
                                    name: name,
                                    role: 'Employee',
                                    dates: 'Dates not set',
                                    duration: '${days}d',
                                    days: days,
                                    reason: reason,
                                    leaveType: leaveType,
                                    time: 'Just now',
                                    status: LeaveStatus.pending,
                                  ),
                                );
                                selectedTab = 0;
                              });

                              Navigator.pop(sheetContext);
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
                              'Submit Request',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      reasonController.dispose();
      daysController.dispose();
    });
  }

  Widget _inputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF697386),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9299A6), fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF3F4F6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E4E9)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE1E4E9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF3478F6)),
      ),
    );
  }

  // BOTTOM NAVIGATION

  Widget _buildBottomNavigation() {
    return Container(
      height: 73,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE0E3E8))),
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
          if (label == 'Team') {
            Navigator.maybePop(context);
          }
          // Connect the remaining tabs to your app's main navigation.
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: const Color(0xFF697386)),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Color(0xFF697386)),
            ),
          ],
        ),
      ),
    );
  }
}

// DATA MODEL

enum LeaveStatus { pending, approved, rejected }

class LeaveRequest {
  final String id;
  final String name;
  final String role;
  final String dates;
  final String duration;
  final String reason;
  final String leaveType;
  final String time;
  final int days;
  LeaveStatus status;

  LeaveRequest({
    required this.id,
    required this.name,
    required this.role,
    required this.dates,
    required this.duration,
    required this.reason,
    required this.leaveType,
    required this.time,
    this.days = 1,
    required this.status,
  });
}
