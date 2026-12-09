class Pedido {
  final int? id;
  final int produtoId;
  final String cliente;
  final int quantidade;
  final String status;

  Pedido({
    this.id,
    required this.produtoId,
    required this.cliente,
    required this.quantidade,
    this.status = 'Pendente',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'produtoId': produtoId,
        'cliente': cliente,
        'quantidade': quantidade,
        'status': status,
      };

  factory Pedido.fromMap(Map<String, dynamic> map) => Pedido(
        id: map['id'] as int?,
        produtoId: map['produtoId'] as int,
        cliente: map['cliente'] as String,
        quantidade: map['quantidade'] as int,
        status: (map['status'] as String?) ?? 'Pendente',
      );
}
