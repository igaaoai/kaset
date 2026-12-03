# Kaset fork (igaaoai)

A personal fork of [sozercan/kaset](https://github.com/sozercan/kaset), built locally and installed on one Mac.

## What's different

- **Next track starts while the window is hidden.** Upstream issue: [sozercan/kaset#653](https://github.com/sozercan/kaset/issues/653). WebKit doesn't start, or immediately pauses, a newly loaded track's media while the window is hidden or occluded. A native `evaluateJavaScript` `play()` still works in that state. `PlayerService+AutoplayStallRecovery.swift` treats a track as stalled when:
  - playback should be running,
  - there's no explicit pause, stop or ad,
  - and the track hasn't reached 3 s.

  It then requests native playback at 1.5, 3, 6 and 12 s. It's triggered after a full page load, after an unexpected early pause (at most twice per track occurrence), and when the app becomes active. A mid-song pause, such as unplugging headphones, is never resumed.
- **Lighter.**
  - No Liquid Glass is interactive anywhere, and `compatGlass` no longer takes an `interactive` flag. The interactive "flex" effect kept running after a hover and forced a full-window layout every frame: 35–50% CPU on the large containers, and still ~35% from the small controls (carousel arrows, volume popup, mini player, chapter markers) with playback paused.
  - The queue is no longer copied on every bridge message.
  - While the page is hidden, bridge updates are throttled to every 5 s (full rate at the start and end of a track) and lyrics polling slows down.
  - Ad detection on DOM mutations is debounced.
  - Audio quality is reapplied only when the video element changes. It used to rely on `requestAnimationFrame`, which never fires while hidden.
  - Up Next injection is skipped while hidden and retried when the app comes back.
- **More reliable.**
  - A mid-track stall watchdog requests play after 20 s, and reloads at the same position after 45 s once there's network.
  - A track that never starts is skipped after recovery is exhausted.
  - YouTube Music's activity timestamp stays fresh, and its "still listening" prompt is confirmed only while playback is wanted.
  - The playback page is recycled with a full load after 90 minutes, at the next track change.
- **Visual polish.**
  - YouTube cards keep a consistent 16:9 size, and player bar icons show tooltips.
  - The song title area grows on wide windows, and the queue panel uses the same glass as the other panels.
  - Empty states use `ContentUnavailableView`.
  - Now Playing has larger type and a backdrop cross-fade, and respects Reduce Motion.
  - Album and playlist headers have larger artwork with a shadow, a large title and the playlist description, plus a **Shuffle** button.
- **Menu bar controls** (Settings → Music → Show in Menu Bar, on by default): the current track, Play/Pause, Next, Previous, Like, Open Kaset and Quit Kaset. Strings are translated into all 18 locales.
- **Diagnostics.** The log now shows why router navigation falls back to a full page load, and why Up Next injection fails.
- **API explorer reads the fork's session.** `swift run api-explorer` also looks for the cookie backup in the `com.igaaoai.Kaset` (and `.debug`) containers, before the upstream ones.
- **Local build without a Developer ID** (`Scripts/build-fork.sh`):
  - It uses its own bundle ID (`com.igaaoai.Kaset`), so it never shares a container, settings or session with the upstream app.
  - It's signed ad hoc. Sandboxed ad-hoc builds hang in the Keychain, so it's compiled with `KASET_LOCAL_COOKIE_STORAGE`. The auth-cookie backup then lives in the app container (`Application Support/Kaset/cookies.dat`, mode 0600) instead of the Keychain, the same way debug builds work.
  - Sparkle automatic checks are off, and the feed points at `fork-appcast.xml`, which publishes nothing. Upstream updates can't replace the fork.

## Build and install

Requires the full Xcode. The Command Line Tools alone lack `actool` and the App Intents metadata processor.

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer Scripts/build-fork.sh install
```

`install` quits Kaset, moves an upstream `/Applications/Kaset.app` to `~/Applications/Kaset (upstream <version>).app`, and copies the fork into `/Applications`. The first launch needs a fresh sign-in, because it's a different bundle ID.

## Syncing with upstream

```bash
git fetch upstream
git rebase upstream/main
```

## Estado atual

Atualizado em 03/12/2026.

- **Upstream em 03/12/2026:**
  - A issue [#653](https://github.com/sozercan/kaset/issues/653) e os PRs [#654](https://github.com/sozercan/kaset/pull/654) e [#655](https://github.com/sozercan/kaset/pull/655) continuam abertos, ainda sem resposta do mantenedor.
  - O revisor automático (CodeRabbit) não achou nada no #655.
  - No #654, ele apontou um detalhe ainda não tratado: o `AutoplayStallSnapshot` deveria incluir o `mediaGeneration`. Num reinício da mesma faixa "no lugar" (`restartInPlaceFromBeginning`), uma recuperação antiga sobrevive, e a nova ocorrência pode herdar um limite já esgotado. O mesmo código está no fork.
  - A remoção completa do vidro interativo (`4908787`) ficou de fora do #655, por decisão do usuário.
- **Branches:** o `main` do fork é avançado (fast-forward) até `fix/hidden-autoplay-and-perf` a cada push, para manter a página do GitHub e o `fork-appcast.xml` em dia.

- **CPU com o app parado (01/12/2026):** o Kaset estava em 33–36% de CPU com a música pausada. O trace do SwiftUI mostrou de novo o `FlexCoreInteractionModifier`, agora vindo dos controles pequenos com vidro interativo. O vidro interativo foi removido do app inteiro; depois de reinstalar, o Kaset ficou em 0,1–1% e o trace de 5 s não teve nenhuma atualização do SwiftUI (antes: 41.380).
- **Playlists GTA 6 (30/11/2026):** 22 playlists privadas "GTA 6 – <estação>" criadas na conta pelo `api-explorer` (`playlist/create` com `videoIds`), 839 faixas da lista da Consequence, com fan uploads. Ferramentas, plano e links ficam fora do repo, na pasta de notas da sessão (`gta6-playlists/`).
- **No ar:** o fork 0.15.1, baseado no `main` do upstream de 30/11/2026, está instalado em `/Applications/Kaset.app` (bundle `com.igaaoai.Kaset`). O app oficial 0.15.0 está guardado em `~/Applications/Kaset (upstream 0.15.0).app`.
- **Testado ao vivo:** com a janela escondida, a próxima faixa começa nos quatro cenários: pular, fim natural, esconder durante o loading e app recém-aberto. Todos falhavam no app oficial.
- **Medição** (tocando, logo após abrir): app 132 MB, WebContent 285 MB, GPU 41 MB, rede 27 MB (~485 MB no total) e ~12% de CPU. O oficial, após 3,5 h aberto, tinha ~850 MB. Falta comparar os dois com o mesmo tempo de uso.
- **Navegação interna** (`Router navigation started`): funciona no fork, então as trocas de faixa não recarregam mais a página inteira. No 0.14.2 oficial ela falhava em toda troca.
- **Ainda falha:** a injeção do "Up Next" quando a janela está escondida (`queue-readback-timeout`). O gapless fica indisponível com o app escondido, e a troca cai na navegação interna.
- **Upstream, PR 2:** a correção de CPU do vidro (só as 8 linhas de `compatGlass`) foi enviada como [sozercan/kaset#655](https://github.com/sozercan/kaset/pull/655), branch `perf/non-interactive-glass-containers` no worktree `~/Work/kaset-pr` (30/11/2026).
- **README:** reescrito para descrever o fork (30/11/2026). O `main` do fork foi avançado (fast-forward) até o branch `fix/hidden-autoplay-and-perf`, então a página do GitHub e o `fork-appcast.xml` (feed vazio do Sparkle) agora refletem o fork.
- **Upstream:** a correção (sem as adaptações do fork) foi enviada como PR [sozercan/kaset#654](https://github.com/sozercan/kaset/pull/654), do branch `fix/hidden-window-autoplay`, testado sobre o `main` oficial. A issue #653 ganhou um comentário com a causa e os resultados. A cópia de trabalho do PR fica em `~/Work/kaset-pr` (git worktree).
- **Análise geral feita** (30/11/2026): desempenho, visual e confiabilidade, cruzando com as 88 issues abertas. Ondas 1 a 4 implementadas, menos estes itens, deixados de fora de propósito:
  - painéis de letra e fila empurrarem o conteúdo: cada tela posiciona a própria barra do player, e sem poder clicar no app não dá pra validar o layout;
  - barra lateral nativa: o projeto escolheu de propósito a versão atual por causa da cor dos ícones (#336);
  - janela mínima menor: alto risco nos breakpoints da barra do player;
  - continuar tocando músicas parecidas no fim da fila: precisa validar a API com o `api-explorer`;
  - exportar diagnóstico e refazer o login.
- **Medição na tela de playlist longa, janela visível, versão final:** Kaset 1,8% (antes 35–50%), ~11% no total. Na versão final, depois das ondas 1–2, escondido e tocando: ~7% de CPU no total (Kaset 0,6%, WebContent 4,7%, GPU 1,5%), contra ~12,5% antes e até ~59% com o vidro interativo travado.
