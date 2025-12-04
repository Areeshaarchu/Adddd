import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

class CreateItemScreen extends StatefulWidget {
  const CreateItemScreen({super.key});

  @override
  State<CreateItemScreen> createState() => _CreateItemScreenState();
}

class _CreateItemScreenState extends State<CreateItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _itemNameController = TextEditingController();
  final _itemCodeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _standardRateController = TextEditingController();

  bool _isLoading = false;
  String _errorMessage = '';

  // Variables to hold dropdown options
  List<String> _itemGroups = [];
  List<String> _uoms = [];
  String? _selectedItemGroup;
  String? _selectedUom;

  bool _isDataLoading = true;

  // Image upload variables
  XFile? _selectedImage;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
  }

  Future<void> _pickImage() async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Image Source'),
          content: const Text('Choose an option to select an image'),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  final ImagePicker picker = ImagePicker();
                  final XFile? image = await picker.pickImage(source: ImageSource.gallery);

                  if (image != null) {
                    setState(() {
                      _selectedImage = image;
                    });
                  }
                } catch (e) {
                  print('Error picking image from gallery: $e');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error picking image: $e')),
                  );
                }
              },
              child: const Text('Gallery'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  final ImagePicker picker = ImagePicker();
                  final XFile? image = await picker.pickImage(source: ImageSource.camera);

                  if (image != null) {
                    setState(() {
                      _selectedImage = image;
                    });
                  }
                } catch (e) {
                  print('Error capturing image from camera: $e');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error capturing image: $e')),
                  );
                }
              },
              child: const Text('Camera'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<String?> _uploadImageToServer() async {
    if (_selectedImage == null) return null;

    try {
      setState(() {
        _isUploadingImage = true;
      });

      // Use the file upload API endpoint
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://209.182.232.35:8003/api/method/upload_file'),
      );

      // Add authentication header
      request.headers['Authorization'] = 'token 2c955806dd19cd7:32c0b546ed59212';

      // Add file to the request
      File imageFile = File(_selectedImage!.path);
      List<int> fileBytes = await imageFile.readAsBytes();

      String fileName = _selectedImage!.name;
      // In case the name is null or empty, generate a default name
      if (fileName == null || fileName.isEmpty) {
        fileName = 'image_${DateTime.now().millisecondsSinceEpoch}.jpg';
      }

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: fileName,
        ),
      );

      var requestStream = request.send();
      var response = await requestStream.timeout(
        const Duration(seconds: 60), // 60 second timeout for file upload
      );
      String responseBody = await response.stream.bytesToString();

      print('Upload response status: ${response.statusCode}');
      print('Upload response body: $responseBody');

      if (response.statusCode == 200) {
        try {
          // Parse the response to get file URL
          final data = json.decode(responseBody);
          if (data is Map) {
            // Try different possible response formats
            if (data.containsKey('message') && data['message'] is Map && data['message'].containsKey('file_url')) {
              return data['message']['file_url'];
            } else if (data.containsKey('file_url')) {
              return data['file_url'];
            } else if (data.containsKey('data') && data['data'] is Map && data['data'].containsKey('file_url')) {
              return data['data']['file_url'];
            } else if (data.containsKey('message') && data['message'] is String) {
              // If message is a string URL
              return data['message'];
            } else if (data.containsKey('data') && data['data'] is String) {
              // Check if the data field contains a URL
              try {
                final uri = Uri.parse(data['data']);
                if (uri.isAbsolute) {
                  return data['data'];
                }
              } catch (e) {
                // If URI parsing fails, continue to next option
                print('Invalid URI in data field: $e');
              }
            }
          }
        } catch (jsonError) {
          print('Error parsing upload response JSON: $jsonError');
          print('Raw response: $responseBody');
        }
      } else {
        print('Upload failed with status: ${response.statusCode}');
        print('Upload response: $responseBody');
      }
    } catch (e) {
      print('Error uploading image: $e');
      // Re-throw the error so the calling method can handle UI feedback
      rethrow;
    } finally {
      setState(() {
        _isUploadingImage = false;
      });
    }

    return null;
  }

  Future<void> _loadDropdownData() async {
    try {
      // Load Item Groups
      final itemGroupsResponse = await http.get(
        Uri.parse('http://209.182.232.35:8003/api/resource/Item%20Group'),
        headers: {
          'Authorization': 'token 2c955806dd19cd7:32c0b546ed59212',
          'Content-Type': 'application/json',
        },
      );

      print('Item Groups Response Status: ${itemGroupsResponse.statusCode}');
      print('Item Groups Raw Response: ${itemGroupsResponse.body}');

      if (itemGroupsResponse.statusCode == 200) {
        String responseBody = itemGroupsResponse.body.trim();
        if (responseBody.startsWith('\uFEFF')) {
          responseBody = responseBody.substring(1);
        }

        try {
          final data = json.decode(responseBody);
          print('Item Groups Parsed Data: $data');

          if (data is Map && data.containsKey('data')) {
            final List<dynamic> dataList = data['data'];
            setState(() {
              _itemGroups = dataList.map((item) {
                // Try different keys that might be used in the response
                String? name = item['item_group_name'] as String?;
                if (name == null) name = item['name'] as String?;
                if (name == null) name = item['item_group'] as String?;
                return name ?? 'Unnamed Item Group';
              }).toList();
            });
          }
        } catch (jsonError) {
          print('JSON parsing error for item groups: $jsonError');
          setState(() {
            _errorMessage = 'Error parsing item groups: $jsonError';
          });
        }
      }

      // Load UOMs (Units of Measure)
      final uomsResponse = await http.get(
        Uri.parse('http://209.182.232.35:8003/api/resource/UOM'),
        headers: {
          'Authorization': 'token 2c955806dd19cd7:32c0b546ed59212',
          'Content-Type': 'application/json',
        },
      );

      print('UOMs Response Status: ${uomsResponse.statusCode}');
      print('UOMs Raw Response: ${uomsResponse.body}');

      if (uomsResponse.statusCode == 200) {
        String responseBody = uomsResponse.body.trim();
        if (responseBody.startsWith('\uFEFF')) {
          responseBody = responseBody.substring(1);
        }

        try {
          final data = json.decode(responseBody);
          print('UOMs Parsed Data: $data');

          if (data is Map && data.containsKey('data')) {
            final List<dynamic> dataList = data['data'];
            setState(() {
              _uoms = dataList.map((item) {
                // Try different keys that might be used in the response
                String? name = item['uom_name'] as String?;
                if (name == null) name = item['name'] as String?;
                if (name == null) name = item['uom'] as String?;
                return name ?? 'Unnamed UOM';
              }).toList();
            });
          }
        } catch (jsonError) {
          print('JSON parsing error for UOMs: $jsonError');
          setState(() {
            _errorMessage = 'Error parsing UOMs: $jsonError';
          });
        }
      }
    } catch (e) {
      print('Error loading dropdown data: $e');
      setState(() {
        _errorMessage = 'Network error: $e';
      });
    } finally {
      setState(() {
        _isDataLoading = false;
      });
    }
  }

  Future<void> _createItem() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedItemGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an item group'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Upload image if selected
      String? imageUrl = null;
      if (_selectedImage != null) {
        try {
          imageUrl = await _uploadImageToServer();
          if (imageUrl == null) {
            // If image upload fails, we can still proceed with item creation
            print('Image upload failed, proceeding with item creation without image');
            // Show a less critical message about image upload failure
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Image upload failed, but item will be created without image'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        } catch (e) {
          print('Error during image upload: $e');
          // Show user-friendly message about image upload failure
          // But don't stop the item creation process
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Image upload failed: ${e.toString().contains('Failed to fetch') ? 'Unable to connect to server' : e}'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          // Set imageUrl to null so item is created without image
          imageUrl = null;
        }
      }

      final response = await http.post(
        Uri.parse('http://209.182.232.35:8003/api/resource/Item'),
        headers: {
          'Authorization': 'token 2c955806dd19cd7:32c0b546ed59212',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'item_name': _itemNameController.text,
          'item_code': _itemCodeController.text.isEmpty
              ? _itemNameController.text
              : _itemCodeController.text,
          'item_group': _selectedItemGroup,
          'description': _descriptionController.text,
          'standard_rate': double.tryParse(_standardRateController.text) ?? 0.0,
          'stock_uom': _selectedUom ?? 'Unit',
          if (imageUrl != null) 'image': imageUrl, // Add image URL if available
        }),
      ).timeout(
        const Duration(seconds: 30), // 30 second timeout
      );

      print('Create item response status: ${response.statusCode}');
      print('Create item response body: ${response.body}');

      if (response.statusCode == 200) {
        // Successfully created
        // Parse the response to get the created item data
        String responseBody = response.body.trim();
        if (responseBody.startsWith('\uFEFF')) {
          responseBody = responseBody.substring(1);
        }

        Map<String, dynamic>? createdItem;
        try {
          final data = json.decode(responseBody);
          if (data is Map && data.containsKey('data')) {
            createdItem = data['data'] as Map<String, dynamic>?;
            // Add image URL to the created item if available and createdItem is not null
            if (imageUrl != null && createdItem != null) {
              createdItem['image'] = imageUrl;
            }
          }
        } catch (jsonError) {
          print('Error parsing created item response: $jsonError');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item created successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Return the created item data to the previous screen
        if (createdItem != null) {
          Navigator.of(context).pop(createdItem);
        } else {
          // Fallback: create a basic item object with entered data
          Navigator.of(context).pop({
            'name': _itemNameController.text,
            'item_name': _itemNameController.text,
            'item_group': _selectedItemGroup,
            'description': _descriptionController.text,
            'standard_rate': _standardRateController.text,
            if (imageUrl != null) 'image': imageUrl,
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Failed to create item: ${response.statusCode}';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create item: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error creating item: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating item: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Create New Item'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isDataLoading
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage.isNotEmpty)
                        Card(
                          color: Colors.red.shade100,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              _errorMessage,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _itemNameController,
                        decoration: const InputDecoration(
                          labelText: 'Item Name *',
                          border: OutlineInputBorder(),
                          hintText: 'Enter item name',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter item name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _itemCodeController,
                        decoration: const InputDecoration(
                          labelText: 'Item Code',
                          border: OutlineInputBorder(),
                          hintText: 'Enter item code (optional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Dropdown for Item Group
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).dividerColor,
                          ),
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            hint: const Text('Select Item Group *'),
                            value: _selectedItemGroup,
                            items: _itemGroups.map((String group) {
                              return DropdownMenuItem(
                                value: group,
                                child: Text(group),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedItemGroup = newValue;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                          hintText: 'Enter item description (optional)',
                          alignLabelWithHint: true,
                          contentPadding: EdgeInsets.all(12),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _standardRateController,
                        decoration: const InputDecoration(
                          labelText: 'Standard Rate',
                          border: OutlineInputBorder(),
                          hintText: 'Enter price (e.g., 100.00)',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value != null && value.isNotEmpty) {
                            final rate = double.tryParse(value);
                            if (rate == null) {
                              return 'Please enter a valid number';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      // Dropdown for UOM
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).dividerColor,
                          ),
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            hint: const Text('Select UOM'),
                            value: _selectedUom,
                            items: _uoms.map((String uom) {
                              return DropdownMenuItem(
                                value: uom,
                                child: Text(uom),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedUom = newValue;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Image upload section
                      const Text(
                        'Item Image',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).dividerColor,
                          ),
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: _selectedImage == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.camera_alt,
                                    size: 60,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: _pickImage,
                                    child: const Text('Select Image'),
                                  ),
                                ],
                              )
                            : Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8.0),
                                    child: Image.file(
                                      File(_selectedImage!.path),
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: 200,
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            _selectedImage = null;
                                          });
                                        },
                                        icon: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading || _isUploadingImage ? null : _createItem,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            ),
                            child: _isLoading || _isUploadingImage
                                ? const CircularProgressIndicator()
                                : const Text(
                                    'Create Item',
                                    style: TextStyle(fontSize: 16),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _itemCodeController.dispose();
    _descriptionController.dispose();
    _standardRateController.dispose();
    super.dispose();
  }
}