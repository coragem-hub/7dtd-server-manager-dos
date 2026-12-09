import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:sd_dos_dart/services/lang_service.dart';

class ProxyScriptGeneratorService {
  static Future<bool> gerarArquivoPython({
    required String sdtdHost,
    required int sdtdPort,
    required String sdtdPass,
    required String wsHost,
    required int wsPort,
    required String wsToken,
    required String nomeArquivo,
  }) async {
    final nomeFinal = nomeArquivo.trim().isEmpty
        ? "WebsocketsExample.py"
        : nomeArquivo.trim();

    final conteudoPy =
        '''import asyncio
import websockets
from urllib.parse import urlparse, parse_qs

# --- 7 DAYS TO DIE (TELNET) ---
SDTD_HOST = "$sdtdHost"
SDTD_PORT = $sdtdPort
SDTD_PASSWORD = "$sdtdPass"

# --- WEBSOCKET SERVER (UI BRIDGE) ---
WS_HOST = "$wsHost"
WS_PORT = $wsPort
WS_TOKEN = "$wsToken"

jogo_reader = None
jogo_writer = None
interfaces_conectadas = set()

async def conectar_ao_jogo():
    global jogo_reader, jogo_writer
    
    while True:
        try:
            print(f"${tr('proxy_script.py_connecting')}")
            jogo_reader, jogo_writer = await asyncio.open_connection(SDTD_HOST, SDTD_PORT)
            
            jogo_writer.write((SDTD_PASSWORD + "\\r\\n").encode('utf-8'))
            await jogo_writer.drain()
            await asyncio.sleep(0.6)
            
            if not jogo_reader.at_eof():
                await jogo_reader.read(4096)
                
            jogo_writer.write("logson\\r\\n".encode('utf-8'))
            await jogo_writer.drain()
            print("${tr('proxy_script.py_connected')}")
            
            buffer_residual = ""
            
            while True:
                dados = await jogo_reader.read(4096)
                if not dados:
                    break
                
                buffer_residual += dados.decode('utf-8', errors='ignore')
                linhas = buffer_residual.split("\\n")
                buffer_residual = linhas.pop()
                
                for linha_completa in linhas:
                    linha_limpa = linha_completa.strip()
                    if linha_limpa and interfaces_conectadas:
                        await asyncio.gather(
                            *[asyncio.create_task(cliente.send(linha_limpa)) for cliente in interfaces_conectadas],
                            return_exceptions=True
                        )
                    
        except Exception as e:
            print(f"${tr('proxy_script.py_conn_error')}")
            
        if jogo_writer:
            jogo_writer.close()
            try:
                await jogo_writer.wait_closed()
            except Exception:
                pass
        await asyncio.sleep(5)

async def gerenciar_interface(websocket):
    global jogo_writer
    
    url_info = urlparse(websocket.request.path)
    parametros = parse_qs(url_info.query)
    
    lista_token = parametros.get("token", [None])
    token_recebido = lista_token[0]
    
    if token_recebido != WS_TOKEN:
        print("${tr('proxy_script.py_blocked')}")
        await websocket.close(code=4001, reason="Authentication failed: Invalid Token")
        return

    interfaces_conectadas.add(websocket)
    print(f"${tr('proxy_script.py_client_connected')}")
    
    try:
        async for mensagem in websocket:
            comando = mensagem.strip()
            
            if jogo_writer and not jogo_writer.is_closing():
                print(f"${tr('proxy_script.py_cmd_injected')}")
                jogo_writer.write((comando + "\\r\\n").encode('utf-8'))
                await jogo_writer.drain()
            else:
                await websocket.send("${tr('proxy_script.py_err_not_connected')}")
                
    except websockets.exceptions.ConnectionClosed:
        pass
    finally:
        if websocket in interfaces_conectadas:
            interfaces_conectadas.remove(websocket)
        print(f"${tr('proxy_script.py_client_disconnected')}")

async def main():
    server = await websockets.serve(
        gerenciar_interface,
        WS_HOST,
        WS_PORT,
        ping_interval=10,
        ping_timeout=5,
    )
    print(f"${tr('proxy_script.py_listening')}")
    
    asyncio.create_task(conectar_ao_jogo())
    await server.wait_closed()

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        print("\\n${tr('proxy_script.py_stopped')}")
''';

    final uriDestino = await FilePicker.saveFile(
      dialogTitle: tr('netconfig.dialog_save_py'),
      fileName: nomeFinal.endsWith('.py') ? nomeFinal : '$nomeFinal.py',
      bytes: utf8.encode(conteudoPy),
    );
    return uriDestino != null;
  }

  static Future<bool> gerarArquivoBat({
    required String nomeArquivoPy,
    required bool usarCaminhoManual,
    required String caminhoPastaManual,
  }) async {
    final nomePy = nomeArquivoPy.trim().isEmpty
        ? "WebsocketsExample.py"
        : nomeArquivoPy.trim();
    final nomePyFinal = nomePy.endsWith('.py') ? nomePy : '$nomePy.py';

    String blocoDiretorio = 'cd /d "%~dp0"';
    if (usarCaminhoManual) {
      final pasta = caminhoPastaManual.trim();
      String comandoDrive = "";
      if (pasta.length >= 2 && pasta[1] == ':') {
        comandoDrive = "${pasta.substring(0, 2)}\n";
      }
      blocoDiretorio = '${comandoDrive}cd /d "$pasta"';
    }

    final conteudoBat =
        '''@echo off
title SD-DOS WebSocket Proxy Bridge
color 0A
$blocoDiretorio
echo ${tr('proxy_script.bat_starting')}
python "$nomePyFinal"
pause
''';

    final uriDestino = await FilePicker.saveFile(
      dialogTitle: tr('netconfig.dialog_save_bat'),
      fileName: 'IniciarProxy_SDDOS.bat',
      bytes: utf8.encode(conteudoBat),
    );
    return uriDestino != null;
  }
}
