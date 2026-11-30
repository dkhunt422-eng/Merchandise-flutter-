import 'package:flutter/material.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  static const Color primary = Color(0xFF282828);
  static const Color pageColor = Color(0xFFF3F4F6);
  static const Color borderColor = Color(0xFFE0E4EA);
  static const Color secondary = Color(0xFF697386);
  static const Color blue = Color(0xFF655BFF);

  final TextEditingController searchController = TextEditingController();

  final List<Customer> customers = [
    Customer(
      name: 'Anita Jewellers',
      type: 'Wholesale',
      phone: '+91 98765 43210',
      location: 'Mumbai, MH',
      balance: 145000,
      status: AccountStatus.owes,
    ),
    Customer(
      name: 'Kalyan Silvers',
      type: 'Retail',
      phone: '+91 91234 56780',
      location: 'Pune, MH',
      balance: 25000,
      status: AccountStatus.advance,
    ),
    Customer(
      name: 'Ramesh & Sons',
      type: 'Wholesale',
      phone: '+91 99887 76655',
      location: 'Surat, GJ',
      balance: 0,
      status: AccountStatus.settled,
    ),
    Customer(
      name: 'Shree Silver House',
      type: 'Retail',
      phone: '+91 98765 12345',
      location: 'Rajkot, GJ',
      balance: 8500,
      status: AccountStatus.owes,
    ),
  ];

  List<Customer> get filteredCustomers {
    final query = searchController.text.trim().toLowerCase();

    if (query.isEmpty) return customers;

    return customers.where((customer) {
      return customer.name.toLowerCase().contains(query) ||
          customer.phone.toLowerCase().contains(query) ||
          customer.location.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Column(
                children: [
                  _buildSearch(),
                  _buildDirectoryHeader(),
                  Expanded(child: _buildCustomerList()),
                ],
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
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Customers & Directory',
              style: TextStyle(
                color: primary,
                fontSize: 20,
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
                size: 26,
                color: secondary,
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

  // SEARCH

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: SizedBox(
        height: 48,
        child: TextField(
          controller: searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search customers by name or phone...',
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF8B8B8B)),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: secondary,
              size: 22,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
              borderSide: const BorderSide(color: blue),
            ),
          ),
        ),
      ),
    );
  }

  // DIRECTORY TITLE AND ADD ACTION

  Widget _buildDirectoryHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Directory (${filteredCustomers.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
          ),
          InkWell(
            onTap: _showAddCustomerDialog,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: Text(
                '+ Add New',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // CUSTOMER LIST

  Widget _buildCustomerList() {
    final list = filteredCustomers;

    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.person_search_outlined,
                size: 48,
                color: secondary,
              ),
              const SizedBox(height: 12),
              const Text(
                'No customers found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Try a different name or phone number.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: secondary),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _showAddCustomerDialog,
                child: const Text('Add New Customer'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildCustomerCard(list[index]),
        );
      },
    );
  }

  // CUSTOMER CARD

  Widget _buildCustomerCard(Customer customer) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF0FF),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  customer.name.trim().isEmpty
                      ? '?'
                      : customer.name.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: blue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          customer.type,
                          style: const TextStyle(
                            fontSize: 10,
                            color: secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 28,
                height: 28,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: secondary,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showAddCustomerDialog(customer: customer);
                    } else if (value == 'delete') {
                      _confirmDelete(customer);
                    } else if (value == 'details') {
                      _showCustomerDetails(customer);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'details',
                      child: Text('View Details'),
                    ),
                    PopupMenuItem(value: 'edit', child: Text('Edit Customer')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Customer'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, thickness: 1, color: borderColor),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.call_outlined, size: 14, color: secondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  customer.phone,
                  style: const TextStyle(fontSize: 12, color: secondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  customer.location,
                  style: const TextStyle(fontSize: 12, color: secondary),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _balanceLabel(customer),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _balanceColor(customer.status),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _balanceLabel(Customer customer) {
    switch (customer.status) {
      case AccountStatus.owes:
        return 'Owes: ${_money(customer.balance)}';
      case AccountStatus.advance:
        return 'Advance: ${_money(customer.balance)}';
      case AccountStatus.settled:
        return 'Settled';
    }
  }

  Color _balanceColor(AccountStatus status) {
    switch (status) {
      case AccountStatus.owes:
        return const Color(0xFFFF303A);
      case AccountStatus.advance:
        return const Color(0xFF00B982);
      case AccountStatus.settled:
        return secondary;
    }
  }

  String _money(double amount) {
    final whole = amount.round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(whole[i]);
    }

    return '₹${buffer.toString()}';
  }

  // ADD / EDIT CUSTOMER

  void _showAddCustomerDialog({Customer? customer}) {
    final isEditing = customer != null;

    final nameController = TextEditingController(text: customer?.name ?? '');
    final phoneController = TextEditingController(text: customer?.phone ?? '');
    final locationController = TextEditingController(
      text: customer?.location ?? '',
    );
    final balanceController = TextEditingController(
      text: customer == null || customer.balance == 0
          ? ''
          : customer.balance.toStringAsFixed(0),
    );

    String type = customer?.type ?? 'Retail';
    AccountStatus status = customer?.status ?? AccountStatus.settled;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                isEditing ? 'Edit Customer' : 'Add New Customer',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dialogField(nameController, 'Customer Name *'),
                    const SizedBox(height: 12),
                    _dialogField(
                      phoneController,
                      'Phone Number *',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _dialogField(locationController, 'City / Location'),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: _dialogDecoration('Customer Type'),
                      items: const [
                        DropdownMenuItem(
                          value: 'Retail',
                          child: Text('Retail'),
                        ),
                        DropdownMenuItem(
                          value: 'Wholesale',
                          child: Text('Wholesale'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => type = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    _dialogField(
                      balanceController,
                      'Balance Amount (₹)',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AccountStatus>(
                      initialValue: status,
                      decoration: _dialogDecoration('Account Status'),
                      items: const [
                        DropdownMenuItem(
                          value: AccountStatus.owes,
                          child: Text('Owes'),
                        ),
                        DropdownMenuItem(
                          value: AccountStatus.advance,
                          child: Text('Advance'),
                        ),
                        DropdownMenuItem(
                          value: AccountStatus.settled,
                          child: Text('Settled'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => status = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: secondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final phone = phoneController.text.trim();
                    final location = locationController.text.trim();
                    final balanceText = balanceController.text.trim();
                    final balance = balanceText.isEmpty
                        ? 0.0
                        : double.tryParse(balanceText);

                    if (name.isEmpty ||
                        phone.isEmpty ||
                        balance == null ||
                        balance < 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Enter a name, phone number, and valid balance.',
                          ),
                        ),
                      );
                      return;
                    }

                    setState(() {
                      if (isEditing) {
                        final index = customers.indexOf(customer);
                        if (index != -1) {
                          customers[index] = Customer(
                            name: name,
                            type: type,
                            phone: phone,
                            location: location,
                            balance: balance,
                            status: status,
                          );
                        }
                      } else {
                        customers.add(
                          Customer(
                            name: name,
                            type: type,
                            phone: phone,
                            location: location,
                            balance: balance,
                            status: status,
                          ),
                        );
                      }
                    });

                    Navigator.pop(dialogContext);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(isEditing ? 'Save Changes' : 'Add Customer'),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      nameController.dispose();
      phoneController.dispose();
      locationController.dispose();
      balanceController.dispose();
    });
  }

  InputDecoration _dialogDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13),
      filled: true,
      fillColor: pageColor,
      contentPadding: const EdgeInsets.all(13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderColor),
      ),
    );
  }

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _dialogDecoration(label),
    );
  }

  // CUSTOMER DETAILS

  void _showCustomerDetails(Customer customer) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(customer.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${customer.type}'),
            const SizedBox(height: 8),
            Text('Phone: ${customer.phone}'),
            const SizedBox(height: 8),
            Text('Location: ${customer.location}'),
            const SizedBox(height: 8),
            Text('Account: ${_balanceLabel(customer)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // DELETE CUSTOMER

  void _confirmDelete(Customer customer) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Customer'),
        content: Text('Delete ${customer.name} from the directory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() => customers.remove(customer));
              Navigator.pop(dialogContext);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFFF303A)),
            ),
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
          // Connect to the shared navigation in main.dart.
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: secondary),
            const SizedBox(height: 5),
            Text(label, style: const TextStyle(fontSize: 10, color: secondary)),
          ],
        ),
      ),
    );
  }
}

// CUSTOMER MODEL

enum AccountStatus { owes, advance, settled }

class Customer {
  final String name;
  final String type;
  final String phone;
  final String location;
  final double balance;
  final AccountStatus status;

  const Customer({
    required this.name,
    required this.type,
    required this.phone,
    required this.location,
    required this.balance,
    required this.status,
  });
}
