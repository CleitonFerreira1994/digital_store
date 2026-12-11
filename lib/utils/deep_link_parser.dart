import '../data/database_helper.dart';

enum DeepLinkTab { produtos, pedidos }

class DeepLinkTarget {
  final DeepLinkTab tab;
  final int? produtoIdFiltro;

  const DeepLinkTarget({
    required this.tab,
    this.produtoIdFiltro,
  });
}

class DeepLinkParser {
  static Future<DeepLinkTarget?> parse(Uri? uri) async {
    if (uri == null) return null;
    if (uri.scheme != 'digitalstore' || uri.host != 'app') {
      return null;
    }

    final segmento = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.first.toLowerCase()
        : 'produtos';

    if (segmento == 'pedidos') {
      final rawId = uri.queryParameters['produtoId'];
      final parsedId = rawId != null ? int.tryParse(rawId) : null;

      if (parsedId != null && parsedId > 0) {
        final produto =
            await DatabaseHelper.instance.buscarProdutoPorId(parsedId);
        if (produto != null) {
          return DeepLinkTarget(
            tab: DeepLinkTab.pedidos,
            produtoIdFiltro: parsedId,
          );
        }
      }

      return const DeepLinkTarget(tab: DeepLinkTab.pedidos);
    }

    return const DeepLinkTarget(tab: DeepLinkTab.produtos);
  }
}
