// Fallback de rota do PWA — a única linha de código de servidor do projeto.
//
// **Por que existe.** O go_router usa `usePathUrlStrategy()`: `/c/modelo-7k2m`
// é um caminho de verdade, e no servidor não há arquivo nele. Recarregar uma
// tela precisa devolver o `/index.html`, para o roteador assumir no cliente.
//
// **Como funciona.** Sem `run_worker_first`, o Worker só é chamado para o que
// **não** é arquivo (`not_found_handling` está em `"none"`). Todo asset de
// verdade (`main.dart.js`, `assets/`, ícones) é servido direto pela camada de
// assets, sem passar por este código.
export default {
  fetch(request, env) {
    const url = new URL(request.url);

    // Serve o index sem mexer no endereço: o caminho pedido continua na barra
    // do navegador, e é ele que o roteador lê.
    return env.ASSETS.fetch(new URL('/', url.origin));
  },
};
