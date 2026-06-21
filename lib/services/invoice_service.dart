import 'api_client.dart';

class InvoiceService {
  InvoiceService(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> getInvoices() => _client.get('/invoices');

  Future<Map<String, dynamic>> getMyInvoices() => _client.get('/tenant/invoices');

  Future<Map<String, dynamic>> createInvoice({
    required int roomId,
    required int tenantId,
    required num amount,
    required String month,
    String? status,
  }) {
    return _client.post(
      '/invoices',
      body: {
        'room_id': roomId,
        'tenant_id': tenantId,
        'amount': amount,
        'month': month,
        if (status != null) 'status': status,
      },
    );
  }

  Future<Map<String, dynamic>> markPaid(int id) => _client.put('/invoices/$id/pay');

  Future<Map<String, dynamic>> markAsPaid(int id) => markPaid(id);

  Future<Map<String, dynamic>> payInvoice(int id) => _client.post('/tenant/invoices/$id/pay');
}