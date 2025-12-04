import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ItemDetailScreen extends StatefulWidget {
  final String itemName;
  final String apiKey;

  const ItemDetailScreen({
    Key? key,
    required this.itemName,
    required this.apiKey,
  }) : super(key: key);

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  Map<String, dynamic>? itemDetails;
  bool isLoading = true;
  String errorMessage = '';
  static const String _baseUrl = 'http://209.182.232.35:8003';

  @override
  void initState() {
    super.initState();
    fetchItemDetails();
  }

  Future<void> fetchItemDetails() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/resource/Item/${widget.itemName}'),
        headers: {
          'Authorization': widget.apiKey.trim(),
          'Content-Type': 'application/json',
        },
      ).timeout(
        const Duration(seconds: 30), // 30 second timeout
      );

      print('Item detail response status: ${response.statusCode}');
      print('Item detail raw response: ${response.body}');

      if (response.statusCode == 200) {
        // Check if response body is empty
        if (response.body.isEmpty) {
          setState(() {
            errorMessage = 'Empty response from server';
            isLoading = false;
          });
          return;
        }

        // Handle potential BOM or other characters at the beginning
        String responseBody = response.body.trim();
        
        // Remove potential BOM character
        if (responseBody.startsWith('\uFEFF')) {
          responseBody = responseBody.substring(1);
        }
        
        try {
          final data = json.decode(responseBody);
          print('Parsed item detail data: $data');
          
          if (data is Map && data.containsKey('data')) {
            setState(() {
              itemDetails = data['data'];
              isLoading = false;
            });
          } else {
            setState(() {
              errorMessage = 'Unexpected response format';
              isLoading = false;
            });
          }
        } catch (jsonError) {
          setState(() {
            errorMessage = 'JSON parsing error: $jsonError\nResponse: $responseBody';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          errorMessage = 'Failed to load item details: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Network error: $e';
        isLoading = false;
      });
      print('Network error details: $e');

      // Show a snackbar with user-friendly message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Network error: ${e.toString().contains('Failed to fetch') ? 'Unable to connect to server' : e}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.itemName),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage.isNotEmpty
              ? Center(child: Text(errorMessage))
              : itemDetails != null
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Display item image if available
                          if (itemDetails!['image'] != null && itemDetails!['image'].toString().isNotEmpty)
                            Card(
                              margin: const EdgeInsets.only(bottom: 16.0),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8.0),
                                child: Image.network(
                                  // Check if image URL is relative and prepend base URL if needed
                                  _getImageUrl(itemDetails!['image'].toString()),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: 200,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: double.infinity,
                                      height: 200,
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.image_not_supported,
                                        size: 60,
                                        color: Colors.grey,
                                      ),
                                    );
                                  },
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      width: double.infinity,
                                      height: 200,
                                      color: Colors.grey[200],
                                      child: const Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          _buildDetailCard('Item Code', itemDetails!['item_code']),
                          _buildDetailCard('Item Name', itemDetails!['item_name']),
                          _buildDetailCard('Item Group', itemDetails!['item_group']),
                          _buildDetailCard('Stock UOM', itemDetails!['stock_uom']),
                          _buildDetailCard('Standard Rate', '₹${itemDetails!['standard_rate']}'),
                          _buildDetailCard('Opening Stock', itemDetails!['opening_stock'].toString()),
                          _buildDetailCard('Description', itemDetails!['description'] ?? 'N/A'),
                          _buildDetailCard('Creation Date', itemDetails!['creation']),
                          _buildDetailCard('Last Modified', itemDetails!['modified']),
                        ],
                      ),
                    )
                  : const Center(child: Text('No item details found')),
    );
  }

  String _getImageUrl(String imageUrl) {
    // If the URL is already absolute (starts with http or https), return as is
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }

    // If it's a relative path, prepend the base URL
    // Common ERPNext file paths start with /files/ or /private/files/
    if (imageUrl.startsWith('/')) {
      return '$_baseUrl$imageUrl';
    }

    // If it's just a file name, assume it should be accessed via the files path
    return '$_baseUrl/files/$imageUrl';
  }

  Widget _buildDetailCard(String title, String? value) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value ?? 'N/A',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}