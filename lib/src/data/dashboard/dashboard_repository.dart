import '../../domain/dashboard_summary.dart';
import '../mailbox/mailbox_repository.dart';
import '../purchase_orders/purchase_order_repository.dart';
import '../../domain/purchase_order_filters.dart';

class DashboardRepository {
  DashboardRepository({
    required this._mailboxRepository,
    required this._purchaseOrderRepository,
  });

  final MailboxRepository _mailboxRepository;
  final PurchaseOrderRepository _purchaseOrderRepository;

  Future<DashboardSummary> fetchSummary({
    required String authToken,
  }) async {
    final futures = await Future.wait<dynamic>([
      _mailboxRepository.fetchMessagesPage(authToken: authToken),
      _purchaseOrderRepository.fetchPurchaseOrdersPage(
        authToken: authToken,
        filters: const PurchaseOrderFilters(
          statuses: <String>['confirmed'],
        ),
      ),
      _purchaseOrderRepository.fetchPurchaseOrdersPage(
        authToken: authToken,
        filters: const PurchaseOrderFilters(
          statuses: <String>['created', 'sent'],
        ),
      ),
    ]);

    final mailboxPage = futures[0] as MailboxPage;
    final confirmedOrdersPage = futures[1] as PurchaseOrderPage;
    final createdAndSentPage = futures[2] as PurchaseOrderPage;

    return DashboardSummary(
      confirmedOrders: confirmedOrdersPage.count,
      createdAndSentOrders: createdAndSentPage.count,
      totalMessages: mailboxPage.count,
      activeWarehouses: 0,
    );
  }
}
