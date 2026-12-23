# Build Boot 1.0

## Para que serve

Segure **X** enquanto o Vita inicia. Um menu pergunta por onde iniciar; só aparecem as memórias presentes.

| Menu | |
| --- | --- |
| SD2Vita | O SD2Vita vira ux0:, o cartão da Sony uma0: |
| Cartão da Sony | O cartão vira ux0:, o SD2Vita uma0: |
| Memória interna | A memória interna vira ux0: |
| Recovery | PS Vita Recovery Menu se instalado, senão como abrir o da Sony |
| Zeppelin | Abre o Tai Zeppelin 1.2 |
| Reiniciar, Desligar |  |

## Como usar

**X** só nesta inicialização, **Quadrado** daqui em diante, **Círculo** início normal. Sem resposta segue após 30 segundos.

## Atenção

Ele não monta nada: escreve os ajustes do StorageMgr, que deve vir depois no config.txt, ou do YAMT (mais uma reinicialização). Bolhas de apps da outra memória não abrem. Sem menu no PlayStation TV. Ainda não testado no console: guarde uma cópia do config.txt e segure **L** se o Vita não iniciar.

## Arquivos

| Arquivo | Seção |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
