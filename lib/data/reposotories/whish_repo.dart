import 'dart:convert';
import 'package:http/http.dart' as http;

class WhishRepo {
  final String baseUrl;
  final String token;

  WhishRepo({required this.baseUrl, required this.token});

  Future<Map<String, dynamic>> initiateWhish({
    int? billingAddressId,
    String? orderNote,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/customer/whish/initiate'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'billing_address_id': billingAddressId,
        'order_note': orderNote,
      }),
    );

    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> checkStatus(int externalId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/customer/whish/status'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'external_id': externalId,
      }),
    );

    return jsonDecode(response.body);
  }
}
