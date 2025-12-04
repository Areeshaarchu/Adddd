import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'item_detail_screen.dart';
import 'create_item_screen.dart';

class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key});

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  List<Map<String, dynamic>> items = [];
  bool isLoading = true; // Start as true to show loading indicator on initial load
  bool isLoadingMore = false;
  bool hasMore = false; // No more pagination
  int page = 1; // Not used now but kept for consistency
  String errorMessage = '';
  final ScrollController _scrollController = ScrollController();
  final String _baseUrl = 'http://209.182.232.35:8003/api/resource/Item';
  final String _authToken = 'token 2c955806dd19cd7:32c0b546ed59212';

  @override
  void initState() {
    super.initState();
    fetchItems(); // Initial call to load data
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchItems() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = '';
      });

      // Build URL - fetching all items at once instead of using pagination
      String url = '$_baseUrl?limit_page_length=99999'; // Fetch all items at once

      print('Making request to: $url'); // Debug log

      // Add retry mechanism for network requests
      late http.Response response;
      int attempts = 0;
      int maxAttempts = 3;

      while (attempts < maxAttempts) {
        try {
          response = await http.get(
            Uri.parse(url),
            headers: {
              'Authorization': _authToken,
              'Content-Type': 'application/json',
            },
          ).timeout(
            const Duration(seconds: 30), // 30 second timeout
          );
          break; // Success, exit the retry loop
        } catch (e) {
          attempts++;
          if (attempts >= maxAttempts) {
            rethrow; // Re-throw the last error if we've exhausted retries
          }
          await Future.delayed(Duration(seconds: attempts)); // Exponential backoff
          print('Attempt $attempts failed, retrying... Error: $e');
        }
      }

      print('Response status: ${response.statusCode}');
      print('Response headers: ${response.headers}');
      print('Raw response: ${response.body}');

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
          print('Parsed data: $data');

          if (data is Map && data.containsKey('data')) {
            final List<dynamic> dataList = data['data'];

            // Initial load - remove duplicates from API response
            List<Map<String, dynamic>> uniqueItems = [];
            Set<String> seenItemNames = <String>{};

            for (var newItem in dataList.cast<Map<String, dynamic>>()) {
              String itemName = newItem['name'] ?? newItem['item_name'] ?? '';
              if (!seenItemNames.contains(itemName)) {
                uniqueItems.add(newItem);
                seenItemNames.add(itemName);
              }
            }

            // Sort items by creation date (newest first)
            uniqueItems.sort((a, b) {
              DateTime? dateA = _parseDateTime(a['creation']);
              DateTime? dateB = _parseDateTime(b['creation']);

              // If both dates are null, compare by name as fallback
              if (dateA == null && dateB == null) {
                String nameA = a['name'] ?? a['item_name'] ?? '';
                String nameB = b['name'] ?? b['item_name'] ?? '';
                return nameB.compareTo(nameA); // Descending order for names as fallback
              }

              // If only one is null, non-null comes first
              if (dateA == null) return 1;
              if (dateB == null) return -1;

              // Sort in descending order (newest first)
              return dateB.compareTo(dateA);
            });

            setState(() {
              items = uniqueItems;
              isLoading = false;
              hasMore = false; // No more items to load since we got all at once
            });
          } else if (data is List) {
            // If the API returns a direct array without a 'data' key
            // Initial load - remove duplicates from API response
            List<Map<String, dynamic>> uniqueItems = [];
            Set<String> seenItemNames = <String>{};

            for (var newItem in data.cast<Map<String, dynamic>>()) {
              String itemName = newItem['name'] ?? newItem['item_name'] ?? '';
              if (!seenItemNames.contains(itemName)) {
                uniqueItems.add(newItem);
                seenItemNames.add(itemName);
              }
            }

            // Sort items by creation date (newest first)
            uniqueItems.sort((a, b) {
              DateTime? dateA = _parseDateTime(a['creation']);
              DateTime? dateB = _parseDateTime(b['creation']);

              // If both dates are null, compare by name as fallback
              if (dateA == null && dateB == null) {
                String nameA = a['name'] ?? a['item_name'] ?? '';
                String nameB = b['name'] ?? b['item_name'] ?? '';
                return nameB.compareTo(nameA); // Descending order for names as fallback
              }

              // If only one is null, non-null comes first
              if (dateA == null) return 1;
              if (dateB == null) return -1;

              // Sort in descending order (newest first)
              return dateB.compareTo(dateA);
            });

            setState(() {
              items = uniqueItems;
              isLoading = false;
              hasMore = false; // No more items to load since we got all at once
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
        String errorText = 'Failed to load items: ${response.statusCode}';
        if (response.statusCode == 401 || response.statusCode == 403) {
          errorText = 'Authentication failed. Please check your token.';
        } else if (response.statusCode == 404) {
          errorText = 'Items endpoint not found.';
        } else if (response.statusCode == 500) {
          errorText = 'Server error occurred. Please try again later.';
        }
        setState(() {
          errorMessage = errorText;
          isLoading = false;
        });
        print('Error response body: ${response.body}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Network error: $e';
        isLoading = false;
      });
      print('Network error details: $e');
      print('Please check: \n- Internet connection\n- API endpoint: $_baseUrl\n- Authentication token validity');

      // Show a snackbar with user-friendly message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Network error: ${e.toString().contains('Failed to fetch') ? 'Unable to connect to server' : e}'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () {
                // Retry the fetch operation
                fetchItems();
              },
            ),
          ),
        );
      }
    }
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;

    try {
      if (value is String) {
        // Handle different date formats that might be returned from the API
        // Common formats: '2025-01-15 12:30:45' or '2025-01-15T12:30:45.000000'
        if (value.contains('T')) {
          return DateTime.parse(value);
        } else if (value.contains(' ')) {
          // Replace space with 'T' to form ISO 8601 format
          return DateTime.parse(value.replaceAll(' ', 'T'));
        } else {
          // Try parsing as date only
          return DateTime.parse(value);
        }
      } else if (value is DateTime) {
        return value;
      }
    } catch (e) {
      print('Error parsing date: $e from value: $value');
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Items'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              final createdItem = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreateItemScreen(),
                ),
              );

              // If an item was created, add it to the top of the list
              if (createdItem != null && createdItem is Map<String, dynamic>) {
                String newItemName = createdItem['name'] ?? createdItem['item_name'] ?? '';

                // Check if item already exists to prevent duplicates
                bool itemExists = items.any((item) =>
                  (item['name'] ?? item['item_name'] ?? '') == newItemName);

                if (!itemExists) {
                  setState(() {
                    items.insert(0, createdItem);
                  });

                  // Show a snackbar to inform the user
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('New item "$newItemName" added to the top of the list'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
          ),
          // Add refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                items.clear();
                isLoading = true;
                hasMore = false; // Reset hasMore flag for fresh load
              });
              fetchItems();
            },
          ),
        ],
      ),
      body: items.isEmpty && isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage.isNotEmpty && items.isEmpty
              ? Center(child: Text(errorMessage))
              : Column(
                  children: [
                    // Show how many items are loaded
                    Container(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        'Showing ${items.length} items',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16.0),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final itemName = item['name'] ?? item['item_name'] ?? 'Unnamed Item';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8.0),
                            child: ListTile(
                              title: Text(itemName),
                              subtitle: Text(item['item_group'] ?? ''),
                              trailing: const Icon(Icons.arrow_forward_ios),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ItemDetailScreen(
                                      itemName: itemName,
                                      apiKey: ' $_authToken',
                                    ),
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
    );
  }
}