# Kaset fork (igaaoai)

A personal fork of [sozercan/kaset](https://github.com/sozercan/kaset), built locally and installed on one Mac.

## What's different

- **Next track starts while the window is hidden.** Upstream issue: [sozercan/kaset#653](https://github.com/sozercan/kaset/issues/653). WebKit doesn't start, or immediately pauses, a newly loaded track's media while the window is hidden or occluded. A native `evaluateJavaScript` `play()` still works in that state. `PlayerService+AutoplayStallRecovery.swift` treats a track as stalled when:
  - playback should be running,
  - there's no explicit pause, stop or ad,
  - and the track hasn't reached 3 s.

  It then requests native playback at 1.5, 3, 6 and 12 s. It's triggered after a full page load, after an unexpected early pause (at most twice per track occurrence), and when the app becomes active. A mid-song pause, such as unplugging headphones, is never resumed.
- **Diagnostics.** The log now shows why router navigation falls back to a full page load, and why Up Next injection fails.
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

Atualizado em 30/11/2026.

- **No ar:** o fork 0.15.1, baseado no `main` do upstream de 30/11/2026, está instalado em `/Applications/Kaset.app` (bundle `com.igaaoai.Kaset`). O app oficial 0.15.0 está guardado em `~/Applications/Kaset (upstream 0.15.0).app`.
- **Testado ao vivo:** com a janela escondida, a próxima faixa começa nos quatro cenários: pular, fim natural, esconder durante o loading e app recém-aberto. Todos falhavam no app oficial.
- **Medição** (tocando, logo após abrir): app 132 MB, WebContent 285 MB, GPU 41 MB, rede 27 MB (~485 MB no total) e ~12% de CPU. O oficial, após 3,5 h aberto, tinha ~850 MB. Falta comparar os dois com o mesmo tempo de uso.
- **Navegação interna** (`Router navigation started`): funciona no fork, então as trocas de faixa não recarregam mais a página inteira. No 0.14.2 oficial ela falhava em toda troca.
- **Ainda falha:** a injeção do "Up Next" quando a janela está escondida (`queue-readback-timeout`). O gapless fica indisponível com o app escondido, e a troca cai na navegação interna.
- **Upstream:** a correção (sem as adaptações do fork) foi enviada como PR [sozercan/kaset#654](https://github.com/sozercan/kaset/pull/654), do branch `fix/hidden-window-autoplay`, testado sobre o `main` oficial. A issue #653 ganhou um comentário com a causa e os resultados. A cópia de trabalho do PR fica em `~/Work/kaset-pr` (git worktree).
- **Próximo passo:** analisar o código inteiro em busca de desempenho (leveza e velocidade), visual e melhorias gerais, como o usuário pediu.
