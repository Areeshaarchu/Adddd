# Scroll Controller with Pagination Implementation

## Overview
This project implements an efficient scroll controller with pagination to handle 500+ items from an API endpoint.

## Features Implemented

1. **Infinite Scrolling**
   - Items are loaded in chunks of 20
   - Automatically loads more items when scrolling near the bottom
   - Uses scroll position to trigger additional data loading

2. **Performance Optimization**
   - Prevents loading all 500+ items at once
   - Memory efficient implementation
   - Smooth scrolling experience

3. **UI Enhancements**
   - Shows current number of loaded items (e.g., "Showing 20 of 500+ items")
   - Loading indicators during data fetch
   - Refresh button to reload all items

## API Integration

- Uses the same API endpoint: `http://209.182.232.35:8003/api/resource/Item`
- Implements pagination with query parameters:
  - `limit_page_length=20` (number of items per page)
  - `limit_start=page * 20` (offset for pagination)

## Code Structure

The implementation is primarily in:
- `lib/item_screen.dart` - Contains the scroll controller logic and pagination

## Running the App

### Prerequisites
- Flutter SDK installed
- Android SDK (for Android) or Xcode (for iOS)
- Connected device or running emulator

### Steps

1. Ensure you have Flutter installed and in your PATH
2. Navigate to the project directory
3. Run `flutter pub get` to install dependencies
4. Connect a device or start an emulator
5. Run `flutter run`

### Important Notes

- If you encounter the error `BLASTBufferQueue acquireNextBufferLocked: Can't acquire next buffer`, it's related to the Android device/emulator graphics buffer, not the app code
- Try reducing the number of items in the emulator performance settings
- Or try running on a different device/emulator
- The code implementation is correct and builds successfully

## Troubleshooting

### Common Issues

1. **BLASTBufferQueue Error**: This is an Android emulator/device issue, not a code issue
   - Try restarting the emulator
   - Clear the emulator's data
   - Try a different emulator or physical device

2. **API Connection Issues**: Ensure the API endpoint is accessible
   - Check internet connection
   - Verify API endpoint is available
   - Check authentication token validity

3. **Build Issues**: If you encounter build issues:
   - Run `flutter clean`
   - Run `flutter pub get`
   - Try building again

## Files Modified

- `lib/item_screen.dart`: Added scroll controller, pagination, and performance optimizations

## Technical Details

The implementation uses:
- `ScrollController` to detect scroll position
- `ListView.builder` for efficient list rendering
- Pagination parameters to load data in chunks
- State management to handle loading and error states