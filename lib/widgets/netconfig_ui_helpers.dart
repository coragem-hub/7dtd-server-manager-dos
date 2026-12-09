import 'package:material_ui/material_ui.dart';
import 'package:sd_dos_dart/services/lang_service.dart';

class NetConfigUiHelpers {
  static const Color corDestaque = Color(0xFF38BDF8);
  static const Color corInputFundo = Color(0xFF0D1B2A);

  static Widget buildIconeAjuda(
    BuildContext context, {
    required String titulo,
    required String mensagem,
  }) {
    return Tooltip(
      message: mensagem,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      textStyle: const TextStyle(fontSize: 12, color: Colors.white),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: corDestaque.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: const Color(0xFF1A1A1A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: corDestaque.withValues(alpha: 0.5)),
              ),
              title: Row(
                children: [
                  const Icon(Icons.info_outline, color: corDestaque, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      titulo,
                      style: const TextStyle(
                        color: corDestaque,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: Text(
                mensagem,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    tr('netconfig.btn_understood'),
                    style: const TextStyle(
                      color: corDestaque,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            Icons.help_outline,
            size: 15,
            color: corDestaque.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }

  static Widget buildBotaoAba({
    required bool ativo,
    required IconData icone,
    required String titulo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: ativo
              ? corDestaque.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: ativo ? corDestaque : Colors.white24,
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(icone, size: 13, color: ativo ? corDestaque : Colors.white54),
            const SizedBox(width: 4),
            Text(
              titulo,
              style: TextStyle(
                color: ativo ? corDestaque : Colors.white54,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget buildCampoTexto({
    required TextEditingController controller,
    required String label,
    bool oculto = false,
    bool tecladoNumerico = false,
    VoidCallback? onAlternarVisibilidade,
  }) {
    return TextField(
      controller: controller,
      obscureText: oculto,
      keyboardType: tecladoNumerico ? TextInputType.number : TextInputType.text,
      style: const TextStyle(
        color: Colors.white,
        fontFamily: 'CustomFontA',
        fontSize: 12,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: corDestaque.withValues(alpha: 0.7),
          fontSize: 11,
        ),
        isDense: true,
        filled: true,
        fillColor: corInputFundo,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: corDestaque.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: corDestaque.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: corDestaque),
        ),
        suffixIcon: onAlternarVisibilidade != null
            ? IconButton(
                icon: Icon(
                  oculto ? Icons.visibility_off : Icons.visibility,
                  color: corDestaque.withValues(alpha: 0.7),
                  size: 16,
                ),
                tooltip: oculto
                    ? tr('netconfig.tooltip_show')
                    : tr('netconfig.tooltip_hide'),
                onPressed: onAlternarVisibilidade,
              )
            : null,
      ),
    );
  }
}
