import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

const String baseUrl = "http://localhost/final_66709618/php_api/";

class EditequipmentPage extends StatefulWidget {
  final dynamic equipment;

  const EditequipmentPage({super.key, required this.equipment, required item});

  @override
  State<EditequipmentPage> createState() => _EditequipmentPageState();
}

class _EditequipmentPageState extends State<EditequipmentPage> {
  late TextEditingController equipmentNameController;
  late TextEditingController detailController;
  late TextEditingController numController;
  XFile? selectedImage;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    equipmentNameController = TextEditingController(
      text: widget.equipment['eq_name']?.toString() ?? '',
    );
    detailController = TextEditingController(
      text: widget.equipment['detail']?.toString() ?? '',
    );
    numController = TextEditingController(
      text: widget.equipment['num']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    equipmentNameController.dispose();
    detailController.dispose();
    numController.dispose();
    super.dispose();
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        selectedImage = pickedFile;
      });
    }
  }

  Future<void> updateequipment() async {
    if (isSaving) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse("${baseUrl}update_equipment.php"),
      );

      request.fields['id'] = widget.equipment['id'].toString();
      request.fields['eq_name'] = equipmentNameController.text.trim();
      request.fields['detail'] = detailController.text.trim();
      request.fields['num'] = numController.text.trim();
      request.fields['old_image'] = widget.equipment['image']?.toString() ?? '';

      if (selectedImage != null) {
        if (kIsWeb) {
          final bytes = await selectedImage!.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'image',
              bytes,
              filename: selectedImage!.name,
            ),
          );
        } else {
          request.files.add(
            await http.MultipartFile.fromPath('image', selectedImage!.path),
          );
        }
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();
      final data = json.decode(responseData);

      if (!mounted) {
        return;
      }

      if (data["success"] == true) {
        Navigator.pop(context, "แก้ไขข้อมูลเรียบร้อย");
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${data["error"] ?? 'บันทึกไม่สำเร็จ'}")),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("เกิดข้อผิดพลาด: $e")));
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = "${baseUrl}images/${widget.equipment['image'] ?? ''}";

    return Scaffold(
      appBar: AppBar(title: const Text("แก้ไขข้อมูลอุปกรณ์")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              GestureDetector(
                onTap: isSaving ? null : pickImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(border: Border.all()),
                  child: selectedImage == null
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.image_not_supported),
                        )
                      : kIsWeb
                          ? Image.network(selectedImage!.path, fit: BoxFit.cover)
                          : Image.file(
                              File(selectedImage!.path),
                              fit: BoxFit.cover,
                            ),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: equipmentNameController,
                decoration: const InputDecoration(
                  labelText: "ชื่ออุปกรณ์",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: detailController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "รายละเอียด",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: numController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "จำนวน",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : updateequipment,
                  child: Text(isSaving ? "กำลังบันทึก..." : "บันทึก"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
