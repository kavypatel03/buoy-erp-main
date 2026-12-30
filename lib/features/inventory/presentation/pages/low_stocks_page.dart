import 'package:flutter/material.dart';
import '../../../../app/constants/app_colors.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/erp_header_bar.dart';
import '../../../../core/widgets/erp_input_field.dart';
import '../../../../core/services/inventory_service.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

class InventoryItemModel {
  final String id;
  final String title;
  final String subtitle;
  final String metric;
  final String unit;
  final Color metricColor;
  final IconData icon;
  final Color iconBgColor;
  final String itemCode;
  final String type;
  final String category;
  final String stockQuantity;
  final String minQuantity;
  final String description;
  final String imageUrl;

  InventoryItemModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.metric,
    required this.unit,
    required this.metricColor,
    required this.icon,
    required this.iconBgColor,
    required this.itemCode,
    required this.type,
    required this.category,
    required this.stockQuantity,
    required this.minQuantity,
    required this.description,
    required this.imageUrl,
  });
}

class LowStocksPage extends StatefulWidget {
  const LowStocksPage({super.key});

  @override
  State<LowStocksPage> createState() => LowStocksPageState();
}

class LowStocksPageState extends State<LowStocksPage> with AutomaticKeepAliveClientMixin {
  int _currentSubIndex = 0; // 0: List, 1: Details, 2: Add New Item
  String _selectedCategory = 'All Items';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  InventoryItemModel? _selectedItem;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  bool get hasSubScreen => _currentSubIndex > 0;

  void popSubScreen() {
    if (_currentSubIndex > 0) {
      setState(() {
        _currentSubIndex = 0;
      });
    }
  }

  void goToAddNewItem() {
    setState(() {
      _currentSubIndex = 2;
    });
  }

  List<InventoryItemModel> _inventoryItems = [];
  late bool _isLoading;

  @override
  void initState() {
    super.initState();
    final cached = InventoryService.cachedItems;
    if (cached != null && cached.isNotEmpty) {
      _inventoryItems = _mapJsonToItems(cached);
      _isLoading = false;
    } else {
      _isLoading = true;
    }
    _fetchItems();
  }

  List<InventoryItemModel> _mapJsonToItems(List<dynamic> data) {
    return data.map((json) {
      // Determine color based on stock (clamp negative stock to 0)
      double rawStock = double.tryParse(json['stock_quantity']?.toString() ?? '0') ?? 0;
      double stock = rawStock < 0 ? 0 : rawStock;
      double min = double.tryParse(json['min_quantity']?.toString() ?? '0') ?? 0;
      Color metricColor = stock <= min ? const Color(0xFFFF334B) : const Color(0xFF00B039);
      final stockDisplay = stock.truncateToDouble() == stock ? stock.toInt().toString() : stock.toString();
      
      // Determine icon based on category
      IconData icon = Icons.inventory_2_rounded;
      Color iconBg = const Color(0xFFF1F5F9);
      String cat = json['category']?.toString().toLowerCase() ?? '';
      if (cat.contains('paper')) {
        icon = Icons.description_rounded; iconBg = const Color(0xFFFEF3C7);
      } else if (cat.contains('lead') || cat.contains('graphite')) {
        icon = Icons.grain_rounded; iconBg = const Color(0xFFE0E7FF);
      } else if (cat.contains('color') || cat.contains('pigment')) {
        icon = Icons.color_lens_rounded; iconBg = const Color(0xFFE0F2FE);
      } else if (cat.contains('chemical') || cat.contains('adhesive')) {
        icon = Icons.science_rounded; iconBg = const Color(0xFFFEE2E2);
      }

      return InventoryItemModel(
        id: json['id']?.toString() ?? '',
        title: json['title'] ?? 'Unknown',
        subtitle: json['subtitle'] ?? '',
        metric: stockDisplay,
        unit: json['unit']?.toString() ?? 'Kg',
        metricColor: metricColor,
        icon: icon,
        iconBgColor: iconBg,
        itemCode: json['item_code']?.toString() ?? '',
        type: json['type']?.toString() ?? '',
        category: json['category']?.toString() ?? 'Other',
        stockQuantity: stockDisplay,
        minQuantity: json['min_quantity']?.toString() ?? '0',
        description: json['description']?.toString() ?? '',
        imageUrl: json['image_url']?.toString() ?? '',
      );
    }).toList();
  }

  Future<void> _fetchItems() async {
    final isFirstLoad = _inventoryItems.isEmpty;
    if (isFirstLoad && mounted) setState(() => _isLoading = true);
    final result = await InventoryService.getItems();
    if (result['success'] && mounted) {
      final List<dynamic> data = result['data'];
      setState(() {
        _inventoryItems = _mapJsonToItems(data);
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _onSelectItem(InventoryItemModel item) {
    setState(() {
      _selectedItem = item;
      _currentSubIndex = 1;
    });
  }

  void _onBackToList() {
    setState(() {
      _currentSubIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    switch (_currentSubIndex) {
      case 1:
        return _buildItemDetailsScreen();
      case 2:
        return _buildAddNewItemScreen();
      default:
        return _buildInventoryListScreen();
    }
  }

  // ---------------------------------------------------------------------------
  // SCREEN 2.1: INVENTORY ITEMS LIST
  // ---------------------------------------------------------------------------
  Widget _buildInventoryListScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final query = _searchQuery.trim().toLowerCase();
    final filteredList = _inventoryItems.where((item) {
      final stock = double.tryParse(item.stockQuantity) ?? 0;
      final min = double.tryParse(item.minQuantity) ?? 0;

      bool matchesFilter = true;
      if (_selectedCategory == 'Papers') {
        matchesFilter = item.category == 'Papers';
      } else if (_selectedCategory == 'Leads') {
        matchesFilter = item.category == 'Graphite Lead';
      } else if (_selectedCategory == 'Colors') {
        matchesFilter = item.category == 'Colors';
      } else if (_selectedCategory == 'Low Stock') {
        matchesFilter = stock > 0 && stock <= min;
      } else if (_selectedCategory == 'Out of Stock') {
        matchesFilter = stock <= 0;
      }

      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.subtitle.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 100.0),
          child: Column(
            children: [
              ErpHeaderBar(
                title: 'Inventory',
                trailing: Row(children: [
                  GestureDetector(
                    onTap: goToAddNewItem,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ]),
              ),

              const SizedBox(height: 8),

              // Live Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search items by name or category...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.darkTextSecondary : const Color(0xFF94A3B8),
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF5B3DF5)),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Category Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  children: [
                    _buildCategoryChip('All Items'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Low Stock'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Out of Stock'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Papers'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Leads'),
                    const SizedBox(width: 8),
                    _buildCategoryChip('Colors'),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Stats strip
              if (!_isLoading && _inventoryItems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(children: [
                    _StockStatChip(
                      label: '${_inventoryItems.length} Items',
                      color: const Color(0xFF5B3DF5),
                      isDark: Theme.of(context).brightness == Brightness.dark,
                    ),
                    const SizedBox(width: 10),
                    _StockStatChip(
                      label: '${_inventoryItems.where((i) => double.tryParse(i.stockQuantity) != null && double.tryParse(i.minQuantity) != null && double.parse(i.stockQuantity) <= double.parse(i.minQuantity)).length} Low Stock',
                      color: const Color(0xFFEF4444),
                      isDark: Theme.of(context).brightness == Brightness.dark,
                    ),
                  ]),
                ),

              // Main List Container Card
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Center(child: CircularProgressIndicator(color: Color(0xFF5B3DF5))),
                )
              else if (filteredList.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(
                          color: const Color(0xFF5B3DF5).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(Icons.inventory_2_outlined,
                            color: Color(0xFF5B3DF5), size: 36),
                      ),
                      const SizedBox(height: 16),
                      const Text('No items found',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text('Add items to your inventory to get started.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _searchQuery.isNotEmpty || _selectedCategory != 'All Items'
                            ? () {
                                _searchCtrl.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedCategory = 'All Items';
                                });
                              }
                            : goToAddNewItem,
                        icon: Icon(
                          _searchQuery.isNotEmpty || _selectedCategory != 'All Items'
                              ? Icons.filter_alt_off_rounded
                              : Icons.add_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: Text(
                          _searchQuery.isNotEmpty || _selectedCategory != 'All Items'
                              ? 'Clear Filters'
                              : 'Add New Item',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                )
              else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: GlassContainer(
                  useGradientBorder: true,
                  borderRadius: 26,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Column(
                    children: [
                      ...filteredList.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final isLast = idx == filteredList.length - 1;

                        return Column(
                          children: [
                            InkWell(
                              onTap: () => _onSelectItem(item),
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 4.0),
                                child: Row(
                                  children: [
                                    // Image Thumbnail Container
                                    Container(
                                      width: 54,
                                      height: 54,
                                      decoration: BoxDecoration(
                                        color: item.iconBgColor,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      clipBehavior: Clip.hardEdge,
                                      child: item.imageUrl.isNotEmpty
                                          ? Image.network(item.imageUrl, fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(item.icon, color: const Color(0xFF475569), size: 26))
                                          : Center(
                                              child: Icon(
                                                item.icon,
                                                color: const Color(0xFF475569),
                                                size: 26,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 14),
                                    // Details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context).colorScheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.subtitle,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Metric Stock Value
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          item.metric,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: item.metricColor,
                                          ),
                                        ),
                                        Text(
                                          item.unit,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: item.metricColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (!isLast) Divider(
                              color: Theme.of(context).dividerTheme.color,
                              height: 1,
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String label) {
    final isSelected = _selectedCategory == label;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF5B3DF5)
              : Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(22),
          border: isSelected
              ? null
              : Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF334155)
                      : Colors.white.withValues(alpha: 0.8),
                  width: 1,
                ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF5B3DF5).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREEN 2.2: INVENTORY ITEM DETAILS
  // ---------------------------------------------------------------------------
  Widget _buildItemDetailsScreen() {
    final item = _selectedItem;
    if (item == null) return const SizedBox();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 85.0),
          child: Column(
            children: [
              ErpHeaderBar(
                title: 'Inventory',
                onBackTap: _onBackToList,
              ),

              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: GlassContainer(
                  useGradientBorder: true,
                  borderRadius: 26,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Large Hero Image Block
                      Container(
                        width: double.infinity,
                        height: 180,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(color: const Color(0xFF334155)),
                              if (item.imageUrl.isNotEmpty)
                                Image.network(
                                  item.imageUrl,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              else
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(item.icon, size: 54, color: const Color(0xFF94A3B8)),
                                    const SizedBox(height: 8),
                                    Text(
                                      item.title,
                                      style: TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Title & In Stock Badge Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'In Stock',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Grid Table
                      _buildInfoRow('Item Code', item.itemCode),
                      const SizedBox(height: 12),
                      _buildInfoRow('Type', item.type),
                      const SizedBox(height: 12),
                      _buildInfoRow('Category', item.category),
                      const SizedBox(height: 12),
                      _buildInfoRow('Unit', item.unit),
                      const SizedBox(height: 12),
                      _buildInfoRow('Stock Quantity', item.stockQuantity),
                      const SizedBox(height: 12),
                      _buildInfoRow('Minimum Quantity', item.minQuantity),

                      const SizedBox(height: 24),

                      // Description
                      Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),

                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              text: 'Restock',
                              onPressed: () {
                                _showRestockDialog(item);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CustomButton(
                              text: 'Edit Item',
                              onPressed: () {
                                _showEditItemDialog(item);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRestockDialog(InventoryItemModel item) {
    final qtyCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Restock Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Enter quantity to add to ${item.title}:'),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'Quantity',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final qty = int.tryParse(qtyCtrl.text);
                if (qty == null || qty <= 0) return;
                
                final currentQty = int.tryParse(item.stockQuantity) ?? 0;
                final newQty = currentQty + qty;

                final res = await InventoryService.updateItem(item.id, {
                  'stock_quantity': newQty.toString(),
                  'metric': newQty.toString(),
                });

                if (res['success']) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Restocked Successfully!')));
                  Navigator.pop(context);
                  _fetchItems();
                  setState(() {
                    _selectedItem = null;
                    _currentSubIndex = 0;
                  });
                } else {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed: ${res['error']}')));
                }
              },
              child: const Text('Restock'),
            ),
          ],
        );
      },
    );
  }

  void _showEditItemDialog(InventoryItemModel item) {
    final nameCtrl = TextEditingController(text: item.title);
    final subtitleCtrl = TextEditingController(text: item.subtitle);
    final stockCtrl = TextEditingController(text: item.stockQuantity);
    final minQtyCtrl = TextEditingController(text: item.minQuantity);
    final descCtrl = TextEditingController(text: item.description);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Item Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subtitleCtrl,
                  decoration: const InputDecoration(labelText: 'Subtitle'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stockCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stock Quantity'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: minQtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Min Quantity'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final parsedStock = double.tryParse(stockCtrl.text.trim()) ?? 0;
                final safeStock = parsedStock < 0 ? 0 : parsedStock;
                final safeStockStr = safeStock.truncateToDouble() == safeStock ? safeStock.toInt().toString() : safeStock.toString();

                final res = await InventoryService.updateItem(item.id, {
                  'title': nameCtrl.text,
                  'subtitle': subtitleCtrl.text,
                  'stock_quantity': safeStockStr,
                  'min_quantity': minQtyCtrl.text,
                  'metric': safeStockStr,
                  'description': descCtrl.text,
                });

                if (res['success']) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Updated Successfully!')));
                  Navigator.pop(context);
                  _fetchItems();
                  setState(() {
                    _selectedItem = null;
                    _currentSubIndex = 0;
                  });
                } else {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: ${res['error']}')));
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoRow(String key, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          key,
          style: TextStyle(
            fontSize: 12.5,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          val,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SCREEN 2.3: ADD NEW ITEM
  // ---------------------------------------------------------------------------
  Widget _buildAddNewItemScreen() {
    final nameCtrl = TextEditingController();
    final subtitleCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final minQtyCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final unitCtrl = TextEditingController();

    String selectedCategory = 'Papers';
    String selectedType = 'Raw Material';
    String? base64Image;

    return StatefulBuilder(
      builder: (context, setStateBuilder) {
        Future<void> pickImage() async {
          final picker = ImagePicker();
          final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
          if (pickedFile != null) {
            final bytes = await pickedFile.readAsBytes();
            setStateBuilder(() {
              base64Image = base64Encode(bytes);
            });
          }
        }

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 85.0),
          child: Column(
            children: [
              ErpHeaderBar(
                title: 'New Item',
                onBackTap: _onBackToList,
              ),

              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: GlassContainer(
                  useGradientBorder: true,
                  borderRadius: 26,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      // Upload Item Image Preview
                      Text(
                        'Item Image',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkTextSecondary
                              : const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkSurface
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkCardBorder
                                : const Color(0xFFCBD5E1),
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.hardEdge,
                        child: base64Image != null
                            ? Image.memory(base64Decode(base64Image!), fit: BoxFit.cover)
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.image_outlined,
                                    color: Theme.of(context).brightness == Brightness.dark
                                        ? AppColors.darkTextMuted
                                        : const Color(0xFF64748B),
                                    size: 28,
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Preview\n(Only .jpg,.png)',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 8.5, color: Color(0xFF94A3B8)),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: pickImage,
                        child: Text(
                          'Upload Image',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5B3DF5),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Item Name
                      ErpInputField(
                        label: 'Item Name',
                        hintText: 'Enter Name of Item',
                        controller: nameCtrl,
                      ),
                      const SizedBox(height: 14),

                      ErpInputField(
                        label: 'Subtitle / Specs',
                        hintText: 'e.g., 150 GSM',
                        controller: subtitleCtrl,
                      ),
                      const SizedBox(height: 14),

                      ErpInputField(
                        label: 'Item Code',
                        hintText: 'e.g., BP-0112',
                        controller: codeCtrl,
                      ),
                      const SizedBox(height: 14),

                      // Category & Type Dropdowns
                      _buildRealDropdown(
                        'Item Category',
                        ['Papers', 'Graphite Lead', 'Colors', 'Chemicals', 'Other'],
                        selectedCategory,
                        (val) => setStateBuilder(() => selectedCategory = val!),
                      ),
                      const SizedBox(height: 14),

                      _buildRealDropdown(
                        'Item Type',
                        ['Raw Material', 'Synthetic', 'Adhesive', 'Pigment Liquid', 'Other'],
                        selectedType,
                        (val) => setStateBuilder(() => selectedType = val!),
                      ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: ErpInputField(
                              label: 'Current Stock',
                              hintText: 'Qty',
                              controller: stockCtrl,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: ErpInputField(
                              label: 'Min Quantity',
                              hintText: 'Alert at',
                              controller: minQtyCtrl,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      ErpInputField(
                        label: 'Unit',
                        hintText: 'e.g., Kg, Liter',
                        controller: unitCtrl,
                      ),
                      const SizedBox(height: 14),

                      // Description
                      ErpInputField(
                        label: 'Description',
                        hintText: 'Write note as your need',
                        controller: descCtrl,
                        maxLines: 3,
                      ),

                      const SizedBox(height: 24),

                      CustomButton(
                        text: 'Add New Item',
                        onPressed: () async {
                          if (nameCtrl.text.isEmpty || codeCtrl.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Name and Code are required!')),
                            );
                            return;
                          }

                          final parsedStock = double.tryParse(stockCtrl.text.trim()) ?? 0;
                          final safeStock = parsedStock < 0 ? 0 : parsedStock;
                          final safeStockStr = safeStock.truncateToDouble() == safeStock ? safeStock.toInt().toString() : safeStock.toString();

                          final newItem = {
                            'title': nameCtrl.text,
                            'subtitle': subtitleCtrl.text,
                            'item_code': codeCtrl.text,
                            'category': selectedCategory,
                            'type': selectedType,
                            'stock_quantity': safeStockStr,
                            'min_quantity': minQtyCtrl.text,
                            'metric': safeStockStr,
                            'unit': unitCtrl.text,
                            'description': descCtrl.text,
                            if (base64Image != null) 'image_base64': base64Image,
                          };

                          final res = await InventoryService.createItem(newItem);
                          if (res['success']) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('New Item Added Successfully!')),
                            );
                            _fetchItems();
                            _onBackToList();
                          } else {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed: ${res['error']}')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildRealDropdown(String label, List<String> items, String value, ValueChanged<String?> onChanged) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(16);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : const Color(0xFFF8FAFC),
              borderRadius: borderRadius,
              border: Border.all(
                color: isDark ? AppColors.darkCardBorder : const Color(0xFFE2E8F0),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: value,
                dropdownColor: isDark ? AppColors.darkCard : Colors.white,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: isDark ? AppColors.darkTextSecondary : const Color(0xFF94A3B8),
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                selectedItemBuilder: (BuildContext context) {
                  return items.map<Widget>((String val) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        val,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  }).toList();
                },
                items: items.map((String val) {
                  return DropdownMenuItem<String>(
                    value: val,
                    child: Text(
                      val,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Helper widget ─────────────────────────────────────────────────────────────

class _StockStatChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;
  const _StockStatChip({required this.label, required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
