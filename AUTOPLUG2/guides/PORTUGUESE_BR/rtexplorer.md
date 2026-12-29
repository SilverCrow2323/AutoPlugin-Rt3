# Esplora Risorse (Explorador de arquivos) 1.0 beta

## Para que serve

Abre as pastas do Vita pelas Configurações, com páginas no estilo da Sony. É a última opção das Configurações, **Explorador de arquivos**.

## Como usar

Escolha *Todas as memórias*, ou vá direto a `ux0:data` ou `ur0:tai`. *Mostrar as partições do sistema* acrescenta as da Sony, só para leitura.

| Botão | O que faz |
| --- | --- |
| X | Abrir |
| □ | Selecionar: depois, tocar também seleciona |
| △ | Menu: copiar, recortar, colar, apagar, renomear, detalhes, nova pasta, ordenar |
| O | Voltar; com algo selecionado, tira a seleção |
| L / R | Primeiro e último |

## O que não faz

Abre pastas e textos. Para imagens, música, vídeos, compactados e VPK use o app File Manager ou o VitaShell. Não há FTP. Os arquivos dos jogos continuam criptografados.

## Cuidado

Não há lixeira. `ur0:tai`, `ux0:app` e as outras pastas de que o console precisa não podem ser apagadas, movidas ou renomeadas; o que está dentro sim, depois de uma pergunta. Nada é sobrescrito: uma segunda cópia vira *nome (2)*. **Beta: só passou em testes no PC, nunca em um console. Guarde uma cópia do que importa.** Se algo der errado, o relatório está em `ur0:data/rtexplorer/log.txt`.

## Arquivos

| Arquivo | Onde |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
