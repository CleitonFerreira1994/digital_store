import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../models/pedido.dart';
import '../models/produto.dart';

class PedidosScreen extends StatefulWidget {
  final Produto? produtoFiltro;
  final int? produtoIdFiltro;

  const PedidosScreen({
    super.key,
    this.produtoFiltro,
    this.produtoIdFiltro,
  });

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> {
  final _db = DatabaseHelper.instance;
  List<Pedido> _pedidos = [];
  List<Produto> _produtos = [];
  Map<int, Produto> _mapaProdutos = {};
  Produto? _produtoAtivoFiltro;
  String _filtroStatus = 'Todos';
  bool _loading = true;

  static const _statusOpcoes = ['Pendente', 'Pago', 'Enviado', 'Cancelado'];
  static const _filtrosStatus = [
    'Todos',
    'Pendente',
    'Pago',
    'Enviado',
    'Cancelado',
  ];

  int? get _idFiltroEfetivo =>
      widget.produtoFiltro?.id ?? widget.produtoIdFiltro;

  @override
  void initState() {
    super.initState();
    _produtoAtivoFiltro = widget.produtoFiltro;
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    setState(() => _loading = true);
    final produtos = await _db.listarProdutos();
    final mapaProdutos = {
      for (final p in produtos)
        if (p.id != null) p.id!: p,
    };

    final idFiltro = _idFiltroEfetivo;
    Produto? produtoFiltroResolvido = widget.produtoFiltro;
    if (produtoFiltroResolvido == null && idFiltro != null) {
      produtoFiltroResolvido =
          mapaProdutos[idFiltro] ?? await _db.buscarProdutoPorId(idFiltro);
    }

    final pedidos = idFiltro != null
        ? await _db.listarPedidosPorProduto(idFiltro)
        : await _db.listarTodosPedidos();

    if (!mounted) return;
    setState(() {
      _produtos = produtos;
      _mapaProdutos = mapaProdutos;
      _produtoAtivoFiltro = produtoFiltroResolvido;
      _pedidos = pedidos;
      _loading = false;
    });
  }

  List<Pedido> get _pedidosFiltrados {
    if (_filtroStatus == 'Todos') return _pedidos;
    return _pedidos.where((p) => p.status == _filtroStatus).toList();
  }

  double get _valorTotalPedidos => _pedidos.fold(0.0, (acc, p) {
        final prod = _mapaProdutos[p.produtoId];
        if (prod == null) return acc;
        return acc + (prod.preco * p.quantidade);
      });

  Color _corStatus(String status) {
    switch (status) {
      case 'Pago':
        return Colors.green.shade700;
      case 'Enviado':
        return Colors.blue.shade700;
      case 'Cancelado':
        return Colors.red.shade700;
      default:
        return Colors.amber.shade800;
    }
  }

  Future<void> _abrirFormulario({Pedido? pedido}) async {
    if (_produtos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Cadastre ao menos um produto antes de registrar um pedido.'),
        ),
      );
      return;
    }

    int produtoSelecionadoId = pedido?.produtoId ??
        _produtoAtivoFiltro?.id ??
        _idFiltroEfetivo ??
        _produtos.first.id!;
    String statusSelecionado = pedido?.status ?? _statusOpcoes.first;
    final clienteCtrl = TextEditingController(text: pedido?.cliente ?? '');
    final qtdCtrl = TextEditingController(
      text: (pedido?.quantidade ?? 1).toString(),
    );
    final formKey = GlobalKey<FormState>();

    final salvo = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      pedido == null ? 'Novo Pedido' : 'Editar Pedido',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: produtoSelecionadoId,
                      decoration: const InputDecoration(
                        labelText: 'Produto',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                      items: _produtos
                          .where((p) => p.id != null)
                          .map(
                            (p) => DropdownMenuItem<int>(
                              value: p.id!,
                              child: Text(
                                '${p.nome} (R\$ ${p.preco.toStringAsFixed(2)})',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => produtoSelecionadoId = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: clienteCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Cliente',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Informe o cliente'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: qtdCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Quantidade',
                        prefixIcon: Icon(Icons.numbers),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final qtd = int.tryParse((v ?? '').trim());
                        if (qtd == null || qtd <= 0) {
                          return 'Informe uma quantidade válida';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: statusSelecionado,
                      decoration: const InputDecoration(
                        labelText: 'Status do pedido',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      items: _statusOpcoes
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s,
                              child: Text(s),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => statusSelecionado = val);
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              if (!formKey.currentState!.validate()) return;
                              final item = Pedido(
                                id: pedido?.id,
                                produtoId: produtoSelecionadoId,
                                cliente: clienteCtrl.text.trim(),
                                quantidade: int.parse(qtdCtrl.text.trim()),
                                status: statusSelecionado,
                              );
                              if (pedido == null) {
                                await _db.inserirPedido(item);
                              } else {
                                await _db.atualizarPedido(item);
                              }
                              if (!context.mounted) return;
                              Navigator.pop(context, true);
                            },
                            icon: const Icon(Icons.check),
                            label: const Text('Salvar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (salvo == true) {
      await _carregarDados();
    }
  }

  Future<void> _excluirPedido(Pedido pedido) async {
    if (pedido.id == null) return;
    await _db.excluirPedido(pedido.id!);
    await _carregarDados();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isFiltered =
        _produtoAtivoFiltro != null || _idFiltroEfetivo != null;
    final tituloFiltro =
        _produtoAtivoFiltro?.nome ?? 'Produto #$_idFiltroEfetivo';
    final lista = _pedidosFiltrados;

    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _carregarDados,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.receipt_long_rounded,
                                  color: scheme.onPrimaryContainer,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pedidos',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_pedidos.length}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: scheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.attach_money_rounded,
                                  color: scheme.onTertiaryContainer,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Volume Total',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'R\$ ${_valorTotalPedidos.toStringAsFixed(2)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filtrosStatus.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final status = _filtrosStatus[index];
                      final selecionado = _filtroStatus == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: selecionado,
                        onSelected: (_) =>
                            setState(() => _filtroStatus = status),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                if (lista.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 36,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 44,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Nenhum pedido por aqui',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _pedidos.isEmpty
                                ? 'Crie um pedido vinculando a um produto do catálogo.'
                                : 'Não há pedidos com status "$_filtroStatus".',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          if (_pedidos.isEmpty && _produtos.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => _abrirFormulario(),
                              icon: const Icon(Icons.add),
                              label: const Text('Novo pedido'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                else
                  ...lista.map((pedido) {
                    final produto = _mapaProdutos[pedido.produtoId];
                    final nomeProduto =
                        produto?.nome ?? 'Produto #${pedido.produtoId}';
                    final total = produto != null
                        ? produto.preco * pedido.quantidade
                        : null;
                    final corStatus = _corStatus(pedido.status);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      pedido.cliente,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: corStatus.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      pedido.status,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: corStatus,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$nomeProduto • Qtd: ${pedido.quantidade}',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  if (total != null)
                                    Text(
                                      'Total: R\$ ${total.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Editar',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () =>
                                        _abrirFormulario(pedido: pedido),
                                  ),
                                  IconButton(
                                    tooltip: 'Excluir',
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: scheme.error,
                                    ),
                                    onPressed: () => _excluirPedido(pedido),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );

    if (isFiltered) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Pedidos: $tituloFiltro'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _abrirFormulario(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Novo Pedido'),
        ),
        body: body,
      );
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo Pedido'),
      ),
      body: body,
    );
  }
}

