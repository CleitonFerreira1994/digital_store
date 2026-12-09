class Produto {
  final int? id;
  final String nome;
  final String categoria;
  final double preco;

  Produto({
    this.id,
    required this.nome,
    required this.categoria,
    required this.preco,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
        'categoria': categoria,
        'preco': preco,
      };

  factory Produto.fromMap(Map<String, dynamic> map) => Produto(
        id: map['id'] as int?,
        nome: map['nome'] as String,
        categoria: (map['categoria'] as String?) ?? 'Geral',
        preco: (map['preco'] as num).toDouble(),
      );
}
