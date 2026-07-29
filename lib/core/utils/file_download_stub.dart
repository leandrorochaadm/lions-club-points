/// Fora da web não há download de arquivo pelo navegador.
///
/// O alvo do projeto é web; este arquivo existe para que os testes, que rodam
/// na VM, compilem.
void downloadTextFile({
  required String fileName,
  required String content,
  String mimeType = 'text/plain',
}) {}
