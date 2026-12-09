import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/models/jogador_status.dart';
import 'package:sd_dos_dart/services/lang_service.dart';

class ZorkutSidebar extends StatelessWidget {
  final String nomeBot;
  final List<JogadorStatus> jogadoresOnline;
  final List<JogadorStatus> jogadoresInativos;
  final bool exibirInativos;
  final VoidCallback onAlternarInativos;
  final VoidCallback onAbrirPerfilBot;
  final ValueChanged<JogadorStatus> onAbrirPerfilJogador;

  const ZorkutSidebar({
    super.key,
    required this.nomeBot,
    required this.jogadoresOnline,
    required this.jogadoresInativos,
    required this.exibirInativos,
    required this.onAlternarInativos,
    required this.onAbrirPerfilBot,
    required this.onAbrirPerfilJogador,
  });

  static const Color _corDestaque = Color(0xFFD580FF);
  static const Color _corInputFundo = Color(0xFF1E0E33);
  static const Color _corLateral = Color(0xFF180B2B);

  String _formatarDataCurta(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return "$d/$m $h:$min";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 165,
      decoration: BoxDecoration(
        color: _corLateral,
        border: Border(
          left: BorderSide(color: _corDestaque.withValues(alpha: 0.15)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 28,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            color: _corInputFundo,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr(
                    'zorkut.online_header',
                    args: {'count': '${jogadoresOnline.length}'},
                  ),
                  style: const TextStyle(
                    color: _corDestaque,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                InkWell(
                  onTap: onAlternarInativos,
                  borderRadius: BorderRadius.circular(3),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: exibirInativos
                          ? Colors.amberAccent.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: exibirInativos
                            ? Colors.amberAccent
                            : Colors.white24,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      tr(
                        'zorkut.off_header',
                        args: {'count': '${jogadoresInativos.length}'},
                      ),
                      style: TextStyle(
                        color: exibirInativos
                            ? Colors.amberAccent
                            : Colors.white54,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                // ITEM 0: BOT ADM
                InkWell(
                  onTap: onAbrirPerfilBot,
                  hoverColor: _corDestaque.withValues(alpha: 0.1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _corDestaque.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.smart_toy,
                              color: Color(0xFF39FF14),
                              size: 11,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                nomeBot,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF39FF14),
                                  fontSize: 11,
                                  fontFamily: 'CustomFontA',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 16, top: 1),
                          child: Text(
                            tr('zorkut.bot_subtitle'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                              fontSize: 9,
                              fontFamily: 'CustomFontA',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // JOGADORES ONLINE
                ...jogadoresOnline.map((player) {
                  return InkWell(
                    onTap: () => onAbrirPerfilJogador(player),
                    hoverColor: _corDestaque.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF39FF14),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  player.nome,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontFamily: 'CustomFontA',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 12, top: 1),
                            child: Text(
                              tr(
                                'zorkut.player_stats',
                                args: {
                                  'level': '${player.level}',
                                  'ping': '${player.ping}',
                                },
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 9,
                                fontFamily: 'CustomFontA',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                // JOGADORES INATIVOS
                if (exibirInativos && jogadoresInativos.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    color: Colors.black26,
                    child: Text(
                      tr('zorkut.inactive_section'),
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...jogadoresInativos.map((player) {
                    return InkWell(
                      onTap: () => onAbrirPerfilJogador(player),
                      hoverColor: _corDestaque.withValues(alpha: 0.08),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Colors.grey,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    player.nome,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 10.5,
                                      fontFamily: 'CustomFontA',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 12, top: 1),
                              child: Text(
                                tr(
                                  'zorkut.last_seen',
                                  args: {
                                    'date': _formatarDataCurta(
                                      player.ultimoLogin,
                                    ),
                                  },
                                ),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  fontSize: 8.5,
                                  fontFamily: 'CustomFontA',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
