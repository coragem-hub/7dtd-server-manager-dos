import 'package:material_ui/material_ui.dart';

class FloatingWindow extends StatelessWidget {
  final String id;
  final String titulo;
  final Widget conteudo;
  final ValueNotifier<Offset> notifierPosicao;
  final Color corTema;
  final double larguraJanela;
  final double alturaJanela;
  final VoidCallback onFocar;
  final VoidCallback onMinimizar;
  final VoidCallback onFechar;

  const FloatingWindow({
    super.key,
    required this.id,
    required this.titulo,
    required this.conteudo,
    required this.notifierPosicao,
    this.corTema = const Color(0xFF39FF14),
    this.larguraJanela = 500.0,
    this.alturaJanela = 350.0,
    required this.onFocar,
    required this.onMinimizar,
    required this.onFechar,
  });

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.of(context).size.width;
    final ehCelular = larguraTela < 600;

    final larguraJanelaFinal = ehCelular ? larguraTela : larguraJanela;
    final alturaJanelaFinal = ehCelular
        ? (MediaQuery.of(context).size.height - 95)
        : alturaJanela;

    return ValueListenableBuilder<Offset>(
      key: ValueKey('janela_$id'),
      valueListenable: notifierPosicao,
      builder: (context, posicaoAtual, child) {
        return Positioned(
          top: ehCelular ? 45 : posicaoAtual.dy,
          left: ehCelular ? 0 : posicaoAtual.dx,
          child: Container(
            width: larguraJanelaFinal,
            height: alturaJanelaFinal,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(ehCelular ? 0 : 8),
              border: Border.all(
                color: corTema.withValues(alpha: 0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              children: [
                // Barra de título
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: ehCelular ? null : (_) => onFocar(),
                  onPanUpdate: ehCelular
                      ? null
                      : (detalhes) {
                          final tamanhoTela = MediaQuery.of(context).size;
                          final novaPosicao =
                              notifierPosicao.value + detalhes.delta;

                          final double minX = -(larguraJanelaFinal - 80.0);
                          final double maxX = tamanhoTela.width - 80.0;
                          const double minY = 38.0;
                          final double maxY = (tamanhoTela.height - 85.0).clamp(
                            minY,
                            double.infinity,
                          );

                          notifierPosicao.value = Offset(
                            novaPosicao.dx.clamp(minX, maxX),
                            novaPosicao.dy.clamp(minY, maxY),
                          );
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    color: corTema.withValues(alpha: 0.15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          titulo,
                          style: TextStyle(
                            color: corTema,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: onMinimizar,
                              child: const Icon(
                                Icons.remove,
                                color: Colors.amber,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: onFechar,
                              child: const Icon(
                                Icons.close,
                                color: Colors.red,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Conteúdo interno do app
                Expanded(
                  child: Listener(
                    onPointerDown: (_) => onFocar(),
                    child: conteudo,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
