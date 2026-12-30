# Tai Zeppelin 2.0

## Para que serve

Um menu que abre antes dos outros plugins e um registro do que carrega em cada inicialização.

## Como usar

Segure Quadrado (gráfico) ou R + Quadrado (texto) enquanto o Vita inicia para abrir. No menu você pode iniciar sem plugins, ignorar um, desligá-lo no config.txt, escolher o que vai em ux0: naquela vez, ler os registros, reiniciar ou desligar.

Se um plugin parar a inicialização, na próxima vez o menu abre sozinho e depois de 20 segundos continua sem aquele plugin. No app os registros estão na página do config.txt.

## 2.0

- Ao ligar o Vita, segure Quadrado para o menu gráfico ou R + Quadrado para o de texto. Em Opções, ou no AutoPlugin, escolha outros botões ou desligue um dos dois.
- Gerenciador de arquivos antes dos plugins: copiar, mover, renomear, apagar, nova pasta, ler um texto. Esquerda e direita pulam uma página.
- Memória e SD faz o que o EmergencyMount fazia: as memórias como USB no PC. Também verifica o SD que o Vita quer formatar e pode mantê-lo como ux0: sempre.
- O relatório de cada inicialização, TAI ZEPPELIN FRONTBERICHT, tem data e hora, número, horário com segundos e caminho de cada plugin, e o motivo sob os que falharam.
- Procura plugins que não deveriam ficar juntos. O henkaku não pode mais ser desligado por engano.

Feito e testado num PS Vita 1000 (OLED), 3.65 Enso. Ainda em desenvolvimento: as novidades ainda precisam ser testadas no console. Se o Vita não ligar, segure L ao ligar.

## Atenção

Testado em um PS Vita 1000, 3.65 Enso. Vê só os plugins do config.txt que vêm depois dele, não os do boot_config.txt. L também o ignora. No PlayStation TV não há menu: ele só ignora o plugin que parou a última inicialização.

Se o Vita não iniciar, ligue segurando L: os plugins do config.txt são ignorados.

## Arquivos

| Arquivos | Seção |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
