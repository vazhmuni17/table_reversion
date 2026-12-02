import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_config.dart';
import '../../features/session/state/owner_session_provider.dart';

import '../../core/dine_in_sync_bridge.dart';
import '../../widgets/ui_components.dart';
import 'dining_session_screen.dart';
import 'table_cleaning_detail_screen.dart';

class TableManagementScreen extends StatefulWidget {
  const TableManagementScreen({super.key});

  @override
  State<TableManagementScreen> createState() => _TableManagementScreenState();
}

class _TableManagementScreenState extends State<TableManagementScreen> {
  String _selectedFilter = 'All';
  String _selectedFloor = 'Ground Floor';
  bool _isGridView = true;

  static const _filters = ['All', 'Available', 'Occupied', 'Cleaning'];

  // Tables are loaded only from the Spring Boot/PostgreSQL inventory created
  // during onboarding / table setup. No demo table definitions are kept here.
  List<Map<String, String>> _liveTables = const [];
  bool _loadingTables = true;
  String? _tableLoadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLiveTables());
  }

  Future<void> _loadLiveTables() async {
    final session = context.read<OwnerSessionProvider>().session;
    if (session == null || session.token.trim().isEmpty || session.restaurantId.trim().isEmpty) {
      if (mounted) setState(() { _loadingTables = false; _tableLoadError = 'Restaurant session is unavailable.'; });
      return;
    }
    if (mounted) setState(() { _loadingTables = true; _tableLoadError = null; });
    try {
      final response = await Dio().get<Map<String, dynamic>>(
        '${ApiConfig.baseUrl}/owner/restaurants/${session.restaurantId}/tables',
        queryParameters: const {'page': 0, 'size': 100},
        options: Options(headers: {'Authorization': 'Bearer ${session.token}'}),
      );
      final data = response.data?['data'];
      final raw = data is Map ? data['content'] : data;
      final tables = <Map<String, String>>[];
      if (raw is List) {
        for (final item in raw.whereType<Map>()) {
          final e = Map<String, dynamic>.from(item);
          if (e['active'] == false) continue;
          final number = (e['tableNumber'] ?? e['tableName'] ?? '').toString().trim();
          if (number.isEmpty) continue;
          final floorNo = int.tryParse('${e['floor'] ?? 0}') ?? 0;
          tables.add({
            'uuid': (e['id'] ?? '').toString(),
            'id': number,
            'name': (e['tableName'] ?? number).toString(),
            'status': (e['status'] ?? 'AVAILABLE').toString().toUpperCase(),
            'floor': floorNo == 0 ? 'Ground Floor' : (floorNo == 1 ? '1st Floor' : (floorNo == 2 ? '2nd Floor' : '${floorNo}th Floor')),
            'section': (e['section'] ?? '').toString(),
          });
        }
      }
      if (!mounted) return;
      setState(() {
        _liveTables = tables;
        _loadingTables = false;
        final floors = _availableFloors;
        if (floors.isNotEmpty && !floors.contains(_selectedFloor)) _selectedFloor = floors.first;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingTables = false;
        _tableLoadError = (e.response?.data is Map ? (e.response?.data as Map)['message']?.toString() : null) ?? 'Unable to load live tables.';
      });
    } catch (_) {
      if (mounted) setState(() { _loadingTables = false; _tableLoadError = 'Unable to load live tables.'; });
    }
  }

  List<String> get _availableFloors {
    final values = _liveTables.map((e) => e['floor'] ?? 'Ground Floor').toSet().toList();
    values.sort();
    return values;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final syncBridge = DineInSyncBridge.instance;

    return PageFrame(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Screen 6 Top AppBar Header: ← Tables  🔍 Search & View Toggle
          Row(
            children: [
              IconButton(
                tooltip: 'Back',
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_rounded, size: 22),
              ),
              const Expanded(
                child: Text(
                  'Tables',
                  style: TextStyle(
                    fontFamily: 'RestaurantSans',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh Tables',
                icon: const Icon(Icons.refresh_rounded, size: 22),
                onPressed: _loadLiveTables,
              ),
              IconButton(
                tooltip: 'Search Tables',
                icon: const Icon(Icons.search_rounded, size: 22),
                onPressed: () => _showSearchTableSheet(context),
              ),
              PopupMenuButton<String>(
                tooltip: 'Filter Tables',
                icon: const Icon(Icons.tune_rounded, size: 22),
                initialValue: _selectedFilter,
                onSelected: (value) => setState(() => _selectedFilter = value),
                itemBuilder: (_) => _filters.map((filter) => PopupMenuItem<String>(value: filter, child: Text(filter))).toList(),
              ),
              IconButton(
                tooltip: _isGridView ? 'Switch to Floor Plan' : 'Switch to Grid View',
                icon: Icon(_isGridView ? Icons.map_outlined : Icons.grid_view_rounded, size: 22),
                onPressed: () => setState(() => _isGridView = !_isGridView),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Screen 6 Horizontal Filter Bar: [ All ] [ Available ] [ Occupied ] [ Cleaning ]
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((filter) {
                final active = filter == _selectedFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFFD49B00)
                            : (dark ? const Color(0xFF1E2127) : const Color(0xFFF3F3F8)),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: active
                              ? const Color(0xFFD49B00)
                              : (dark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE0E0E8)),
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          fontFamily: 'RestaurantSans',
                          fontSize: 13,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                          color: active
                              ? Colors.white
                              : (dark ? Colors.white70 : const Color(0xFF5A5C60)),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          if (_loadingTables)
            const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
          else if (_tableLoadError != null)
            Center(child: Column(children: [Text(_tableLoadError!), const SizedBox(height: 8), OutlinedButton(onPressed: _loadLiveTables, child: const Text('Retry'))]))
          else if (_liveTables.isEmpty)
            const Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No tables created for this restaurant.')))
          else if (_isGridView)
            _buildTablesGridView(dark, syncBridge)
          else
            _buildFloorPlanView(dark, syncBridge),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // SCREEN 6: 2-COLUMN TABLES GRID VIEW
  // -------------------------------------------------------------
  Widget _buildTablesGridView(bool dark, DineInSyncBridge syncBridge) {
    // Filter tables based on _selectedFilter
    final filtered = _liveTables.where((tbl) {
      final currentStatus = tbl['status'] ?? 'AVAILABLE';
      if (_selectedFilter == 'Available') return currentStatus == 'AVAILABLE';
      if (_selectedFilter == 'Occupied') return currentStatus == 'OCCUPIED' || currentStatus == 'DINING';
      if (_selectedFilter == 'Cleaning') return currentStatus == 'CLEANING';
      return true; // 'All'
    }).toList();

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filtered.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.65,
          ),
          itemBuilder: (context, index) {
            final tbl = filtered[index];
            final id = tbl['id']!;
            final currentStatus = tbl['status'] ?? 'AVAILABLE';

            final Color cardBg;
            final Color textColor;

            switch (currentStatus) {
              case 'AVAILABLE':
                cardBg = dark ? const Color(0xFF1B2E21) : const Color(0xFFE8F5E9);
                textColor = const Color(0xFF2E7D32);
                break;
              case 'RESERVED':
                cardBg = dark ? const Color(0xFF332616) : const Color(0xFFFFF3E0);
                textColor = const Color(0xFFB78103);
                break;
              case 'OCCUPIED':
              case 'DINING':
                cardBg = dark ? const Color(0xFF351C1C) : const Color(0xFFFFEBEE);
                textColor = const Color(0xFFC62828);
                break;
              case 'CLEANING':
              default:
                cardBg = dark ? const Color(0xFF332514) : const Color(0xFFFFF3E0);
                textColor = const Color(0xFFEF6C00);
                break;
            }

            final displayStatus = currentStatus[0] + currentStatus.substring(1).toLowerCase();

            return GestureDetector(
              onTap: () {
                if (currentStatus == 'OCCUPIED' || currentStatus == 'DINING') {
                  // Navigate to Screen 5: Active Dining View
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DiningSessionScreen(
                        tableId: id,
                        customerName: id == 'T08' ? 'Priya Sharma' : 'Rahul',
                        checkInTimeStr: '7:18 PM',
                      ),
                    ),
                  );
                } else if (currentStatus == 'CLEANING') {
                  // Navigate to Screen 7: Completed / Cleaning Screen
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => TableCleaningDetailScreen(
                        tableId: id,
                        customerName: 'Rahul',
                        completedAtStr: '8:43 PM',
                      ),
                    ),
                  );
                } else {
                  // Open Options for Available or Reserved
                  _showTableActionDialog(context, id, currentStatus);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      id,
                      style: TextStyle(
                        fontFamily: 'RestaurantSans',
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      displayStatus,
                      style: TextStyle(
                        fontFamily: 'RestaurantSans',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),

        // Screen 6 Bottom Indicator Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegendDot(color: const Color(0xFF2E7D32), label: 'Available', dark: dark),
            const SizedBox(width: 20),
            _buildLegendDot(color: const Color(0xFFB78103), label: 'Reserved', dark: dark),
            const SizedBox(width: 20),
            _buildLegendDot(color: const Color(0xFFC62828), label: 'Occupied', dark: dark),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendDot({required Color color, required String label, required bool dark}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'RestaurantSans',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: dark ? Colors.white70 : const Color(0xFF616161),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // FLOOR PLAN VIEW MODE
  // -------------------------------------------------------------
  Widget _buildFloorPlanView(bool dark, DineInSyncBridge syncBridge) {
    final floors = _availableFloors;
    final floorTables = _liveTables.where((t) => (t['floor'] ?? 'Ground Floor') == _selectedFloor).toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: floors.map((floor) {
            final active = floor == _selectedFloor;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(floor),
                selected: active,
                selectedColor: const Color(0xFFD49B00),
                onSelected: (_) => setState(() => _selectedFloor = floor),
              ),
            );
          }).toList()),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF191C22) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dark ? Colors.white.withValues(alpha: .12) : const Color(0xFFDCDCE5)),
          ),
          child: Column(children: [
            Text('FLOOR PLAN ($_selectedFloor)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: Colors.grey)),
            const SizedBox(height: 16),
            if (floorTables.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No tables on this floor.'))
            else GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: floorTables.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 14, childAspectRatio: 2.5),
              itemBuilder: (_, index) => _buildTablePlanNode(floorTables[index], dark),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _buildTablePlanNode(Map<String, String> table, bool dark) {
    final id = table['id'] ?? '';
    final currentStatus = table['status'] ?? 'AVAILABLE';
    final isOccupied = currentStatus == 'OCCUPIED' || currentStatus == 'DINING';
    final isCleaning = currentStatus == 'CLEANING';
    return GestureDetector(
      onTap: () => _showTableActionDialog(context, id, currentStatus),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: isOccupied ? const Color(0xFFC62828) : isCleaning ? const Color(0xFFEF6C00) : const Color(0xFF2E7D32),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(id, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }

  Future<void> _setLiveTableStatus(String tableNumber, String status) async {
    final session = context.read<OwnerSessionProvider>().session;
    final table = _liveTables.cast<Map<String, String>?>().firstWhere(
      (t) => t?['id'] == tableNumber, orElse: () => null);
    final tableUuid = table?['uuid'];
    if (session == null || tableUuid == null || tableUuid.isEmpty) return;
    try {
      final dio = Dio();
      final headers = {'Authorization': 'Bearer ${session.token}'};
      final detail = await dio.get<Map<String, dynamic>>(
        '${ApiConfig.baseUrl}/owner/restaurants/${session.restaurantId}/tables/$tableUuid',
        options: Options(headers: headers),
      );
      final wrapper = detail.data?['data'];
      final restaurantVersion = wrapper is Map ? wrapper['restaurantVersion'] : null;
      if (restaurantVersion == null) throw StateError('Restaurant version missing');
      await dio.patch<Map<String, dynamic>>(
        '${ApiConfig.baseUrl}/owner/restaurants/${session.restaurantId}/tables/$tableUuid/status',
        data: {'restaurantVersion': restaurantVersion, 'status': status, 'reason': 'Updated by restaurant owner'},
        options: Options(headers: headers),
      );
      await _loadLiveTables();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to update table status: $e')));
    }
  }

  void _showTableActionDialog(BuildContext context, String tableId, String status) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Table $tableId Options', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Current Status: $status', style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.person_pin_circle_rounded, color: Color(0xFF2E7D32)),
                title: const Text('Start Active Dining Session', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _setLiveTableStatus(tableId, 'OCCUPIED');
                },
              ),
              ListTile(
                leading: const Icon(Icons.cleaning_services_rounded, color: Color(0xFFEF6C00)),
                title: const Text('Mark Table as Cleaning', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  _setLiveTableStatus(tableId, 'CLEANING');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSearchTableSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextField(
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Search Table or Customer',
                  hintText: 'e.g. T12 or Rahul',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD49B00), foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Search'),
              ),
            ],
          ),
        );
      },
    );
  }
}
