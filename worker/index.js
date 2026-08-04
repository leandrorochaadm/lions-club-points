// Fallback de rota do PWA — a única linha de código de servidor do projeto.
//
// **Por que existe.** O Worker era só de assets, com
// `not_found_handling: "single-page-application"`, e isso bastava enquanto
// havia um aplicativo só. Passou a não bastar quando `/demo/` entrou como um
// segundo build dentro da mesma pasta: aquele modo serve **sempre** o
// `/index.html` da raiz, então recarregar `/demo/clube/participacoes` devolvia
// o aplicativo de produção no lugar da demonstração.
//
// Duas alternativas foram testadas contra o `wrangler dev` antes desta:
//
// - `_redirects` com `/demo/* /demo/index.html 200` — o Wrangler **descarta** a
//   regra ("Infinite loop detected"), porque o destino casa com o próprio
//   padrão de origem. Publicaria um `/demo` quebrado sem erro nenhum.
// - o mesmo apontando para um `/demo.html` fora do padrão — a Cloudflare corta
//   o `.html` do destino, o `/demo` resultante casa a regra de novo, e o
//   navegador entra em laço de 307.
//
// **Como funciona.** Sem `run_worker_first`, o Worker só é chamado para o que
// **não** é arquivo — `not_found_handling` está em `"none"` justamente para o
// caminho inexistente chegar aqui em vez de virar o index da raiz. Todo asset
// de verdade (`main.dart.js`, `assets/`, ícones), dos dois builds, continua
// sendo servido direto pela camada de assets, sem passar por este código.
export default {
  fetch(request, env) {
    const url = new URL(request.url);

    // `/demo` sem barra a própria Cloudflare já redireciona para `/demo/`; a
    // comparação está aqui para o caso de a requisição chegar mesmo assim.
    const isDemo = url.pathname === '/demo' || url.pathname.startsWith('/demo/');

    // O index de cada aplicativo, que é o que o go_router precisa para assumir
    // o roteamento no cliente. Serve o conteúdo sem mexer no endereço: o
    // caminho pedido continua na barra do navegador, e é ele que o roteador lê.
    return env.ASSETS.fetch(new URL(isDemo ? '/demo/' : '/', url.origin));
  },
};
