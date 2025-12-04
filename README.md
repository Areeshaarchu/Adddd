# Sales Invoice Dashboard App

A Flutter application for managing sales invoices with a comprehensive dashboard interface.

## Features

- **Dashboard Screen**: Overview of key sales metrics and recent invoices
- **Invoice Management**: List and management of invoices
- **Navigation Drawer**: Easy navigation between different sections
- **Responsive Design**: Works on different screen sizes

## Screens

### Dashboard Screen
- Key metrics cards showing total revenue, number of invoices, pending, and overdue invoices
- Simple bar chart visualization of sales data
- Recent invoices table with status indicators
- Floating action button to create new invoices

### Invoice Screen
- Search functionality for finding specific invoices
- Filter options by status (Paid, Pending, Overdue)
- Detailed invoice list with customer information, dates, amounts, and status

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK

### Installation

1. Clone the repository:
   ```bash
   git clone <repository-url>
   ```

2. Navigate to the project directory:
   ```bash
   cd im
   ```

3. Get dependencies:
   ```bash
   flutter pub get
   ```

4. Run the application:
   ```bash
   flutter run
   ```

### Running on Different Platforms

- **Windows**: `flutter run -d windows`
- **Web**: `flutter run -d chrome`
- **Mobile**: Connect your device and run `flutter run`

## Architecture

The application follows a simple structure:

- `lib/main.dart`: Entry point of the application
- `lib/dashboard_screen.dart`: Main dashboard interface
- `lib/invoice_screen.dart`: Invoice management interface

## Components

### Dashboard Screen Components

- **AppBar**: With notifications and settings
- **Navigation Drawer**: For app navigation
- **Metric Cards**: Showing key business metrics
- **Bar Chart**: Simple visualization of sales trends
- **Invoice Table**: Recent invoices with status colors

### Invoice Screen Components

- **Search Bar**: For finding specific invoices
- **Filter Chips**: For filtering by status
- **Invoice List**: Detailed invoices with customer info

## Color Coding

- **Green**: Paid invoices and positive changes
- **Orange**: Pending invoices
- **Red**: Overdue invoices and negative changes

## Future Enhancements

- Customer management screen
- Product/service management
- Detailed invoice creation form
- Advanced reporting features
- Data persistence with local database
- Export functionality for reports

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a pull request

## License

This project is open source and available under the [MIT License](LICENSE).