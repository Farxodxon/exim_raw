import 'dart:convert';
import 'package:exim_raw/models/raw_material.dart';
import 'package:exim_raw/models/order.dart';
import 'package:exim_raw/models/dalolatnoma.dart';
import 'package:exim_raw/models/partner.dart';
import 'package:exim_raw/models/product.dart';
import 'package:exim_raw/models/product_category.dart';
import 'package:exim_raw/models/tir_data.dart';
import 'package:exim_raw/models/invoice_data.dart';
import 'package:http/http.dart' as http;

import 'auth_storage.dart';
import '../core/api_error_message.dart';
import '../core/permit_header_payload.dart';

class ApiService {
  static const String baseUrl = 'https://exim-raw-api.onrender.com';
  static const _timeout = Duration(seconds: 30);

  static void Function()? onUnauthorized;

  Future<http.Response> _send(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    final token = await AuthStorage.getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    late http.Response res;
    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: headers).timeout(_timeout);
        break;
      case 'POST':
        res = await http
            .post(
              uri,
              headers: headers,
              body: body == null ? null : jsonEncode(body),
            )
            .timeout(_timeout);
        break;
      case 'PUT':
        res = await http
            .put(
              uri,
              headers: headers,
              body: body == null ? null : jsonEncode(body),
            )
            .timeout(_timeout);
        break;
      case 'DELETE':
        res = await http.delete(uri, headers: headers).timeout(_timeout);
        break;
      default:
        throw ArgumentError("Qo'llab-quvvatlanmaydigan metod: $method");
    }

    if (res.statusCode == 401) {
      await AuthStorage.clear();
      onUnauthorized?.call();
      throw Exception('Sessiya tugadi, qayta kiring');
    }

    return res;
  }

  Future<http.Response> _sendApi(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final res = await _send(method, uri, body: body);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res;
      }
      throw ApiErrorMessage.exceptionFromResponse(res.body, res.statusCode);
    } catch (e) {
      throw ApiErrorMessage.exceptionFromError(e);
    }
  }

  // ─── RAW MATERIALS ───────────────────────────────────────────────────────────

  Future<List<RawMaterial>> getRawMaterialsList() async {
    final res = await _send('GET', Uri.parse('$baseUrl/api/raw-materials'));
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List).map((e) => RawMaterial.fromJson(e)).toList();
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  // ─── PRODUCTS ────────────────────────────────────────────────────────────────

  Future<List<Product>> getProducts({String search = '', int? categoryId, int? mainCategoryId}) async {
    final uri = Uri.parse('$baseUrl/api/products').replace(queryParameters: {
      if (search.isNotEmpty) 'search': search,
      if (categoryId != null) 'category_id': categoryId.toString(),
      if (mainCategoryId != null) 'main_category_id': mainCategoryId.toString(),
    });
    final res = await _send('GET', uri);
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List).map((e) => Product.fromJson(e)).toList();
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<List<ProductCategory>> getCategoryTree() async {
    final res = await _send(
      'GET',
      Uri.parse('$baseUrl/api/products/categories'),
    );
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List)
          .map((e) => ProductCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<Product> createProduct(Map<String, dynamic> data) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/products'),
      body: data,
    );
    if (res.statusCode == 200) return Product.fromJson(jsonDecode(res.body));
    final err = jsonDecode(res.body)['error'] ?? 'Xato';
    throw Exception(err);
  }

  Future<Product> updateProduct(int id, Map<String, dynamic> data) async {
    final res = await _send(
      'PUT',
      Uri.parse('$baseUrl/api/products/$id'),
      body: data,
    );
    if (res.statusCode == 200) return Product.fromJson(jsonDecode(res.body));
    final err = jsonDecode(res.body)['error'] ?? 'Xato';
    throw Exception(err);
  }

  Future<void> deleteProduct(int id) async {
    final res = await _send(
      'DELETE',
      Uri.parse('$baseUrl/api/products/$id'),
    );
    if (res.statusCode != 200) {
      final err = jsonDecode(res.body)['error'] ?? 'Xato';
      throw Exception(err);
    }
  }

  // ─── ORDERS ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> checkBarcodes(List<String> barcodes) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/orders/check'),
      body: {'barcodes': barcodes},
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Xato: ${res.statusCode}');
  }

  // ─── ORDERS ──────────────────────────────────────────────────────────────────

  Future<List<OrderModel>> getOrders() async {
    final res = await _send('GET', Uri.parse('$baseUrl/api/orders'));
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List).map((e) => OrderModel.fromJson(e)).toList();
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<OrderModel> createOrder(Map<String, dynamic> data) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/orders'),
      body: data,
    );
    if (res.statusCode == 200) return OrderModel.fromJson(jsonDecode(res.body));
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
  }

  Future<void> saveOrderItems(int orderId, List<Map<String, dynamic>> items) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/orders/$orderId/items'),
      body: {'items': items},
    );
    if (res.statusCode != 200) {
      throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
    }
  }

  Future<void> deleteOrder(int id) async {
    final res = await _send('DELETE', Uri.parse('$baseUrl/api/orders/$id'));
    if (res.statusCode != 200) throw Exception('Xato');
  }


  Future<Map<String, dynamic>> getOrderDetail(int id) async {
    final res = await _send('GET', Uri.parse('$baseUrl/api/orders/$id'));
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<DalolatnomaData> getDalolatnomaData(int orderId) async {
    final res = await _send(
      'GET',
      Uri.parse('$baseUrl/api/orders/$orderId/dalolatnoma-data'),
    );
    if (res.statusCode == 200) return DalolatnomaData.fromJson(jsonDecode(res.body));
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato: ${res.statusCode}');
  }

  Future<TirData> getTirData(int orderId) async {
    final res = await _send(
      'GET',
      Uri.parse('$baseUrl/api/orders/$orderId/tir-data'),
    );
    if (res.statusCode == 200) {
      return TirData.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<InvoiceData> getInvoiceData(int orderId) async {
    final res = await _send(
      'GET',
      Uri.parse('$baseUrl/api/orders/$orderId/invoice-data'),
    );
    if (res.statusCode == 200) {
      return InvoiceData.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  // ─── PARTNERS ─────────────────────────────────────────────────────────────

  Future<List<PartnerModel>> getPartners() async {
    final res = await _send('GET', Uri.parse('$baseUrl/api/partners'));
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as List).map((e) => PartnerModel.fromJson(e)).toList();
    }
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<PartnerModel> createPartner(Map<String, dynamic> data) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/partners'),
      body: data,
    );
    if (res.statusCode == 200) return PartnerModel.fromJson(jsonDecode(res.body));
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
  }

  Future<PartnerModel> updatePartner(int id, Map<String, dynamic> data) async {
    final res = await _send(
      'PUT',
      Uri.parse('$baseUrl/api/partners/$id'),
      body: data,
    );
    if (res.statusCode == 200) return PartnerModel.fromJson(jsonDecode(res.body));
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
  }

  Future<void> deletePartner(int id) async {
    final res = await _send('DELETE', Uri.parse('$baseUrl/api/partners/$id'));
    if (res.statusCode != 200) throw Exception('Xato');
  }


  // ─── RAW MATERIALS CATALOG ───────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getRawMaterialsCatalog() async {
    final res = await _send('GET', Uri.parse('$baseUrl/api/raw-materials-catalog'));
    if (res.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(res.body));
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<Map<String, dynamic>> createRawMaterial(Map<String, dynamic> data) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/raw-materials-catalog'),
      body: data,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
  }

  // ─── MATERIAL INCOMES ────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMaterialIncomes({int? materialId}) async {
    final uri = Uri.parse('$baseUrl/api/material-incomes').replace(
        queryParameters: materialId != null ? {'material_id': materialId.toString()} : {});
    final res = await _send('GET', uri);
    if (res.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(res.body));
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<Map<String, dynamic>> createMaterialIncome(Map<String, dynamic> data) async {
    try {
      final res = await _send(
        'POST',
        Uri.parse('$baseUrl/api/material-incomes'),
        body: data,
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw ApiErrorMessage.exceptionFromResponse(res.body, res.statusCode);
    } catch (e) {
      throw ApiErrorMessage.exceptionFromError(e);
    }
  }

  Future<Map<String, dynamic>> updateMaterialIncome(
      int id, Map<String, dynamic> data) async {
    try {
      final res = await _send(
        'PUT',
        Uri.parse('$baseUrl/api/material-incomes/$id'),
        body: data,
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw ApiErrorMessage.exceptionFromResponse(res.body, res.statusCode);
    } catch (e) {
      throw ApiErrorMessage.exceptionFromError(e);
    }
  }

  Future<void> deleteMaterialIncome(int id) async {
    final res = await _send(
      'DELETE',
      Uri.parse('$baseUrl/api/material-incomes/$id'),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiErrorMessage.exceptionFromResponse(res.body, res.statusCode);
    }
  }

  // ─── PRODUCT MATERIALS ───────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getProductMaterials(String barcode) async {
    final res = await _send('GET', Uri.parse('$baseUrl/api/product-materials/$barcode'));
    if (res.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(res.body));
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<List<Map<String, dynamic>>> getProductMaterialsByMaterial(int materialId) async {
    final res = await _send(
      'GET',
      Uri.parse('$baseUrl/api/product-materials-by-material/$materialId'),
    );
    if (res.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(res.body));
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<Map<String, dynamic>> getOrderExpenseReport(int orderId) async {
    final res = await _send(
      'GET',
      Uri.parse('$baseUrl/api/orders/$orderId/expense-report'),
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Xato: ${res.statusCode}');
  }

  Future<Map<String, dynamic>> calculateOrderExpensesWithDate(int orderId, {String? expenseDate}) async {
    try {
      final res = await _send(
        'POST',
        Uri.parse('$baseUrl/api/orders/$orderId/calculate-expenses'),
        body: expenseDate != null ? {'expense_date': expenseDate} : {},
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw ApiErrorMessage.exceptionFromResponse(res.body, res.statusCode);
    } catch (e) {
      throw ApiErrorMessage.exceptionFromError(e);
    }
  }

  Future<Map<String, dynamic>> createProductMaterial(Map<String, dynamic> data) async {
    final res = await _send(
      'POST',
      Uri.parse('$baseUrl/api/product-materials'),
      body: data,
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
  }

  Future<Map<String, dynamic>> bulkAttachProducts(
    int rawMaterialId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/raw-materials-catalog/$rawMaterialId/products/bulk'),
      body: payload,
    );
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  Future<Map<String, dynamic>> updateProductMaterial(int id, double grams) async {
    final res = await _send(
      'PUT',
      Uri.parse('$baseUrl/api/product-materials/$id'),
      body: {'grams_per_unit': grams},
    );
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception(jsonDecode(res.body)['error'] ?? 'Xato');
  }

  Future<void> deleteProductMaterial(int id) async {
    final res = await _send(
      'DELETE',
      Uri.parse('$baseUrl/api/product-materials/$id'),
    );
    if (res.statusCode != 200) throw Exception('Xato');
  }

  // ─── EXPENSES ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> calculateOrderExpenses(int orderId) async {
    try {
      final res = await _send(
        'POST',
        Uri.parse('$baseUrl/api/orders/$orderId/calculate-expenses'),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw ApiErrorMessage.exceptionFromResponse(res.body, res.statusCode);
    } catch (e) {
      throw ApiErrorMessage.exceptionFromError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getMaterialExpenses({int? materialId}) async {
    final uri = Uri.parse('$baseUrl/api/material-expenses').replace(
        queryParameters: materialId != null ? {'material_id': materialId.toString()} : {});
    final res = await _send('GET', uri);
    if (res.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(res.body));
    throw Exception('Xato: ${res.statusCode}');
  }

  // --- PERMITS / OWN COMPANY -------------------------------------------------

  Future<List<Map<String, dynamic>>> getPermits() async {
    final res = await _sendApi('GET', Uri.parse('$baseUrl/api/permits'));
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    return List<Map<String, dynamic>>.from(decoded['permits'] as List);
  }

  Future<Map<String, dynamic>> getPermit(int id) async {
    final res = await _sendApi(
      'GET',
      Uri.parse('$baseUrl/api/permits/$id'),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createPermit(Map<String, dynamic> data) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/permits'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePermit(
      int id, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'PUT',
      Uri.parse('$baseUrl/api/permits/$id'),
      body: buildPermitHeaderPayload(data),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> deletePermit(int id) async {
    await _sendApi('DELETE', Uri.parse('$baseUrl/api/permits/$id'));
  }

  Future<Map<String, dynamic>> addPermitLine(
      int permitId, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/permits/$permitId/lines'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePermitLine(
      int permitId, int lineId, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'PUT',
      Uri.parse('$baseUrl/api/permits/$permitId/lines/$lineId'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> deletePermitLine(int permitId, int lineId) async {
    await _sendApi(
      'DELETE',
      Uri.parse('$baseUrl/api/permits/$permitId/lines/$lineId'),
    );
  }

  Future<Map<String, dynamic>> addPermitMaterial(
      int permitId, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/permits/$permitId/materials'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePermitMaterial(
      int permitId, int materialId, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'PUT',
      Uri.parse('$baseUrl/api/permits/$permitId/materials/$materialId'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> deletePermitMaterial(int permitId, int materialId) async {
    await _sendApi(
      'DELETE',
      Uri.parse('$baseUrl/api/permits/$permitId/materials/$materialId'),
    );
  }

  Future<Map<String, dynamic>> addPermitProduct(
      int permitId, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/permits/$permitId/products'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updatePermitProduct(
      int permitId, int productId, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'PUT',
      Uri.parse('$baseUrl/api/permits/$permitId/products/$productId'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> deletePermitProduct(int permitId, int productId) async {
    await _sendApi(
      'DELETE',
      Uri.parse('$baseUrl/api/permits/$permitId/products/$productId'),
    );
  }

  Future<Map<String, dynamic>> getOwnCompany() async {
    final res = await _sendApi('GET', Uri.parse('$baseUrl/api/own-company'));
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createOwnCompany(
      Map<String, dynamic> data) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/own-company'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateOwnCompany(
      int id, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'PUT',
      Uri.parse('$baseUrl/api/own-company/$id'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> deleteOwnCompany(int id) async {
    await _sendApi('DELETE', Uri.parse('$baseUrl/api/own-company/$id'));
  }

  // CUSTOMS POSTS

  Future<List<Map<String, dynamic>>> getCustomsPosts() async {
    final res = await _sendApi('GET', Uri.parse('$baseUrl/api/customs-posts'));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body) as List);
  }

  Future<Map<String, dynamic>> createCustomsPost(
      Map<String, dynamic> data) async {
    final res = await _sendApi(
      'POST',
      Uri.parse('$baseUrl/api/customs-posts'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateCustomsPost(
      String code, Map<String, dynamic> data) async {
    final res = await _sendApi(
      'PUT',
      Uri.parse('$baseUrl/api/customs-posts/$code'),
      body: data,
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> deleteCustomsPost(String code) async {
    await _sendApi('DELETE', Uri.parse('$baseUrl/api/customs-posts/$code'));
  }

}
