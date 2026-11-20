
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/product_service.dart';
import '../../services/listing_ai_service.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() =>
      _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);
  static const Color textColor = Color(0xFF202124);
  static const Color borderColor = Color(0xFFEEEEF4);

  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  final picker = ImagePicker();

  String category = 'Books';
  String condition = 'Good';

  File? imageFile;

  final String imgbbApiKey =
      '6365eb158e42f9b5b2189a5c9e3b4420';

  bool isLoading = false;
  bool isAiLoading = false;

  @override
  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  // PICK PRODUCT IMAGE
  Future<void> pickImage() async {
    try {
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked != null && mounted) {
        setState(() {
          imageFile = File(picked.path);
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select image: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // UPLOAD IMAGE TO IMGBB
  Future<String> uploadImage(File file) async {
    final url = Uri.parse(
      'https://api.imgbb.com/1/upload?key=$imgbbApiKey',
    );

    final request = http.MultipartRequest('POST', url);

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        file.path,
      ),
    );

    final response = await request.send();
    final resBody = await response.stream.bytesToString();
    final data = json.decode(resBody);

    if (response.statusCode == 200 &&
        data['success'] == true) {
      return data['data']['url'].toString();
    }

    throw Exception('Image upload failed. Please try again.');
  }

  Future<void> generateListingWithAI() async {
    if (isAiLoading || isLoading) return;

    if (imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload a product photo first.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      isAiLoading = true;
    });

    try {
      final result = await ListingAiService().generateListing(imageFile!);

      if (!mounted) return;

      const validCategories = [
        'Books',
        'Electronics',
        'Fashion',
        'Sports',
        'Furniture',
        'Bikes',
        'Clothes',
      ];

      const validConditions = [
        'New',
        'Like New',
        'Good',
        'Used',
      ];

      final suggestedName = result['name']?.toString() ?? '';
      final suggestedDescription =
          result['description']?.toString() ?? '';

      final suggestedCategory =
          result['category']?.toString() ?? '';

      final suggestedCondition =
          result['condition']?.toString() ?? '';

      final rawPrice = result['estimated_price'];

      final suggestedPrice = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '');

      setState(() {
        if (suggestedName.trim().isNotEmpty) {
          nameCtrl.text = suggestedName.trim();
        }

        if (suggestedDescription.trim().isNotEmpty) {
          descCtrl.text = suggestedDescription.trim();
        }

        if (validCategories.contains(suggestedCategory)) {
          category = suggestedCategory;
        }

        if (validConditions.contains(suggestedCondition)) {
          condition = suggestedCondition;
        }

        if (suggestedPrice != null && suggestedPrice > 0) {
          priceCtrl.text = suggestedPrice.toStringAsFixed(2);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('AI listing suggestions generated successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to generate listing: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isAiLoading = false;
        });
      }
    }
  }

  // SUBMIT PRODUCT
  Future<void> submitProduct() async {
    if (isLoading) return;

    if (FirebaseAuth.instance.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in before posting a listing.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (nameCtrl.text.trim().isEmpty ||
        priceCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the product name and price.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final price = double.tryParse(
      priceCtrl.text.trim().replaceAll(',', ''),
    );

    if (price == null || price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid price.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      String imageUrl = '';

      if (imageFile != null) {
        imageUrl = await uploadImage(imageFile!);
      }

      await ProductService().addProduct(
        name: nameCtrl.text.trim(),
        price: priceCtrl.text.trim(),
        category: category,
        condition: condition,
        description: descCtrl.text.trim(),
        imageUrl: imageUrl,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing submitted successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to post listing: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // SECTION TITLE
  Widget sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  // TEXT INPUT
  Widget buildInput({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        const SizedBox(height: 9),
        TextField(
          controller: controller,
          enabled: !isLoading && !isAiLoading,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: const TextStyle(
            fontSize: 14,
            color: textColor,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
            prefixIcon: Padding(
              padding: EdgeInsets.only(
                bottom: maxLines > 1 ? 35 : 0,
              ),
              child: Icon(
                icon,
                size: 20,
                color: primaryColor,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 48,
            ),
            filled: true,
            fillColor: const Color(0xFFFAFAFD),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: borderColor,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: borderColor,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: primaryColor,
                width: 1.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: borderColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // DROPDOWN INPUT
  Widget buildDropdown({
    required String label,
    required IconData icon,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        const SizedBox(height: 9),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            prefixIcon: Icon(
              icon,
              size: 20,
              color: primaryColor,
            ),
            filled: true,
            fillColor: const Color(0xFFFAFAFD),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: borderColor,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: borderColor,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: primaryColor,
                width: 1.5,
              ),
            ),
          ),
          items: options.map((option) {
            return DropdownMenuItem<String>(
              value: option,
              child: Text(
                option,
                style: const TextStyle(fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: (isLoading || isAiLoading) ? null : onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Create Listing',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: textColor,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // INTRODUCTION
                  const Text(
                    'Sell your preloved items',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Give your items a second life with the UniThrift community.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Colors.grey.shade600,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // PRODUCT IMAGE
                  sectionTitle(
                    'Product Photo',
                    'Add a clear photo so students can see your item.',
                  ),

                  const SizedBox(height: 14),

                  GestureDetector(
                    onTap: (isLoading || isAiLoading) ? null : pickImage,
                    child: Container(
                      width: double.infinity,
                      height: 220,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEEDFF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFDDDAFF),
                        ),
                        image: imageFile != null
                            ? DecorationImage(
                          image: FileImage(imageFile!),
                          fit: BoxFit.cover,
                        )
                            : null,
                      ),
                      child: imageFile == null
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                              BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 27,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Upload Product Photo',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap to choose from your gallery',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'A clear photo helps your listing stand out',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      )
                          : Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.edit_outlined,
                              color: primaryColor,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 26),

                  const SizedBox(height: 14),

// AI LISTING GENERATOR
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: (isLoading || isAiLoading)
                          ? null
                          : generateListingWithAI,
                      icon: isAiLoading
                          ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: primaryColor,
                        ),
                      )
                          : const Icon(Icons.auto_awesome),
                      label: Text(
                        isAiLoading
                            ? 'Analysing Product Photo...'
                            : 'Generate Listing with AI',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: const BorderSide(
                          color: primaryColor,
                          width: 1.3,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Center(
                    child: Text(
                      'AI suggestions can be edited before posting.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 26),

                  // PRODUCT DETAILS
                  sectionTitle(
                    'Product Details',
                    'Tell buyers about the item you are selling.',
                  ),

                  const SizedBox(height: 15),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildInput(
                          label: 'Product Name *',
                          hint: 'e.g. Scientific Calculator',
                          icon: Icons.inventory_2_outlined,
                          controller: nameCtrl,
                        ),

                        const SizedBox(height: 18),

                        buildInput(
                          label: 'Price (RM) *',
                          hint: 'e.g. 25.00',
                          icon: Icons.payments_outlined,
                          controller: priceCtrl,
                          keyboardType:
                          const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),

                        const SizedBox(height: 18),

                        buildDropdown(
                          label: 'Category',
                          icon: Icons.category_outlined,
                          value: category,
                          options: const [
                            'Books',
                            'Electronics',
                            'Fashion',
                            'Sports',
                            'Furniture',
                            'Bikes',
                            'Clothes',
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              category = value;
                            });
                          },
                        ),

                        const SizedBox(height: 18),

                        buildDropdown(
                          label: 'Item Condition',
                          icon: Icons.verified_outlined,
                          value: condition,
                          options: const [
                            'New',
                            'Like New',
                            'Good',
                            'Used',
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              condition = value;
                            });
                          },
                        ),

                        const SizedBox(height: 18),

                        buildInput(
                          label: 'Description',
                          hint:
                          'Describe the item, its condition and other details...',
                          icon: Icons.notes_outlined,
                          controller: descCtrl,
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // INFORMATION NOTE
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEDFF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: primaryColor,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Please provide accurate product information. Your listing may require admin approval before it appears on the marketplace.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // FIXED POST LISTING BUTTON
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              14 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                top: BorderSide(color: borderColor),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: (isLoading || isAiLoading) ? null : submitProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  primaryColor.withValues(alpha: 0.6),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: isLoading
                    ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Posting Listing...',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                )
                    : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline, size: 21),
                    SizedBox(width: 9),
                    Text(
                      'Post Listing',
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
        ],
      ),
    );
  }
}
