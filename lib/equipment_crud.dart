import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'add_equipment.dart';
import 'edit_equipment.dart';
import 'home_page.dart';

const String baseUrl = "http://localhost/final_66709618/php_api/";

class equipmentpage extends StatefulWidget {
  final String eq_name;

  const equipmentpage({super.key, required this.eq_name});

  @override
  State<equipmentpage> createState() => _equipmentpageState();
}

class _equipmentpageState extends State<equipmentpage> {
  List equipments = [];
  List filteredequipments = [];
  final TextEditingController searchController = TextEditingController();
  bool isLoading = true;
  String? errorMessage;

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
      debugPrint("Fetch Error: $e");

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

  void filterequipments(String query) {
    final keyword = query.toLowerCase();

    setState(() {
      filteredequipments = equipments.where((equipment) {
        final name = (equipment['eq_name'] ?? '').toString().toLowerCase();
        final detail = (equipment['detail'] ?? '').toString().toLowerCase();
        final num = (equipment['num'] ?? '').toString().toLowerCase();
        return name.contains(keyword) ||
            detail.contains(keyword) ||
            num.contains(keyword);
      }).toList();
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("ลบอุปกรณ์เรียบร้อย")));
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data["error"]?.toString() ?? "ลบข้อมูลไม่สำเร็จ"),
        ),
      );
    } catch (e) {
      debugPrint("Delete Error: $e");

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("เกิดข้อผิดพลาด: $e")));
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(result.toString())));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('equipment List'),
        actions: [
          Text(
            "welcome ${widget.eq_name}:",
             style: const TextStyle(fontSize: 16)),
          IconButton(
            icon: const Icon(Icons.logout),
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: searchController,
              decoration: const InputDecoration(
                labelText: 'Search equipment',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: filterequipments,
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
                          const Text('Load equipment failed'),
                          const SizedBox(height: 8),
                          Text(errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: fetchequipments,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : filteredequipments.isEmpty
                ? const Center(child: Text('No equipments found'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: filteredequipments.length,
                    itemBuilder: (context, index) {
                      final equipment = filteredequipments[index];
                      final imageUrl =
                          "${baseUrl}images/${equipment['image'] ?? ''}";

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: ListTile(
                          leading: SizedBox(
                            width: 70,
                            height: 70,
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.image_not_supported),
                            ),
                          ),
                          title: Text(
                            equipment['eq_name']?.toString() ?? 'No Name',
                          ),
                          subtitle: Text(
                            "${equipment['detail'] ?? ''}\nจำนวน ${equipment['num'] ?? '-'}",
                          ),
                          trailing: PopupMenuButton<String>(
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
                              PopupMenuItem(value: 'delete', child: Text('ลบ')),
                            ],
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    equipmentDetail(equipment: equipment),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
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
      ),
    );
  }
}

class equipmentDetail extends StatelessWidget {
  final dynamic equipment;

  const equipmentDetail({super.key, required this.equipment});

  @override
  Widget build(BuildContext context) {
    final imageUrl = "${baseUrl}images/${equipment['image'] ?? ''}";

    return Scaffold(
      appBar: AppBar(title: Text(equipment['eq_name']?.toString() ?? 'Detail')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Image.network(
                imageUrl,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image_not_supported, size: 100),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              equipment['eq_name']?.toString() ?? '',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text('Detail: ${equipment['detail'] ?? '-'}'),
            const SizedBox(height: 10),
            Text(
              'Quantity: ${equipment['num'] ?? '-'}',
              style: const TextStyle(fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}
