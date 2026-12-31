# Tai Zeppelin 3.0

## Para que serve

Um menu que abre antes dos outros plugins e um registro do que carrega em cada inicialização.

## Como usar

Segure Quadrado (gráfico) ou R + Quadrado (texto) enquanto o Vita inicia para abrir. No menu você pode iniciar sem plugins, ignorar um, desligá-lo no config.txt, escolher o que vai em ux0: naquela vez, ler os registros, reiniciar ou desligar.

Se um plugin parar a inicialização, na próxima vez o menu abre sozinho e depois de 20 segundos continua sem aquele plugin. No app os registros estão na página do config.txt.

## 3.0

- O menu tem seções: Inicialização, Diagnóstico, Plugins, config.txt e boot_config.txt, Arquivos, Memória e SD, Opções.
- De cada problema diz o que está errado, por que aconteceu e o que o reparo faz: arquivo ausente, plugin necessário desligado, ordem errada, conflito, outro firmware, plugin novo desde o último bom início.
- Sabe o que o AutoPlugin sabe: nomes, descrições, conflitos com o motivo, ordem. O AutoPlugin escreve isso toda vez que abre.
- Abre sozinho após um início parado por um plugin, com a tela parada, que não terminou duas vezes ou com erros novos.
- Se ninguém responder, repara o config.txt onde é seguro, e um plugin que parou dois inícios é desligado. Sempre com cópia. Desative em Opções.
- Triângulo sobre um plugin o move com cima e baixo. Igual no AutoPlugin, no gerenciador de plugins.
- Quadrado abre config.txt, Triângulo boot_config.txt, editáveis linha por linha. Em boot_config.txt as linhas do sistema são travadas.
- Após cada bom início fica uma cópia do config.txt: uma opção a recoloca, outra desfaz a última mudança.
- Encontrar o plugin culpado: metade dos plugins a cada início, até ele ter nome.
- Gerenciador de arquivos antes dos plugins: copiar, mover, renomear, apagar, nova pasta, ler um texto. Esquerda e direita pulam uma página.
- Memória e SD faz o que o EmergencyMount fazia: as memórias como USB no PC. Também verifica o SD que o Vita quer formatar e pode mantê-lo como ux0: sempre.

Feito e testado num PS Vita 1000 (OLED), 3.65 Enso. Ainda em desenvolvimento: as novidades ainda precisam ser testadas no console. Se o Vita não ligar, segure L ao ligar.

## Atenção

Testado em um PS Vita 1000, 3.65 Enso. Vê só os plugins do config.txt que vêm depois dele, não os do boot_config.txt. L também o ignora. No PlayStation TV não há menu: ele só ignora o plugin que parou a última inicialização.

Se o Vita não iniciar, ligue segurando L: os plugins do config.txt são ignorados.

## Arquivos

| Arquivos | Seção |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
