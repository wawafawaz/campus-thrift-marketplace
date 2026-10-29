
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;

const Color editPrimaryColor = Color(0xFF4F46E5);
const Color editBackgroundColor = Color(0xFFF8F9FB);

class EditListingScreen extends StatefulWidget {
  final String productKey;
  final Map data;

  const EditListingScreen({
    super.key,
    required this.productKey,
    required this.data,
  });

  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends State<EditListingScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nameCtrl;
  late final TextEditingController priceCtrl;
  late final TextEditingController descCtrl;

  final ImagePicker picker = ImagePicker();
  final DatabaseReference db =
  FirebaseDatabase.instance.ref('products');

  final List<String> categories = [
    'Books',
    'Electronics',
    'Fashion',
    'Sports',
    'Furniture',
    'Bikes',
    'Clothes',
  ];

  final List<String> conditions = [
    'New',
    'Like New',
    'Good',
    'Used',
  ];

  late String category;
  late String condition;

  File? imageFile;
  bool isSaving = false;

  // Replace this with the SAME ImgBB API key used in Create Listing.
  static const String imgbbApiKey = 'YOUR_IMGBB_API_KEY';

  String get existingImageUrl {
    return (widget.data['imageUrl'] ??
        widget.data['image'] ??
        '')
        .toString();
  }

  @override
  void initState() {
    super.initState();

    nameCtrl = TextEditingController(
      text: (widget.data['name'] ?? '').toString(),
    );

    priceCtrl = TextEditingController(
      text: (widget.data['price'] ?? '').toString(),
    );

    descCtrl = TextEditingController(
      text: (widget.data['description'] ?? '').toString(),
    );

    final savedCategory =
    (widget.data['category'] ?? 'Clothes').toString();

    final savedCondition =
    (widget.data['condition'] ?? 'Good').toString();

    // Keep the original value available for existing listings.
    if (!categories.contains(savedCategory)) {
      categories.add(savedCategory);
    }

    if (!conditions.contains(savedCondition)) {
      conditions.add(savedCondition);
    }

    category = savedCategory;
    condition = savedCondition;
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    try {
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (picked != null && mounted) {
        setState(() {
          imageFile = File(picked.path);
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select image. Please try again.'),
        ),
      );
    }
  }

  Future<String> uploadImage(File file) async {
    if (imgbbApiKey == 'YOUR_IMGBB_API_KEY') {
      throw Exception(
        'Please add your ImgBB API key from Create Listing.',
      );
    }

    final bytes = await file.readAsBytes();

    final response = await http.post(
      Uri.parse('https://api.imgbb.com/1/upload'),
      body: {
        'key': imgbbApiKey,
        'image': base64Encode(bytes),
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Image upload failed. Please try again.');
    }

    final result = jsonDecode(response.body);

    if (result['success'] != true ||
        result['data']?['url'] == null) {
      throw Exception('ImgBB could not upload this image.');
    }

    return result['data']['url'].toString();
  }

  Future<void> updateProduct() async {
    if (isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isSaving = true;
    });

    try {
      String imageUrl = existingImageUrl;

      if (imageFile != null) {
        imageUrl = await uploadImage(imageFile!);
      }

      final double price = double.parse(
        priceCtrl.text.trim(),
      );

      await db.child(widget.productKey).update({
        'name': nameCtrl.text.trim(),
        'price': price,
        'description': descCtrl.text.trim(),
        'category': category,
        'condition': condition,

        // Keep both fields compatible with existing app screens.
        'imageUrl': imageUrl,
        'image': imageUrl,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to update listing: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(
        icon,
        color: editPrimaryColor,
        size: 21,
      ),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE5E7EB),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE5E7EB),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: editPrimaryColor,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: isSaving ? null : pickImage,
      child: Container(
        width: double.infinity,
        height: 220,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF0FF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: editPrimaryColor.withValues(alpha: 0.25),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageFile != null)
              Image.file(
                imageFile!,
                fit: BoxFit.cover,
              )
            else if (existingImageUrl.isNotEmpty)
              Image.network(
                existingImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _imagePlaceholder();
                },
              )
            else
              _imagePlaceholder(),

            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: editPrimaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.white,
                      size: 17,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Change Photo',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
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

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFEEF0FF),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_a_photo_outlined,
            size: 43,
            color: editPrimaryColor,
          ),
          SizedBox(height: 12),
          Text(
            'Tap to select a product photo',
            style: TextStyle(
              color: editPrimaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Choose a clear image of your item',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFEAECF0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: editBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Edit Listing',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 120),
          children: [
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: editPrimaryColor.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.edit_note,
                    color: editPrimaryColor,
                    size: 35,
                  ),
                  SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Update your listing',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Make changes to your product details below.',
                          style: TextStyle(
                            fontSize: 12,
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

            const SizedBox(height: 22),

            _buildFormCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(
                    'Product Photo',
                    'Update the image of your preloved item.',
                  ),
                  const SizedBox(height: 16),
                  _buildImagePicker(),
                ],
              ),
            ),

            const SizedBox(height: 18),

            _buildFormCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(
                    'Product Details',
                    'Keep your listing information accurate.',
                  ),
                  const SizedBox(height: 22),

                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _inputDecoration(
                      label: 'Product Name',
                      icon: Icons.shopping_bag_outlined,
                      hint: 'Enter product name',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the product name.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  TextFormField(
                    controller: priceCtrl,
                    keyboardType:
                    const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    decoration: _inputDecoration(
                      label: 'Price (RM)',
                      icon: Icons.payments_outlined,
                      hint: '0.00',
                    ),
                    validator: (value) {
                      final price = double.tryParse(
                        value?.trim() ?? '',
                      );

                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the price.';
                      }

                      if (price == null || !price.isFinite) {
                        return 'Please enter a valid price.';
                      }

                      if (price < 0) {
                        return 'Price cannot be negative.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  DropdownButtonFormField<String>(
                    value: category,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      label: 'Category',
                      icon: Icons.category_outlined,
                    ),
                    items: categories.map((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: isSaving
                        ? null
                        : (value) {
                      if (value != null) {
                        setState(() {
                          category = value;
                        });
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a category.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  DropdownButtonFormField<String>(
                    value: condition,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      label: 'Item Condition',
                      icon: Icons.verified_outlined,
                    ),
                    items: conditions.map((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: isSaving
                        ? null
                        : (value) {
                      if (value != null) {
                        setState(() {
                          condition = value;
                        });
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select the item condition.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  TextFormField(
                    controller: descCtrl,
                    maxLines: 4,
                    minLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _inputDecoration(
                      label: 'Description',
                      icon: Icons.description_outlined,
                      hint: 'Describe your item...',
                    ).copyWith(
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Check your product details and price before saving your changes.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: isSaving ? null : updateProduct,
              style: ElevatedButton.styleFrom(
                backgroundColor: editPrimaryColor,
                disabledBackgroundColor:
                editPrimaryColor.withValues(alpha: 0.55),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: isSaving
                  ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text('Saving Changes...'),
                ],
              )
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.save_outlined, size: 20),
                  SizedBox(width: 9),
                  Text(
                    'Save Changes',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
