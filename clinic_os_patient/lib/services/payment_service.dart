import 'package:upi_payment_plugin/upi_payment_plugin.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymentService {
  /// Check if UPI is available on the device
  Future<bool> isUpiAvailable() async {
    try {
      final upiApps = await UpiPaymentPlugin().getUpiApps();
      return upiApps.isNotEmpty;
    } catch (e) {
      print('Error checking UPI availability: $e');
      return false;
    }
  }

  /// Get available UPI apps
  Future<List<String>> getUpiApps() async {
    try {
      final result = await UpiPaymentPlugin().getUpiApps();
      return result.map((app) => app.appName).toList();
    } catch (e) {
      print('Error getting UPI apps: $e');
      return [];
    }
  }

  /// Initiate UPI payment
  Future<UpiPaymentResponse> initiateUpiPayment({
    required String payeeVpa,
    required String payeeName,
    required String transactionId,
    required double amount,
    String description = 'Appointment booking payment',
  }) async {
    try {
      final response = await UpiPaymentPlugin.initiateUPIPayment(
        payeeUpiId: payeeVpa,
        payeeName: payeeName,
        transactionId: transactionId,
        transactionRefId: transactionId,
        transactionNote: description,
        amount: amount,
        merchantCode: '1234', // Replace with your merchant code
        link: '',
        packageName:
            'com.google.android.apps.nbu.paisa.user', // Default to GPay
        secretKey: '', // Add your secret key if required
      );

      print('UPI Response: $response');
      return UpiPaymentResponse(
        transactionId: transactionId,
        transactionStatus: _parseTransactionStatus(response),
        amount: amount.toString(),
        payeeVpa: payeeVpa,
        payeeName: payeeName,
      );
    } catch (e) {
      print('Error initiating UPI payment: $e');
      return UpiPaymentResponse(
        transactionId: transactionId,
        transactionStatus: UpiTransactionStatus.failure,
        amount: amount.toString(),
        payeeVpa: payeeVpa,
        payeeName: payeeName,
      );
    }
  }

  /// Parse transaction status from plugin response
  UpiTransactionStatus _parseTransactionStatus(dynamic response) {
    if (response == null) return UpiTransactionStatus.failure;

    // Handle different response types from the plugin
    if (response is Map) {
      final status = response['status']?.toString().toLowerCase();
      switch (status) {
        case 'success':
        case 'submitted':
          return UpiTransactionStatus.success;
        case 'failed':
        case 'failure':
          return UpiTransactionStatus.failure;
        default:
          return UpiTransactionStatus.failure;
      }
    }

    return UpiTransactionStatus.failure;
  }

  /// Generate UPI payment URL for manual payment
  String generateUpiUrl({
    required String payeeVpa,
    required String payeeName,
    required double amount,
    required String transactionId,
    String description = 'Appointment booking payment',
  }) {
    final url =
        'upi://pay?pa=$payeeVpa&pn=${Uri.encodeComponent(payeeName)}&am=$amount&cu=INR&tn=${Uri.encodeComponent(description)}&tr=$transactionId';
    return url;
  }

  /// Open UPI app with payment URL
  Future<bool> openUpiApp(String upiUrl) async {
    try {
      final uri = Uri.parse(upiUrl);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return false;
    } catch (e) {
      print('Error opening UPI app: $e');
      return false;
    }
  }
}

// Custom response class to match your existing code
class UpiPaymentResponse {
  final String transactionId;
  final UpiTransactionStatus transactionStatus;
  final String amount;
  final String payeeVpa;
  final String payeeName;

  UpiPaymentResponse({
    required this.transactionId,
    required this.transactionStatus,
    required this.amount,
    required this.payeeVpa,
    required this.payeeName,
  });
}

// Transaction status enum
enum UpiTransactionStatus { success, failure, submitted }
