import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class WalletService {
  static const String _baseUrl = 'http://localhost:5000/api';

  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<WalletResult<WalletData>> getBalance() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/wallet/balance'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return WalletResult.success(WalletData.fromJson(data));
      }
      return WalletResult.failure(data['message'] ?? 'Failed to load balance');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }

  static Future<WalletResult<List<WalletTransaction>>> getTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/wallet/transactions?page=$page&limit=$limit'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final list = (data['transactions'] as List)
            .map((t) => WalletTransaction.fromJson(t))
            .toList();
        return WalletResult.success(list);
      }
      return WalletResult.failure(data['message'] ?? 'Failed to load transactions');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }

  static Future<WalletResult<PayuCheckout>> initiatePayuPayment(double amount) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/payment/payu/initiate'),
        headers: await _authHeaders(),
        body: jsonEncode({'amount': amount}),
      ).timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return WalletResult.success(PayuCheckout.fromJson(data));
      }
      return WalletResult.failure(data['message'] ?? 'Failed to start PayU payment');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }

  static Future<WalletResult<PaymentStatus>> getPaymentStatus(String transactionId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/payment/status/$transactionId'),
        headers: await _authHeaders(),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return WalletResult.success(PaymentStatus.fromJson(data));
      }
      return WalletResult.failure(data['message'] ?? 'Failed to fetch payment status');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }

  static Future<WalletResult<String>> withdraw({
    required double amount,
    required String upiId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/wallet/withdraw'),
        headers: await _authHeaders(),
        body: jsonEncode({'amount': amount, 'upiId': upiId}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return WalletResult.success(data['message']);
      }
      return WalletResult.failure(data['message'] ?? 'Withdrawal failed');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }
}

class WalletResult<T> {
  final bool success;
  final T? data;
  final String message;

  WalletResult._({required this.success, this.data, required this.message});
  factory WalletResult.success(T data) =>
      WalletResult._(success: true, data: data, message: '');
  factory WalletResult.failure(String msg) =>
      WalletResult._(success: false, message: msg);
}

class WalletData {
  final double balance;
  final int tokenBalance;
  final double totalDeposited;
  final double totalWithdrawn;
  final double minWithdrawal;

  WalletData({
    required this.balance,
    required this.tokenBalance,
    required this.totalDeposited,
    required this.totalWithdrawn,
    required this.minWithdrawal,
  });

  factory WalletData.fromJson(Map<String, dynamic> json) => WalletData(
        balance: (json['balance'] ?? 0).toDouble(),
        tokenBalance: json['tokenBalance'] ?? 0,
        totalDeposited: (json['totalDeposited'] ?? 0).toDouble(),
        totalWithdrawn: (json['totalWithdrawn'] ?? 0).toDouble(),
        minWithdrawal: (json['minWithdrawal'] ?? 100).toDouble(),
      );
}

class WalletTransaction {
  final String id;
  final String type;
  final String category;
  final double amount;
  final String status;
  final String description;
  final String upiId;
  final int tokensCredited;
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.status,
    required this.description,
    required this.upiId,
    required this.tokensCredited,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) => WalletTransaction(
        id: json['_id'] ?? '',
        type: json['type'] ?? '',
        category: json['category'] ?? '',
        amount: (json['amount'] ?? 0).toDouble(),
        status: json['status'] ?? '',
        description: json['description'] ?? '',
        upiId: json['upiId'] ?? '',
        tokensCredited: json['tokensCredited'] ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      );
}

class PayuCheckout {
  final String checkoutUrl;
  final String transactionId;
  final int tokensToCredit;
  final int rate;

  PayuCheckout({
    required this.checkoutUrl,
    required this.transactionId,
    required this.tokensToCredit,
    required this.rate,
  });

  factory PayuCheckout.fromJson(Map<String, dynamic> json) => PayuCheckout(
      checkoutUrl: json['checkoutUrl'] ?? '',
      transactionId: json['transactionId'] ?? '',
      tokensToCredit: json['tokensToCredit'] ?? 0,
      rate: json['rate'] ?? 5,
    );
}

class PaymentStatus {
  final String status;
  final double amount;
  final int tokensCredited;
  final String gatewayStatus;
  final String description;

  PaymentStatus({
    required this.status,
    required this.amount,
    required this.tokensCredited,
    required this.gatewayStatus,
    required this.description,
  });

  factory PaymentStatus.fromJson(Map<String, dynamic> json) => PaymentStatus(
        status: json['status'] ?? '',
        amount: (json['amount'] ?? 0).toDouble(),
        tokensCredited: json['tokensCredited'] ?? 0,
        gatewayStatus: json['gatewayStatus'] ?? '',
        description: json['description'] ?? '',
      );
}
