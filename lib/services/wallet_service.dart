import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class WalletService {
  static const String _baseUrl = 'https://mobile-game-mu.vercel.app/api';

  // ── Helper: auth headers ────────────────────────────────────
  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthService.getToken();
    return {
      'Content-Type':  'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ── Get wallet balance & summary ────────────────────────────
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

  // ── Get transaction history ─────────────────────────────────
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

  // ── Create Razorpay order ───────────────────────────────────
  static Future<WalletResult<RazorpayOrder>> createOrder(double amount) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/payment/create-order'),
        headers: await _authHeaders(),
        body: jsonEncode({'amount': amount}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return WalletResult.success(RazorpayOrder.fromJson(data));
      }
      return WalletResult.failure(data['message'] ?? 'Failed to create order');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }

  // ── Verify payment & credit wallet ──────────────────────────
  static Future<WalletResult<String>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/payment/verify'),
        headers: await _authHeaders(),
        body: jsonEncode({
          'razorpayOrderId':   razorpayOrderId,
          'razorpayPaymentId': razorpayPaymentId,
          'razorpaySignature': razorpaySignature,
        }),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return WalletResult.success(data['message']);
      }
      return WalletResult.failure(data['message'] ?? 'Payment verification failed');
    } catch (_) {
      return WalletResult.failure('Connection error. Please try again.');
    }
  }

  // ── Withdraw ────────────────────────────────────────────────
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

// ── Data models ─────────────────────────────────────────────────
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
  final double totalDeposited;
  final double totalWithdrawn;
  final double minWithdrawal;

  WalletData({
    required this.balance,
    required this.totalDeposited,
    required this.totalWithdrawn,
    required this.minWithdrawal,
  });

  factory WalletData.fromJson(Map<String, dynamic> json) => WalletData(
    balance:        (json['balance']        ?? 0).toDouble(),
    totalDeposited: (json['totalDeposited'] ?? 0).toDouble(),
    totalWithdrawn: (json['totalWithdrawn'] ?? 0).toDouble(),
    minWithdrawal:  (json['minWithdrawal']  ?? 100).toDouble(),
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
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.status,
    required this.description,
    required this.upiId,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) =>
      WalletTransaction(
        id:          json['_id'] ?? '',
        type:        json['type'] ?? '',
        category:    json['category'] ?? '',
        amount:      (json['amount'] ?? 0).toDouble(),
        status:      json['status'] ?? '',
        description: json['description'] ?? '',
        upiId:       json['upiId'] ?? '',
        createdAt:   DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      );
}

class RazorpayOrder {
  final String orderId;
  final int    amount;    // in paise
  final String currency;
  final String keyId;

  RazorpayOrder({
    required this.orderId,
    required this.amount,
    required this.currency,
    required this.keyId,
  });

  factory RazorpayOrder.fromJson(Map<String, dynamic> json) => RazorpayOrder(
    orderId:  json['orderId']  ?? '',
    amount:   json['amount']   ?? 0,
    currency: json['currency'] ?? 'INR',
    keyId:    json['keyId']    ?? '',
  );
}
