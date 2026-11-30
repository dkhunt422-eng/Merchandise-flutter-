import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/network/api_exception.dart';
import 'settings_models.dart';
import 'settings_repository.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  BusinessProfile? _profile;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await context
          .read<SettingsRepository>()
          .businessProfile();
      if (mounted) {
        setState(() {
          _profile = profile;
          _loading = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _edit() async {
    final updated = await showDialog<BusinessProfile>(
      context: context,
      builder: (_) => _BusinessProfileDialog(profile: _profile!),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Business profile saved.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user!;
    if (!user.can('settings.view') && !user.can('settings.manage')) {
      return const Scaffold(
        body: Center(
          child: Text('You do not have permission to view settings.'),
        ),
      );
    }
    final profile = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Business profile')),
      body: _loading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && profile == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.surface,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0xFFF1F2F5),
                              child: Icon(Icons.business_outlined),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                profile?.businessName ??
                                    'Raj Silver Industries',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (user.can('settings.manage'))
                              IconButton(
                                tooltip: 'Edit profile',
                                onPressed: profile == null ? null : _edit,
                                icon: Icon(Icons.edit_outlined),
                              ),
                          ],
                        ),
                        Divider(height: 28),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _error!,
                              style: TextStyle(color: Color(0xFFE64755)),
                            ),
                          ),
                        if (_loading && profile != null)
                          const LinearProgressIndicator(),
                        if (profile != null) ...[
                          _detail('Legal name', profile.legalName),
                          _detail('Email', profile.email),
                          _detail('Phone', profile.phone),
                          _detail('Tax ID', profile.taxId),
                          _detail('Address', profile.address),
                          _detail(
                            'City / state',
                            [profile.city, profile.state]
                                .whereType<String>()
                                .where((value) => value.isNotEmpty)
                                .join(', '),
                          ),
                          _detail('Postal code', profile.postalCode),
                          _detail('Country', profile.country),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'These details are stored for business identification and future invoice and report headers.',
                  style: TextStyle(color: appMuted),
                ),
              ],
            ),
    );
  }

  Widget _detail(String title, String? value) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: appMuted, fontSize: 12)),
          const SizedBox(height: 3),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _BusinessProfileDialog extends StatefulWidget {
  const _BusinessProfileDialog({required this.profile});

  final BusinessProfile profile;

  @override
  State<_BusinessProfileDialog> createState() => _BusinessProfileDialogState();
}

class _BusinessProfileDialogState extends State<_BusinessProfileDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _businessName;
  late final TextEditingController _legalName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _taxId;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _postalCode;
  late final TextEditingController _country;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _businessName = TextEditingController(text: widget.profile.businessName);
    _legalName = TextEditingController(text: widget.profile.legalName ?? '');
    _email = TextEditingController(text: widget.profile.email ?? '');
    _phone = TextEditingController(text: widget.profile.phone ?? '');
    _taxId = TextEditingController(text: widget.profile.taxId ?? '');
    _address = TextEditingController(text: widget.profile.address ?? '');
    _city = TextEditingController(text: widget.profile.city ?? '');
    _state = TextEditingController(text: widget.profile.state ?? '');
    _postalCode = TextEditingController(text: widget.profile.postalCode ?? '');
    _country = TextEditingController(text: widget.profile.country ?? '');
  }

  @override
  void dispose() {
    for (final controller in [
      _businessName,
      _legalName,
      _email,
      _phone,
      _taxId,
      _address,
      _city,
      _state,
      _postalCode,
      _country,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit business profile'),
    content: SizedBox(
      width: 520,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_businessName, 'Business name', required: true),
              _field(_legalName, 'Legal name'),
              _field(_email, 'Business email', email: true),
              _field(_phone, 'Phone'),
              _field(_taxId, 'Tax ID / GSTIN'),
              _field(_address, 'Address', maxLines: 3),
              _field(_city, 'City'),
              _field(_state, 'State / region'),
              _field(_postalCode, 'Postal code'),
              _field(_country, 'Country'),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Color(0xFFE64755)),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton.icon(
        onPressed: _saving ? null : _save,
        icon: _saving
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(Icons.save_outlined),
        label: Text(_saving ? 'Saving...' : 'Save profile'),
      ),
    ],
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool email = false,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return 'This field is required.';
        if (email && text.isNotEmpty && !text.contains('@')) {
          return 'Enter a valid email address.';
        }
        return null;
      },
    ),
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final profile = BusinessProfile(
      businessName: _businessName.text.trim(),
      legalName: _legalName.text,
      email: _email.text,
      phone: _phone.text,
      taxId: _taxId.text,
      address: _address.text,
      city: _city.text,
      state: _state.text,
      postalCode: _postalCode.text,
      country: _country.text,
    );
    try {
      final updated = await context
          .read<SettingsRepository>()
          .updateBusinessProfile(profile.toPayload());
      if (mounted) Navigator.pop(context, updated);
    } on ApiException catch (error) {
      if (mounted) {
        final fieldMessages = error.fieldErrors.values
            .expand((messages) => messages)
            .join('\n');
        setState(
          () => _error = fieldMessages.isEmpty ? error.message : fieldMessages,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
