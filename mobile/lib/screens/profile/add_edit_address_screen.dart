
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class AddEditAddressScreen extends StatefulWidget {
  final String? addressId;
  final Map<String, dynamic>? address;

  const AddEditAddressScreen({
    super.key,
    this.addressId,
    this.address,
  });

  @override
  State<AddEditAddressScreen> createState() =>
      _AddEditAddressScreenState();
}

class _AddEditAddressScreenState
    extends State<AddEditAddressScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _addressController =
  TextEditingController();
  final TextEditingController _postcodeController =
  TextEditingController();
  final TextEditingController _cityController =
  TextEditingController();
  final TextEditingController _stateController =
  TextEditingController();

  bool _isDefault = false;
  bool _isSaving = false;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  DatabaseReference get addressesRef =>
      FirebaseDatabase.instance.ref('users/$uid/addresses');

  bool get _isEditing => widget.addressId != null;

  @override
  void initState() {
    super.initState();

    final address = widget.address;

    if (address != null) {
      _addressController.text =
          (address['address_line'] ?? '').toString();
      _postcodeController.text =
          (address['postcode'] ?? '').toString();
      _cityController.text =
          (address['city'] ?? '').toString();
      _stateController.text =
          (address['state'] ?? '').toString();
      _isDefault = address['is_default'] == true;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _postcodeController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    super.dispose();
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    return null;
  }

  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in first.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final snapshot = await addressesRef.get();

      final addressId =
          widget.addressId ?? addressesRef.push().key;

      if (addressId == null) {
        throw Exception('Unable to generate address ID.');
      }

      final isFirstAddress =
          !snapshot.exists || snapshot.children.isEmpty;

      final shouldBeDefault = _isDefault || isFirstAddress;

      final updates = <String, dynamic>{};

      // Make sure only one address is the default.
      if (shouldBeDefault) {
        for (final child in snapshot.children) {
          if (child.key != null && child.key != addressId) {
            updates['${child.key}/is_default'] = false;
          }
        }
      }

      updates[addressId] = {
        'address_line': _addressController.text.trim(),
        'postcode': _postcodeController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'is_default': shouldBeDefault,
        'updated_at': ServerValue.timestamp,
      };

      await addressesRef.update(updates);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save address: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(
        icon,
        color: primaryColor,
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: primaryColor,
          width: 1.5,
        ),
      ),
      errorMaxLines: 2,
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? hint,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator ?? _requiredValidator,
        decoration: _decoration(
          label: label,
          icon: icon,
          hint: hint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Address' : 'Add New Address',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: backgroundColor,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    color: primaryColor,
                    size: 28,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delivery Address',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Enter the address where you want to '
                              'receive your order.',
                          style: TextStyle(
                            color: Colors.black54,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildField(
              controller: _addressController,
              label: 'Full Address',
              icon: Icons.home_outlined,
              hint: 'House, building, street or room number',
              maxLines: 3,
            ),
            _buildField(
              controller: _postcodeController,
              label: 'Postcode',
              icon: Icons.markunread_mailbox_outlined,
              keyboardType: TextInputType.number,
              hint: 'e.g. 50480',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Postcode is required';
                }

                if (!RegExp(r'^\d{5}$').hasMatch(value.trim())) {
                  return 'Enter a valid 5-digit postcode';
                }

                return null;
              },
            ),
            _buildField(
              controller: _cityController,
              label: 'City',
              icon: Icons.location_city_outlined,
              hint: 'e.g. Kuala Lumpur',
            ),
            _buildField(
              controller: _stateController,
              label: 'State',
              icon: Icons.map_outlined,
              hint: 'e.g. Wilayah Persekutuan',
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.grey.shade200,
                ),
              ),
              child: CheckboxListTile(
                value: _isDefault,
                onChanged: (value) {
                  setState(() {
                    _isDefault = value ?? false;
                  });
                },
                activeColor: primaryColor,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Set as default address',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Use this as your preferred address.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveAddress,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade400,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : Text(
                  _isEditing
                      ? 'Save Changes'
                      : 'Save Address',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
