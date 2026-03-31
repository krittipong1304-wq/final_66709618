import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'add_equipment.dart';
import 'edit_equipment.dart';
import 'home_page.dart';

const String baseUrl = "http://localhost/final_66709618/php_api/";

class equipmentList extends StatefulWidget {
  final String name;
  final bool readOnly;
  final bool embedded;

  const equipmentList({
    super.key,
    required this.name,
    this.readOnly = false,
    this.embedded = false,
  });

  @override
  State<equipmentList> createState() => _equipmentListState();
}

class _equipmentListState extends State<equipmentList> {
  List equipments = [];
  List filteredequipments = [];
  final TextEditingController searchController = TextEditingController();
  bool isLoading = true;
  String? errorMessage;

  bool get canManage => !widget.readOnly;

  @override
  void initState() {
    super.initState();
    fetchequipments();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> fetchequipments() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(Uri.parse("${baseUrl}show_data.php"));

      if (response.statusCode != 200) {
        throw Exception("Load data failed (${response.statusCode})");
      }

      final decoded = json.decode(response.body);
      if (decoded is! List) {
        throw Exception("Invalid API response");
      }

      if (!mounted) {
        return;
      }

      setState(() {
        equipments = decoded;
        filteredequipments = decoded;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        equipments = [];
        filteredequipments = [];
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  void searchequipment(String keyword) {
    final query = keyword.toLowerCase();

    final results = equipments.where((equipment) {
      final name = (equipment['eq_name'] ?? '').toString().toLowerCase();
      final detail = (equipment['detail'] ?? '').toString().toLowerCase();
      final quantity = (equipment['num'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
          detail.contains(query) ||
          quantity.contains(query);
    }).toList();

    setState(() {
      filteredequipments = results;
    });
  }

  Future<void> deleteequipment(int id) async {
    try {
      final response = await http.post(
        Uri.parse("${baseUrl}delete_equipment.php"),
        body: {"id": id.toString()},
      );

      final data = json.decode(response.body);

      if (!mounted) {
        return;
      }

      if (data["success"] == true) {
        await fetchequipments();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("ลบอุปกรณ์เรียบร้อย")),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data["error"]?.toString() ?? "ลบข้อมูลไม่สำเร็จ")),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("เกิดข้อผิดพลาด: $e")),
      );
    }
  }

  void confirmDelete(dynamic equipment) {
    final name = equipment['eq_name']?.toString() ?? '-';

    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("ยืนยันการลบ"),
        content: Text("ต้องการลบ $name ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("ยกเลิก"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              deleteequipment(int.parse(equipment['id'].toString()));
            },
            child: const Text("ลบ"),
          ),
        ],
      ),
    );
  }

  Future<void> openEdit(dynamic equipment) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditequipmentPage(equipment: equipment, item: null),
      ),
    );

    if (!mounted || result == null) {
      return;
    }

    await fetchequipments();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.toString())),
    );
  }

  Widget buildequipmentImage(String imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: 58,
        height: 58,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 58,
          height: 58,
          color: Colors.white,
          alignment: Alignment.center,
          child: const Icon(Icons.devices_other, color: Colors.black54),
        ),
      ),
    );
  }

  Widget buildListContent() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: searchController,
            decoration: const InputDecoration(
              hintText: "Search equipment",
              prefixIcon: Icon(Icons.search),
              border: InputBorder.none,
              enabledBorder: UnderlineInputBorder(),
              focusedBorder: UnderlineInputBorder(),
            ),
            onChanged: searchequipment,
          ),
        ),
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("โหลดข้อมูลอุปกรณ์ไม่สำเร็จ"),
                            const SizedBox(height: 8),
                            Text(errorMessage!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: fetchequipments,
                              child: const Text("ลองใหม่"),
                            ),
                          ],
                        ),
                      ),
                    )
                  : filteredequipments.isEmpty
                      ? const Center(child: Text("No equipments found"))
                      : ListView.builder(
                          padding: EdgeInsets.fromLTRB(
                            12,
                            8,
                            12,
                            canManage ? 88 : 16,
                          ),
                          itemCount: filteredequipments.length,
                          itemBuilder: (context, index) {
                            final equipment = filteredequipments[index];
                            final imageUrl =
                                "${baseUrl}images/${equipment['image'] ?? ''}";

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F0F5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.black12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x14000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                leading: buildequipmentImage(imageUrl),
                                title: Text(
                                  equipment['eq_name']?.toString() ?? '-',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    "${equipment['detail'] ?? '-'}\nจำนวน ${equipment['num'] ?? '-'}",
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(height: 1.35),
                                  ),
                                ),
                                trailing: canManage
                                    ? PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') {
                                            openEdit(equipment);
                                          } else if (value == 'delete') {
                                            confirmDelete(equipment);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('แก้ไข'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('ลบ'),
                                          ),
                                        ],
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.embedded) {
      return buildListContent();
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text("Equipment List"),
        actions: [
          if (widget.name.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  "Welcome, ${widget.name}",
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            tooltip: "ออกจากระบบ",
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const HomePage()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: buildListContent(),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddequipmentPage()),
                );

                if (!mounted || result == null) {
                  return;
                }

                await fetchequipments();
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
