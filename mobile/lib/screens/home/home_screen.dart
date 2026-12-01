import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../services/product_service.dart';
import '../../services/chat_service.dart';
import '../product/cart_screen.dart';
import '../profile/chat_list_screen.dart';
import '../profile/notification_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedCondition;
  String _sortBy = 'Default';
  double? _minPrice;
  double? _maxPrice;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _getPrice(dynamic value) {
    return double.tryParse(
      value.toString().replaceAll(',', ''),
    ) ??
        0.0;
  }

  List<Map<String, dynamic>> _filterProducts(
      List<Map<String, dynamic>> products,
      ) {
    List<Map<String, dynamic>> filtered = products.where((item) {
      final name = (item['name'] ?? '').toString().toLowerCase();
      final category = (item['category'] ?? 'Other').toString();
      final condition = (item['condition'] ?? '').toString();
      final price = _getPrice(item['price']);

      // Search by product name
      if (_searchQuery.isNotEmpty &&
          !name.contains(_searchQuery.toLowerCase())) {
        return false;
      }

      // Category filter
      if (_selectedCategory != null &&
          category != _selectedCategory) {
        return false;
      }

      // Condition filter
      if (_selectedCondition != null &&
          condition != _selectedCondition) {
        return false;
      }

      // Minimum price filter
      if (_minPrice != null && price < _minPrice!) {
        return false;
      }

      // Maximum price filter
      if (_maxPrice != null && price > _maxPrice!) {
        return false;
      }

      return true;
    }).toList();

    // Sorting
    if (_sortBy == 'Low to High') {
      filtered.sort(
            (a, b) => _getPrice(a['price']).compareTo(
          _getPrice(b['price']),
        ),
      );
    } else if (_sortBy == 'High to Low') {
      filtered.sort(
            (a, b) => _getPrice(b['price']).compareTo(
          _getPrice(a['price']),
        ),
      );
    }

    return filtered;
  }

  int get _activeFilterCount {
    int count = 0;

    if (_selectedCategory != null) count++;
    if (_selectedCondition != null) count++;
    if (_minPrice != null) count++;
    if (_maxPrice != null) count++;
    if (_sortBy != 'Default') count++;

    return count;
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedCondition = null;
      _sortBy = 'Default';
      _minPrice = null;
      _maxPrice = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Future<void> _showFilterSheet(
      List<String> categories,
      List<String> conditions,
      ) async {
    String? tempCategory = _selectedCategory;
    String? tempCondition = _selectedCondition;
    String tempSort = _sortBy;

    final minController = TextEditingController(
      text: _minPrice?.toString() ?? '',
    );

    final maxController = TextEditingController(
      text: _maxPrice?.toString() ?? '',
    );

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                22,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter & Sort',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF202124),
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Category',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      value: tempCategory ?? '',
                      isExpanded: true,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All Categories'),
                        ),
                        ...categories.map(
                              (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setSheetState(() {
                          tempCategory =
                          value == null || value.isEmpty
                              ? null
                              : value;
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Condition',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      value: tempCondition ?? '',
                      isExpanded: true,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All Conditions'),
                        ),
                        ...conditions.map(
                              (condition) => DropdownMenuItem(
                            value: condition,
                            child: Text(condition),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setSheetState(() {
                          tempCondition =
                          value == null || value.isEmpty
                              ? null
                              : value;
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Price Range (RM)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minController,
                            keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Minimum',
                              prefixText: 'RM ',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: maxController,
                            keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Maximum',
                              prefixText: 'RM ',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Sort By Price',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      value: tempSort,
                      isExpanded: true,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Default',
                          child: Text('Default'),
                        ),
                        DropdownMenuItem(
                          value: 'Low to High',
                          child: Text('Price: Low to High'),
                        ),
                        DropdownMenuItem(
                          value: 'High to Low',
                          child: Text('Price: High to Low'),
                        ),
                      ],
                      onChanged: (value) {
                        setSheetState(() {
                          tempSort = value ?? 'Default';
                        });
                      },
                    ),

                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(sheetContext, {
                                'category': null,
                                'condition': null,
                                'sort': 'Default',
                                'min': null,
                                'max': null,
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              padding:
                              const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final minText =
                              minController.text.trim();
                              final maxText =
                              maxController.text.trim();

                              final min = minText.isEmpty
                                  ? null
                                  : double.tryParse(minText);

                              final max = maxText.isEmpty
                                  ? null
                                  : double.tryParse(maxText);

                              if ((minText.isNotEmpty &&
                                  min == null) ||
                                  (maxText.isNotEmpty &&
                                      max == null)) {
                                ScaffoldMessenger.of(
                                  sheetContext,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please enter a valid price.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (min != null &&
                                  max != null &&
                                  min > max) {
                                ScaffoldMessenger.of(
                                  sheetContext,
                                ).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Minimum price cannot exceed maximum price.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.pop(sheetContext, {
                                'category': tempCategory,
                                'condition': tempCondition,
                                'sort': tempSort,
                                'min': min,
                                'max': max,
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              HomeScreen.primaryColor,
                              foregroundColor: Colors.white,
                              padding:
                              const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Apply Filters',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    minController.dispose();
    maxController.dispose();

    if (!mounted || result == null) return;

    setState(() {
      _selectedCategory = result['category'] as String?;
      _selectedCondition = result['condition'] as String?;
      _sortBy = result['sort'] as String;
      _minPrice = result['min'] as double?;
      _maxPrice = result['max'] as double?;
    });
  }

  // NOTIFICATION BUTTON
  Widget _buildNotificationButton(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance
          .ref('notifications/${user.uid}')
          .onValue,
      builder: (context, snapshot) {
        int unreadCount = 0;
        final raw = snapshot.data?.snapshot.value;

        if (raw is Map) {
          for (final value in raw.values) {
            if (value is Map && value['read'] != true) {
              unreadCount++;
            }
          }
        }

        return IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationScreen(),
              ),
            );
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF202124),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -7,
                  top: -7,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeScreen.backgroundColor,

      // HEADER
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: HomeScreen.primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'UniThrift',
              style: TextStyle(
                color: Color(0xFF202124),
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          _buildNotificationButton(context),
          IconButton(
            tooltip: 'My Cart',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CartScreen(),
                ),
              );
            },
            icon: const Icon(
              Icons.shopping_cart_outlined,
              color: Color(0xFF202124),
            ),
          ),
          IconButton(
            tooltip: 'My Profile',
            onPressed: () {
              Navigator.pushNamed(context, '/profile');
            },
            icon: const Icon(
              Icons.account_circle_outlined,
              color: Color(0xFF202124),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      // HOME CONTENT
      body: StreamBuilder(
        stream: ProductService().getProducts().onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Something went wrong',
              subtitle:
              'Please check your connection and try again.',
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: HomeScreen.primaryColor,
              ),
            );
          }

          final raw = snapshot.data?.snapshot.value;
          final List<Map<String, dynamic>> products = [];

          if (raw is Map) {
            for (final entry in raw.entries) {
              if (entry.value is! Map) continue;

              final item = Map<String, dynamic>.from(
                entry.value as Map,
              );

              final status = (item['status'] ?? '').toString();
              final reservedByUid =
              (item['reserved_by_uid'] ?? '').toString();

              if (status == 'Approved' &&
                  reservedByUid.isEmpty) {
                item['id'] = entry.key.toString();
                products.add(item);
              }
            }
          }

          // Get available categories and conditions dynamically
          final categories = products
              .map(
                (item) =>
                (item['category'] ?? 'Other').toString(),
          )
              .where((value) => value.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          final conditions = products
              .map(
                (item) =>
                (item['condition'] ?? '').toString(),
          )
              .where((value) => value.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

          final filteredProducts = _filterProducts(products);

          return CustomScrollView(
            slivers: [
              // WELCOME BANNER
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    20,
                    16,
                    0,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF4F46E5),
                          Color(0xFF7770F2),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -8,
                          bottom: -12,
                          child: Icon(
                            Icons.shopping_bag_outlined,
                            size: 105,
                            color: Colors.white.withValues(
                              alpha: 0.13,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding:
                              const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: 0.18,
                                ),
                                borderRadius:
                                BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'YOUR CAMPUS MARKETPLACE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Give pre-loved\nitems a new home.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                height: 1.2,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Discover great finds from your campus community.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  '/createListing',
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor:
                                HomeScreen.primaryColor,
                                side: BorderSide.none,
                                padding:
                                const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Sell an Item',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // SEARCH BAR
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    24,
                    16,
                    0,
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.grey,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                        icon: const Icon(Icons.close),
                      )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding:
                      const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Colors.grey.shade200,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: HomeScreen.primaryColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // FILTER BUTTON
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _showFilterSheet(
                              categories,
                              conditions,
                            );
                          },
                          icon: const Icon(
                            Icons.tune,
                            size: 18,
                          ),
                          label: Text(
                            _activeFilterCount > 0
                                ? 'Filter ($_activeFilterCount)'
                                : 'Filter & Sort',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                            HomeScreen.primaryColor,
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.grey.shade200,
                            ),
                            padding:
                            const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      if (_activeFilterCount > 0 ||
                          _searchQuery.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        TextButton(
                          onPressed: _clearFilters,
                          child: const Text(
                            'Clear All',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // SECTION TITLE
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    26,
                    16,
                    14,
                  ),
                  child: Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Explore Items',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF202124),
                        ),
                      ),
                      Text(
                        '${filteredProducts.length} items',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // EMPTY STATE OR PRODUCT GRID
              if (filteredProducts.isEmpty)
                SliverToBoxAdapter(
                  child: _buildMessage(
                    icon: Icons.search_off_outlined,
                    title: products.isEmpty
                        ? 'No items available yet'
                        : 'No matching items found',
                    subtitle: products.isEmpty
                        ? 'Check back later for new finds from your campus.'
                        : 'Try changing your search or filter options.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    100,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.61,
                    ),
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final item = filteredProducts[index];
                        return _buildProductCard(context, item);
                      },
                      childCount: filteredProducts.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),

      // CHAT AND SELL BUTTONS
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const ChatFabWithUnreadBadge(),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'sellFab',
            onPressed: () {
              Navigator.pushNamed(context, '/createListing');
            },
            backgroundColor: HomeScreen.primaryColor,
            foregroundColor: Colors.white,
            elevation: 4,
            icon: const Icon(Icons.add),
            label: const Text(
              'Sell',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation:
      FloatingActionButtonLocation.endFloat,
    );
  }

  // PRODUCT CARD
  Widget _buildProductCard(
      BuildContext context,
      Map<String, dynamic> item,
      ) {
    final imageUrl = (item['image'] ?? '').toString();
    final name = (item['name'] ?? 'Untitled Item').toString();
    final price = item['price'];
    final category = (item['category'] ?? 'Other').toString();
    final condition = (item['condition'] ?? '').toString();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/productDetails',
            arguments: item,
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PRODUCT IMAGE
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: const Color(0xFFF0F1F5),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (
                          context,
                          child,
                          loadingProgress,
                          ) {
                        if (loadingProgress == null) {
                          return child;
                        }

                        return const Center(
                          child: SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: HomeScreen.primaryColor,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (
                          context,
                          error,
                          stackTrace,
                          ) {
                        return const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 38,
                            color: Colors.grey,
                          ),
                        );
                      },
                    )
                        : const Center(
                      child: Icon(
                        Icons.image_outlined,
                        size: 38,
                        color: Colors.grey,
                      ),
                    ),
                  ),

                  // CATEGORY LABEL
                  Positioned(
                    top: 9,
                    left: 9,
                    child: Container(
                      constraints:
                      const BoxConstraints(maxWidth: 115),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.95,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF444444),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // PRODUCT INFORMATION
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  11,
                  10,
                  11,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF202124),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'RM ${_getPrice(price).toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: HomeScreen.primaryColor,
                      ),
                    ),
                    if (condition.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_outlined,
                            size: 13,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              condition,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // EMPTY STATE / ERROR MESSAGE
  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 30,
        vertical: 45,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 54,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF202124),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

// CHAT FLOATING BUTTON WITH TOTAL UNREAD MESSAGE BADGE

class ChatFabWithUnreadBadge extends StatefulWidget {
  const ChatFabWithUnreadBadge({super.key});

  @override
  State<ChatFabWithUnreadBadge> createState() =>
      _ChatFabWithUnreadBadgeState();
}

class _ChatFabWithUnreadBadgeState
    extends State<ChatFabWithUnreadBadge> {
  final ChatService _chatService = ChatService();

  StreamSubscription<DatabaseEvent>? _userChatsSubscription;

  final Map<String, StreamSubscription<DatabaseEvent>>
  _chatSubscriptions = {};

  final Map<String, Object?> _messagesByChat = {};
  final Map<String, Object?> _lastReadByChat = {};

  int _unreadCount = 0;
  String? _uid;

  bool _updatingSubscriptions = false;
  List<String>? _pendingChatIds;

  @override
  void initState() {
    super.initState();

    _uid = FirebaseAuth.instance.currentUser?.uid;

    if (_uid != null) {
      _listenToUserChats();
    }
  }

  // LISTEN TO USER CHATS
  void _listenToUserChats() {
    _userChatsSubscription =
        _chatService.streamUserChats(_uid!).listen(
              (event) {
            final raw = event.snapshot.value;
            final chatIds = <String>[];

            if (raw is Map) {
              for (final entry in raw.entries) {
                if (entry.value == true) {
                  chatIds.add(entry.key.toString());
                }
              }
            }

            _updateChatSubscriptions(chatIds);
          },
          onError: (error) {
            debugPrint('Chat FAB listener error: $error');
          },
        );
  }

  // UPDATE CHAT LISTENERS
  Future<void> _updateChatSubscriptions(
      List<String> chatIds,
      ) async {
    if (_updatingSubscriptions) {
      _pendingChatIds = chatIds;
      return;
    }

    _updatingSubscriptions = true;

    try {
      final wantedIds = chatIds.toSet();
      final existingIds = _chatSubscriptions.keys.toSet();

      // Remove listeners for chats no longer available.
      for (final chatId in existingIds.difference(wantedIds)) {
        await _chatSubscriptions
            .remove('${chatId}_messages')
            ?.cancel();

        await _chatSubscriptions
            .remove('${chatId}_lastRead')
            ?.cancel();

        _messagesByChat.remove(chatId);
        _lastReadByChat.remove(chatId);
      }

      if (!mounted || _uid == null) return;

      // Add listeners for new chats.
      for (final chatId in wantedIds) {
        if (_chatSubscriptions
            .containsKey('${chatId}_messages')) {
          continue;
        }

        // Listen to messages.
        _chatSubscriptions['${chatId}_messages'] =
            _chatService.streamMessages(chatId).listen(
                  (event) {
                _messagesByChat[chatId] =
                    event.snapshot.value;

                _updateUnreadCount();
              },
              onError: (error) {
                debugPrint(
                  'Chat messages listener error: $error',
                );
              },
            );

        // Listen to last read timestamp.
        _chatSubscriptions['${chatId}_lastRead'] =
            _chatService
                .streamLastReadAt(
              chatId: chatId,
              uid: _uid!,
            )
                .listen(
                  (event) {
                _lastReadByChat[chatId] =
                    event.snapshot.value;

                _updateUnreadCount();
              },
              onError: (error) {
                debugPrint(
                  'Chat last-read listener error: $error',
                );
              },
            );
      }

      _updateUnreadCount();
    } finally {
      _updatingSubscriptions = false;

      final pending = _pendingChatIds;
      _pendingChatIds = null;

      if (pending != null && mounted) {
        _updateChatSubscriptions(pending);
      }
    }
  }

  // CALCULATE TOTAL UNREAD MESSAGES
  void _updateUnreadCount() {
    if (!mounted || _uid == null) return;

    int total = 0;

    for (final entry in _messagesByChat.entries) {
      total += _chatService.countUnreadMessages(
        messagesValue: entry.value,
        currentUid: _uid!,
        lastReadValue: _lastReadByChat[entry.key],
      );
    }

    if (total != _unreadCount) {
      setState(() {
        _unreadCount = total;
      });
    }
  }

  // DISPOSE LISTENERS
  @override
  void dispose() {
    _userChatsSubscription?.cancel();

    for (final subscription in _chatSubscriptions.values) {
      subscription.cancel();
    }

    super.dispose();
  }

  // BUILD CHAT BUTTON
  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'chatFab',
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ChatListScreen(),
          ),
        );
      },
      backgroundColor: Colors.white,
      foregroundColor: HomeScreen.primaryColor,
      elevation: 4,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.chat_bubble_outline),

          if (_unreadCount > 0)
            Positioned(
              right: -10,
              top: -9,
              child: Container(
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _unreadCount > 99
                      ? '99+'
                      : '$_unreadCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      label: const Text(
        'Chat',
        style: TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
