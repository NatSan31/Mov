import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/mercado_pago_service.dart';
import '../../core/services/pdf_receipt_service.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/mercado_pago_sandbox_dialog.dart';
import 'order_detail_screen.dart';

enum OrdersFilter { all, shop, subscriptions }

class _OrdersHistoryState extends ChangeNotifier {
  final String userId;
  final TextEditingController searchController = TextEditingController();

  OrdersFilter filter = OrdersFilter.all;
  bool sortByAmountDesc = false;
  bool showLiveApiTab = false;

  bool isLoadingApi = false;
  bool hasLiveToken = false;
  List<MercadoPagoApiTransaction> apiTransactions = [];
  String? apiError;

  _OrdersHistoryState({required this.userId}) {
    searchController.addListener(notifyListeners);
    loadSandboxApiTransactions();
  }

  void setFilter(OrdersFilter newFilter) {
    filter = newFilter;
    notifyListeners();
  }

  void toggleSort() {
    sortByAmountDesc = !sortByAmountDesc;
    notifyListeners();
  }

  void setShowLiveApiTab(bool value) {
    showLiveApiTab = value;
    notifyListeners();
    if (value) {
      loadSandboxApiTransactions();
    }
  }

  Future<void> loadSandboxApiTransactions() async {
    isLoadingApi = true;
    apiError = null;
    notifyListeners();

    final service = MercadoPagoService();
    hasLiveToken = await service.hasLiveSandboxToken();
    if (!hasLiveToken) {
      apiTransactions = [];
      isLoadingApi = false;
      notifyListeners();
      return;
    }

    try {
      // Sincronizar automáticamente hacia el perfil en Firestore cualquier pago nuevo de Mercado Pago
      await service.syncMercadoPagoPaymentsToUserProfile(userId);
      apiTransactions = await service.fetchRecentSandboxPayments(limit: 25);
    } catch (e) {
      apiError = 'No se pudieron consultar las transacciones: $e';
    }

    isLoadingApi = false;
    notifyListeners();
  }

  List<OrderModel> applyFilters(List<OrderModel> source) {
    final q = searchController.text.trim().toLowerCase();
    final filtered = source.where((o) {
      if (filter == OrdersFilter.shop && o.isSubscription) return false;
      if (filter == OrdersFilter.subscriptions && !o.isSubscription) return false;

      if (q.isEmpty) return true;
      final matchesId = o.id.toLowerCase().contains(q) || o.displayOperationId.toLowerCase().contains(q);
      final matchesBrand = o.paymentCardBrand.toLowerCase().contains(q) ||
          (o.paymentMethodLabel?.toLowerCase().contains(q) ?? false);
      final matchesItem = o.items.any((it) => it.product.name.toLowerCase().contains(q));
      return matchesId || matchesBrand || matchesItem;
    }).toList();

    if (sortByAmountDesc) {
      filtered.sort((a, b) => b.total.compareTo(a.total));
    } else {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return filtered;
  }

  @override
  void dispose() {
    searchController.removeListener(notifyListeners);
    searchController.dispose();
    super.dispose();
  }
}

class OrdersHistoryScreen extends StatelessWidget {
  const OrdersHistoryScreen({super.key});

  static const Color mpBlue = Color(0xFF009EE3);
  static const Color mpGreen = Color(0xFF00A650);

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().currentUser?.uid ?? '';
    return ChangeNotifierProvider(
      create: (_) => _OrdersHistoryState(userId: uid),
      child: const _OrdersHistoryBody(),
    );
  }
}

class _OrdersHistoryBody extends StatelessWidget {
  const _OrdersHistoryBody();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<_OrdersHistoryState>();
    final user = context.watch<AuthProvider>().currentUser;
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Compras y Pagos'),
        actions: [
          IconButton(
            icon: Icon(
              state.hasLiveToken ? Icons.verified_outlined : Icons.vpn_key_outlined,
              color: state.hasLiveToken ? OrdersHistoryScreen.mpGreen : OrdersHistoryScreen.mpBlue,
            ),
            tooltip: 'Configurar Mercado Pago Developers Sandbox',
            onPressed: () async {
              final changed = await showMercadoPagoSandboxDialog(context);
              if (changed == true) {
                state.loadSandboxApiTransactions();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Switch entre Mis Compras (FitPulse) y Transacciones API Mercado Pago Developers
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => state.setShowLiveApiTab(false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: !state.showLiveApiTab ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'MIS COMPRAS & PDF',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: !state.showLiveApiTab ? Colors.white : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => state.setShowLiveApiTab(true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: state.showLiveApiTab ? OrdersHistoryScreen.mpBlue : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cloud_sync_outlined,
                              size: 14,
                              color: state.showLiveApiTab ? Colors.white : Colors.grey,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'MERCADO PAGO API',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: state.showLiveApiTab ? Colors.white : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: state.showLiveApiTab
                ? _buildLiveMercadoPagoApiView(context, state, isHorizontal)
                : _buildFirestoreOrdersView(context, state, user?.uid ?? '', user?.displayName ?? 'Atleta FitPulse',
                    user?.email ?? 'cliente@fitpulse.club', isHorizontal),
          ),
        ],
      ),
    );
  }

  Widget _buildFirestoreOrdersView(
    BuildContext context,
    _OrdersHistoryState state,
    String uid,
    String buyerName,
    String buyerEmail,
    bool isHorizontal,
  ) {
    return StreamBuilder<List<OrderModel>>(
      stream: FirebaseService().streamUserOrders(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final allOrders = snapshot.data ?? [];
        final filteredOrders = state.applyFilters(allOrders);
        final totalSpentMxn = allOrders.fold<double>(0.0, (s, o) => s + o.effectiveAmountMxn);
        final totalItems = allOrders.fold<int>(
          0,
          (s, o) => s + o.items.fold<int>(0, (acc, it) => acc + it.quantity),
        );

        return Column(
          children: [
            // Resumen KPI interactivo + Buscador y Filtros
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _kpiTile('Compras', '${allOrders.length}', Icons.shopping_bag_outlined, AppColors.primary)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _kpiTile(
                          'Invertido',
                          '\$${totalSpentMxn.toStringAsFixed(0)} MXN',
                          Icons.payments_outlined,
                          OrdersHistoryScreen.mpGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: _kpiTile('Artículos', '$totalItems', Icons.inventory_2_outlined, OrdersHistoryScreen.mpBlue)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: TextField(
                            controller: state.searchController,
                            decoration: InputDecoration(
                              hintText: 'Buscar por producto, folio o tarjeta...',
                              prefixIcon: const Icon(Icons.search, size: 18),
                              suffixIcon: state.searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 16),
                                      onPressed: () => state.searchController.clear(),
                                    )
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: state.toggleSort,
                        tooltip: state.sortByAmountDesc ? 'Ordenado por mayor monto' : 'Ordenado por fecha reciente',
                        icon: Icon(state.sortByAmountDesc ? Icons.attach_money : Icons.schedule, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('Todas (${allOrders.length})', state.filter == OrdersFilter.all, () => state.setFilter(OrdersFilter.all)),
                        const SizedBox(width: 8),
                        _filterChip('Pro Shop', state.filter == OrdersFilter.shop, () => state.setFilter(OrdersFilter.shop)),
                        const SizedBox(width: 8),
                        _filterChip('Membresías', state.filter == OrdersFilter.subscriptions, () => state.setFilter(OrdersFilter.subscriptions)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Lista / Grid de Compras interactivas con botón directo de PDF
            Expanded(
              child: filteredOrders.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No se encontraron compras con el filtro seleccionado.',
                          style: TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : isHorizontal
                      ? GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 2.25,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: filteredOrders.length,
                          itemBuilder: (context, idx) => _buildOrderCard(
                            context,
                            filteredOrders[idx],
                            buyerName,
                            buyerEmail,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredOrders.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, idx) => _buildOrderCard(
                            context,
                            filteredOrders[idx],
                            buyerName,
                            buyerEmail,
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order, String buyerName, String buyerEmail) {
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt);
    final firstItemTitle = order.items.isNotEmpty
        ? order.items.first.product.name
        : (order.isSubscription ? 'Membresía FitPulse' : 'Pedido Pro Shop');
    final extraCount = order.items.length > 1 ? ' +${order.items.length - 1} más' : '';

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: (order.isSubscription ? AppColors.primary : OrdersHistoryScreen.mpBlue).withOpacity(0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: (order.isSubscription ? AppColors.primary : OrdersHistoryScreen.mpBlue).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    order.isSubscription ? Icons.card_membership : Icons.shopping_bag_outlined,
                    color: order.isSubscription ? AppColors.primary : OrdersHistoryScreen.mpBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$firstItemTitle$extraCount',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Op #${order.displayOperationId} • $dateStr',
                        style: const TextStyle(color: Colors.grey, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Descargar PDF',
                  icon: const Icon(Icons.picture_as_pdf, color: AppColors.primaryLight, size: 22),
                  onPressed: () {
                    PdfReceiptService().openPdfPreviewScreen(
                      context,
                      order: order,
                      buyerName: buyerName,
                      buyerEmail: buyerEmail,
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: OrdersHistoryScreen.mpGreen.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          order.status,
                          style: const TextStyle(color: Colors.greenAccent, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${order.paymentCardBrand} •••• ${order.paymentLast4}',
                          style: const TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$${order.effectiveAmountMxn.toStringAsFixed(2)} MXN',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: OrdersHistoryScreen.mpGreen),
                    ),
                    const Text(
                      'Ver detalle →',
                      style: TextStyle(color: OrdersHistoryScreen.mpBlue, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMercadoPagoApiView(BuildContext context, _OrdersHistoryState state, bool isHorizontal) {
    if (state.isLoadingApi) {
      return const Center(child: CircularProgressIndicator(color: OrdersHistoryScreen.mpBlue));
    }

    if (!state.hasLiveToken) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: OrdersHistoryScreen.mpBlue.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.vpn_key_outlined, color: OrdersHistoryScreen.mpBlue, size: 42),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Conecta tu Mercado Pago Developers Sandbox',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ingresa tu Access Token de Prueba (TEST-...) para sincronizar en vivo todas las operaciones de tu cuenta de Mercado Libre / Mercado Pago Developers.',
                  style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrdersHistoryScreen.mpBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.key),
                  label: const Text('CONFIGURAR ACCESS TOKEN SANDBOX', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  onPressed: () async {
                    final ok = await showMercadoPagoSandboxDialog(context);
                    if (ok == true) {
                      state.loadSandboxApiTransactions();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.apiTransactions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 54, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(
                'Tu cuenta Sandbox de Mercado Pago aún no registra transacciones.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Realiza una compra usando "Checkout Pro Web (Sandbox)" para verla reflejada aquí en tiempo real.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: state.loadSandboxApiTransactions,
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar desde API'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: state.loadSandboxApiTransactions,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.apiTransactions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, idx) {
          final tx = state.apiTransactions[idx];
          final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(tx.dateCreated);
          final isApproved = tx.status == 'approved';

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (isApproved ? OrdersHistoryScreen.mpGreen : Colors.orangeAccent).withOpacity(0.4),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (isApproved ? OrdersHistoryScreen.mpGreen : Colors.orangeAccent).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isApproved ? Icons.check_circle : Icons.hourglass_bottom,
                    color: isApproved ? OrdersHistoryScreen.mpGreen : Colors.orangeAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.description,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'MP ID #${tx.id} • ${tx.paymentMethodId} •••• ${tx.last4} (${tx.installments}x)',
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      Text(
                        '$dateStr • Estado: ${tx.status.toUpperCase()}',
                        style: const TextStyle(color: Colors.grey, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                Text(
                  '\$${tx.amount.toStringAsFixed(2)} ${tx.currencyId}',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: OrdersHistoryScreen.mpGreen),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _kpiTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: selected ? Colors.white : null),
      ),
      selected: selected,
      selectedColor: AppColors.primary,
      onSelected: (_) => onTap(),
    );
  }
}
