import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../models/produto.dart';
import 'pedidos_screen.dart';

class ProdutosScreen extends StatefulWidget {
  const ProdutosScreen({super.key});

  @override
  State<ProdutosScreen> createState() => _ProdutosScreenState();
}

class _ProdutosScreenState extends State<ProdutosScreen> {
  final _db = DatabaseHelper.instance;
  final _buscaCtrl = TextEditingController();
  List<Produto> _produtos = [];
  String _termoBusca = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _carregarProdutos();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregarProdutos() async {
    setState(() => _loading = true);
    final dados = await _db.listarProdutos();
    if (!mounted) return;
    setState(() {
      _produtos = dados;
      _loading = false;
    });
  }

  List<Produto> get _produtosFiltrados {
    if (_termoBusca.trim().isEmpty) return _produtos;
    final q = _termoBusca.trim().toLowerCase();
    return _produtos.where((p) {
      return p.nome.toLowerCase().contains(q) ||
          p.categoria.toLowerCase().contains(q);
    }).toList();
  }

  double get _somaPrecos =>
      _produtos.fold(0.0, (acc, item) => acc + item.preco);

  Future<void> _abrirFormulario({Produto? produto}) async {
    final nomeCtrl = TextEditingController(text: produto?.nome ?? '');
    final categoriaCtrl = TextEditingController(text: produto?.categoria ?? '');
    final precoCtrl = TextEditingController(
      text: produto != null ? produto.preco.toStringAsFixed(2) : '',
    );
    final formKey = GlobalKey<FormState>();

    final salvo = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    produto == null ? 'Novo Produto' : 'Editar Produto',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nomeCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nome do produto',
                      prefixIcon: Icon(Icons.label_outline),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: categoriaCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe a categoria'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: precoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Preço unitário',
                      prefixText: 'R\$ ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final parsed = double.tryParse(
                        (v ?? '').replaceAll(',', '.').trim(),
                      );
                      if (parsed == null || parsed <= 0) {
                        return 'Informe um preço maior que zero';
                      }
                      return null;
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
                            final preco = double.parse(
                              precoCtrl.text.replaceAll(',', '.').trim(),
                            );
                            final item = Produto(
                              id: produto?.id,
                              nome: nomeCtrl.text.trim(),
                              categoria: categoriaCtrl.text.trim(),
                              preco: preco,
                            );
                            if (produto == null) {
                              await _db.inserirProduto(item);
                            } else {
                              await _db.atualizarProduto(item);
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
        );
      },
    );

    if (salvo == true) {
      await _carregarProdutos();
    }
  }

  Future<void> _excluirProduto(Produto produto) async {
    if (produto.id == null) return;
    final pedidosVinculados = await _db.listarPedidosPorProduto(produto.id!);
    if (!mounted) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Produto'),
        content: Text(
          pedidosVinculados.isEmpty
              ? 'Deseja remover "${produto.nome}" do catálogo?'
              : 'Excluir "${produto.nome}" também removerá ${pedidosVinculados.length} pedido(s) vinculado(s). Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _db.excluirProduto(produto.id!);
      await _carregarProdutos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lista = _produtosFiltrados;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo Produto'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _carregarProdutos,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ResumoCard(
                          titulo: 'Produtos',
                          valor: '${_produtos.length}',
                          icone: Icons.inventory_2_rounded,
                          corFundo: scheme.primaryContainer,
                          corIcone: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ResumoCard(
                          titulo: 'Soma Catálogo',
                          valor: 'R\$ ${_somaPrecos.toStringAsFixed(2)}',
                          icone: Icons.sell_rounded,
                          corFundo: scheme.secondaryContainer,
                          corIcone: scheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _buscaCtrl,
                    onChanged: (v) => setState(() => _termoBusca = v),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nome ou categoria...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _termoBusca.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _buscaCtrl.clear();
                                setState(() => _termoBusca = '');
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (lista.isEmpty)
                    _EstadoVazio(
                      icone: Icons.inventory_2_outlined,
                      titulo: _produtos.isEmpty
                          ? 'Nenhum produto cadastrado'
                          : 'Nenhum resultado encontrado',
                      subtitulo: _produtos.isEmpty
                          ? 'Adicione seu primeiro produto para começar a registrar pedidos.'
                          : 'Tente outro termo de busca ou limpe o filtro.',
                      acaoLabel: _produtos.isEmpty ? 'Cadastrar produto' : null,
                      onAcao: _produtos.isEmpty ? () => _abrirFormulario() : null,
                    )
                  else
                    ...lista.map((p) {
                      final inicial = p.nome.trim().isNotEmpty
                          ? p.nome.trim()[0].toUpperCase()
                          : 'P';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: scheme.primaryContainer,
                                  child: Text(
                                    inicial,
                                    style: TextStyle(
                                      color: scheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.nome,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: scheme.surfaceContainerHigh,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              p.categoria,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            'R\$ ${p.preco.toStringAsFixed(2)}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: scheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  tooltip: 'Pedidos deste produto',
                                  icon: const Icon(
                                    Icons.receipt_long_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PedidosScreen(
                                          produtoFiltro: p,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  tooltip: 'Editar',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _abrirFormulario(produto: p),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  tooltip: 'Excluir',
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                    color: scheme.error,
                                  ),
                                  onPressed: () => _excluirProduto(p),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

class _ResumoCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icone;
  final Color corFundo;
  final Color corIcone;

  const _ResumoCard({
    required this.titulo,
    required this.valor,
    required this.icone,
    required this.corFundo,
    required this.corIcone,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: corFundo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icone, color: corIcone, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    valor,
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
    );
  }
}

class _EstadoVazio extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final String? acaoLabel;
  final VoidCallback? onAcao;

  const _EstadoVazio({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    this.acaoLabel,
    this.onAcao,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        child: Column(
          children: [
            Icon(icone, size: 44, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              titulo,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              subtitulo,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            if (acaoLabel != null && onAcao != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAcao,
                icon: const Icon(Icons.add),
                label: Text(acaoLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


