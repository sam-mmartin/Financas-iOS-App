# Minhas Finanças

App de finanças do dia a dia, para iPhone e Mac: registra despesas, receitas e transferências entre contas, mostra o saldo do mês e de cada conta e avisa antes dos vencimentos. Os dados ficam no aparelho, e o iPhone e o Mac podem ficar iguais por um arquivo cifrado no Dropbox.

## Escopo

**Faz**
- Despesas: descrição, valor, data (competência), forma de pagamento, categoria, conta, local e lembrete. Uma despesa está paga quando tem data de pagamento.
- Receitas: descrição, valor, data, origem, conta e data de recebimento (recebida ou "a receber").
- Contas (corrente, poupança, carteira, investimento ou outra), com saldo inicial, saldo do mês e ajuste de saldo.
- Transferências entre contas.
- Despesas recorrentes, com prazo final opcional (por exemplo, as parcelas de um empréstimo).
- Resumo do mês, com filtro por mês nas abas Resumo, Despesas, Receitas e Transferências.
- Lembretes de vencimento por notificação local (no iPhone).
- Siri e Atalhos ("Adicionar despesa") e um widget com o saldo do mês (no iPhone).
- Exportação e importação em CSV (planilhas) e backup completo em JSON.
- Importação das despesas enviadas pelo Travel Manager (no iPhone).
- Mapa com os locais das despesas do mês.
- Sincronização entre o iPhone e o Mac pelo Dropbox, com cópias de segurança antes de cada mudança.

**Não faz**
- Sincronização pelo iCloud. O banco não usa CloudKit.
- Cartões, faturas e parcelamentos. A fatura entra como uma despesa comum, no mês em que é paga.
- Metas ou acompanhamento de investimentos.

## Tecnologia

- SwiftUI + SwiftData, Swift Charts, MapKit, WidgetKit, App Intents, CryptoKit e AuthenticationServices.
- Xcode 27. Alvos mínimos: iOS 27.0 (app e widget) e macOS 27.3 (FinancasMac).
- Pacote local `ContratoViagemFinancas`, na pasta `../../ContratoViagemFinancas` (relativa a este repositório). Ele define o arquivo de despesas do Travel Manager. Sem outras dependências.
- O projeto está em `finance.app.xcodeproj/project.xcproj`.

### Alvos
| Alvo | O que é |
|---|---|
| `finance.app` | o app do iPhone, com abas |
| `SaldoWidgetExtension` | o widget "Saldo do mês" (tamanhos pequeno e médio), que só lê o banco |
| `FinancasMac` | o app do Mac: uma janela, com barra lateral e menus |
| `finance.appTests` | os testes |

**Rodar:** abra o projeto no Xcode e rode o esquema `finance.app` (iPhone) ou `FinancasMac` (Mac), com ⌘R.

**Testes:** ⌘U, com Swift Testing. A meta de cobertura combinada é de 70% no alvo do app.

No iPhone, o widget lê o mesmo banco pelo App Group `group.com.sam.finance-app`. No Mac, o banco fica na pasta do próprio app, sem App Group.

## Arquitetura

Camadas técnicas em inglês e tipos do domínio em português. Cada camada só usa as que estão abaixo dela.

```mermaid
flowchart TD
    App["App<br/>raiz do iPhone, Intents da Siri, tela de erro do banco"]
    Mac["FinancasMac<br/>raiz do Mac, janela, menus"]
    Views["Views/&lt;feature&gt;<br/>Resumo · Despesas · Receitas · Transferências · Ajustes"]
    Components["Views/Components<br/>interface genérica, sem @Query"]
    Infra["Infrastructure<br/>CSV, backup, Dropbox, sincronização, localização, notificações, Sincronizador"]
    Persistence["Persistence<br/>modelos SwiftData, consultas, gravação em lote"]
    Domain["Domain<br/>regras puras, só Foundation"]
    Widget["SaldoWidget<br/>só lê o banco"]

    App --> Views --> Components
    Mac --> Views
    Views --> Infra
    App --> Infra --> Persistence --> Domain
    Mac --> Infra
    Components --> Domain
    Widget --> Persistence
```

- **Uma fonte da verdade:** o `@Query` das views. Não há view models nem repositórios.
- **Cálculos fora das views:** `Apuracao`, `SaldoMensalDaConta`, `Distribuicao`, `GastosPorCategoria`, `AgendaRecorrencia`, `Juncao` e outros recebem valores e devolvem valores, por isso são testáveis sem banco.
- **Formulários:** cada um edita um *rascunho* (`RascunhoDespesa`, `RascunhoReceita`, `RascunhoTransferencia`, `RascunhoConta`, `RascunhoRecorrencia`, `RascunhoCategoria`). A validação e o salvar ficam no rascunho, e "Cancelar" não altera nada.
- **Gravação:** o SwiftData salva sozinho. Os formulários e as ações das listas chamam `salvarAgora()` logo depois de gravar, para a mudança chegar logo à sincronização. Se esse salvamento falhar, o erro vai para o log e o salvamento automático tenta de novo. As operações em lote (importações, backup, geração de recorrências, sincronização) usam `gravarEmLote`: tudo ou nada, fora do desfazer.
- **Banco versionado:** `EsquemaV1` → `EsquemaV2` (contas) → `EsquemaV3` (transferências), com migrações leves que só acrescentam.

## Regras de negócio

### Valores e mês
- Descrição com texto e valor maior que zero, em reais, com no máximo duas casas decimais. Os formulários não salvam um valor com mais casas e explicam o motivo. A Siri arredonda para centavos.
- O mês é filtrado pela **data do lançamento** (competência), e não pela data de pagamento. O app sempre abre no mês atual.
- Uma receita nova nasce recebida quando a data é hoje ou antes, comparando por dia. No futuro, nasce "a receber".

### Contas e saldo
- O nome não pode se repetir **no mesmo tipo**, sem distinguir maiúsculas nem espaços nas pontas. "Nubank" pode ser conta corrente e investimento.
- O saldo inicial pode ser negativo (cheque especial) e tem no máximo duas casas.
- **Saldo da conta no mês:**
  - abertura = saldo inicial + tudo o que foi efetivado (pago, recebido ou transferido) antes do mês;
  - saldo atual = abertura + entradas − saídas efetivadas no mês;
  - previsto = o atual mais o que está a receber e a pagar até o fim do mês, inclusive o atrasado.
- **Ajustar saldo:** informe o saldo real (extrato do banco ou dinheiro na carteira). A diferença vira uma receita ou uma despesa chamada "Desconhecido", já efetivada, nessa conta. Mudar o saldo inicial, por outro lado, muda todos os meses.
- **Saldo do Resumo e do widget:** soma o saldo das contas com o dos lançamentos sem conta do mês. **Previsto** = receitas − despesas. **Realizado** = só o que já foi recebido e pago.
- Excluir uma conta mantém os lançamentos e recorrências dela, que ficam sem conta, e **apaga as transferências dela**. O aviso de exclusão mostra quantos itens são afetados.

### Transferências
- Origem e destino precisam ser contas diferentes. O valor segue a regra dos valores. A data é hoje ou antes.
- A transferência é uma saída na origem e uma entrada no destino, já efetivadas na data. Ela não entra nos totais de receitas e despesas.
- Para transferir, é preciso ter pelo menos duas contas.

### Categorias e orçamento
- O nome é único, sem distinguir maiúsculas nem espaços nas pontas.
- O orçamento mensal é opcional e, quando existe, segue a regra dos valores: maior que zero e com no máximo duas casas. A barra fica vermelha acima dele.
- Excluir uma categoria mantém as despesas e recorrências, que ficam sem categoria. O aviso de exclusão mostra quantas são.

### Despesas recorrentes
- Os lançamentos são criados **só até o mês atual**, nunca para meses futuros. Um mês em que o app não foi aberto é criado na próxima abertura.
- `ultimoMesGerado` marca o que já foi criado: um lançamento excluído não volta.
- O lançamento nasce a pagar e copia descrição, valor, forma, categoria e conta. O dia 31 vira o último dia em meses mais curtos.
- Editar a recorrência vale para os próximos lançamentos. Excluir ou encerrar mantém os já criados.

```mermaid
flowchart TD
    A([App fica ativo]) --> Y[Sincroniza com o Dropbox, se conectado]
    Y --> B{Primeira ativação<br/>ou mês novo?}
    B -- não --> S[Só sincroniza avisos e widget]
    B -- sim --> C[Para cada recorrência ativa]
    C --> D{Há mês entre o último gerado<br/>e o mês atual?}
    D -- não --> S
    D -- sim --> E{Dentro do prazo final?}
    E -- não --> S
    E -- sim --> F[Cria o lançamento a pagar<br/>com o lembrete padrão]
    F --> G[Atualiza ultimoMesGerado] --> D
    S --> Z([Fim])
```

A sincronização roda antes da geração: o outro aparelho pode já ter gerado o mês, e um lançamento excluído lá voltaria se este gerasse primeiro. A geração também roda ao salvar uma recorrência e depois de importar um backup. A Siri **não** gera recorrências. Uma falha é registrada no log e tentada de novo na próxima ativação.

### Lembretes
- O padrão é **1 dia antes, às 9h**. Se esse horário já passou, vale **no dia, às 9h**. Se também já passou, a despesa fica sem lembrete. Também há a opção personalizada.
- Só despesas **a pagar** avisam. Pagar uma despesa cancela o aviso dela.
- O iOS aceita no máximo 64 avisos agendados, e o app agenda os 64 mais próximos.
- Só avisa o lançamento que já existe. Uma conta fixa ganha lembrete quando o app abre no mês e gera o lançamento.
- A Siri e a importação de CSV gravam o lembrete padrão mesmo numa despesa já paga. Ele só avisa enquanto a despesa estiver a pagar.
- O app do Mac não pede permissão de notificação: os avisos ficam no iPhone.

### Sincronização de avisos e widget
Toda gravação passa pelo `Sincronizador`, que agrupa mudanças próximas (espera de 400 ms) e aplica **só a diferença** entre os avisos desejados e os já agendados.

```mermaid
sequenceDiagram
    participant T as Tela, Siri ou importação
    participant B as Banco (SwiftData)
    participant S as Sincronizador
    participant N as Notificador
    participant W as Widget

    T->>B: grava
    B-->>S: didSave
    S->>S: espera 400 ms (agrupa gravações)
    S->>N: sincronizar
    N->>B: despesas a pagar com lembrete futuro (até 64)
    N->>N: diferença com os já agendados
    N->>N: remove os que sobram e agenda os que faltam
    S->>W: recarregar timelines
    W->>B: lê o saldo do mês
```

## Sincronização pelo Dropbox

Em **Ajustes › Sincronização**. Os dois aparelhos (iPhone e Mac) conectam a mesma conta do Dropbox e usam o mesmo código de sincronização.

- **Conexão:** login OAuth com PKCE, sem "App secret". O app só tem acesso à própria pasta no Dropbox (permissões `files.content.read` e `files.content.write`). A credencial de renovação fica no Chaveiro, só neste aparelho. A credencial de uso vale 4 horas, fica só na memória e é renovada sozinha.
- **Código de sincronização:** criado no primeiro aparelho e copiado ou digitado no outro. São 16 bytes sorteados, mostrados em 7 grupos de 4 letras e números (sem I, L, O nem U), com 2 letras de conferência que pegam erros de digitação. Sem o código, ninguém abre o arquivo, nem você.
- **Arquivo:** `/financas.sinc`, na pasta do app no Dropbox. É o backup em JSON cifrado com AES-GCM, que também detecta um arquivo cortado, alterado ou aberto com outro código.
- **Quando sincroniza:** ao abrir o app, 5 segundos depois de cada mudança (várias mudanças seguidas viram uma sincronização só), ao sair do app e pelo botão "Sincronizar agora" (⌘R no Mac). Ao encerrar, o Mac espera o envio do que mudou há pouco.
- **Como junta os dados:** baixa o arquivo, junta com o banco, grava aqui e envia. A junção (`Juncao`) compara os dois lados com a cópia da última sincronização deste aparelho (a base):
  - o que sumiu de um lado e estava na base foi excluído ali; o que não estava na base é novo;
  - campos são escolhidos um a um: vale o lado que mudou. Se os dois mudaram, vale este aparelho;
  - excluído num aparelho e editado no outro: o item fica;
  - categorias e contas criadas com o mesmo nome nos dois aparelhos viram uma só;
  - sem base, ou com um lado inteiro vazio, nada é tratado como exclusão: a junção só soma.
- **Concorrência:** o envio só grava se o arquivo ainda estiver na revisão baixada. Se o outro aparelho gravou no meio, a volta recomeça com o arquivo novo (até 5 voltas). Com um formulário aberto, a sincronização não grava, para não excluir o item em edição.
- **Avisos:** os conflitos resolvidos ficam na tela até a pessoa limpá-los. Falta de internet não vira aviso: a próxima tentativa resolve.
- **Cópias de segurança:** antes de cada sincronização que muda o banco, o app guarda um backup comum (as 20 mais recentes). Qualquer uma pode ser restaurada na tela Sincronização, e a restauração vai para o outro aparelho na próxima sincronização.
- **Código perdido:** dá para substituir o arquivo da nuvem pelos dados deste aparelho, com um código novo. Um aparelho vazio não pode fazer isso.
- Desconectar mantém os dados deste aparelho e o arquivo no Dropbox.

## Exportar e importar

Em **Ajustes › Dados**.

| | CSV (planilhas) | Backup (JSON) |
|---|---|---|
| Conteúdo | despesas e receitas, em dois arquivos, com a conta de cada uma | tudo: contas, transferências, categorias, orçamentos, recorrências, lembretes, locais e horários |
| Formato | RFC 4180, ponto decimal, datas `yyyy-MM-dd`, colunas lidas pelo nome | versão 3, ids preservados, valores como texto (exatos) |
| Importar | só num banco sem lançamentos, recorrências nem transferências | idem |

- A importação valida tudo antes de gravar: ou entra tudo, ou nada. O erro aponta o arquivo e a linha.
- Uma categoria que já existe com o mesmo nome é reaproveitada. Uma conta com o mesmo nome e o mesmo tipo também, mantendo o saldo inicial que já está no app. No CSV, uma conta nova entra com saldo inicial zero.
- Backups das versões 1 e 2 continuam sendo lidos: o que eles não têm (contas, transferências) vem vazio.
- A tela Dados avisa quando algum item do banco seria recusado ao restaurar o backup.
- As regras são as mesmas dos formulários. No CSV, a descrição é lida sem espaços nas pontas, e uma descrição vazia ou só com espaços é recusada.

## Importar despesas de viagem

O Travel Manager envia um arquivo `.tmdespesas`, cujo formato está no pacote `ContratoViagemFinancas`. No iPhone, o arquivo abre direto no app (pelo "Abrir com…" ou pelo AirDrop) ou por **Ajustes › Dados › Importar despesas de viagem**. Funciona com o app em uso.

- O arquivo é validado pelo pacote antes da revisão. Um arquivo inválido mostra o erro e não grava nada.
- Na revisão, a pessoa escolhe quais despesas entram, a forma de pagamento (padrão PIX), se já estão pagas, a conta e se o nome da viagem vai na descrição ("Posto Shell · Floripa").
- **Categorias:** combustível e pedágio → Transporte; alimentação → Alimentação; hotel, outros e códigos desconhecidos → Viagem. Dá para trocar cada uma, e uma categoria que não existe é criada.
- **Sem duplicar:** a despesa importada fica com o `id` que veio do Travel Manager. Uma despesa já importada aparece na revisão, mas não pode ser marcada.
- A data e o local vêm do arquivo. Uma despesa paga recebe a data dela como data de pagamento (ou agora, se a data for futura). Uma despesa a pagar recebe o lembrete padrão.
- No crédito, a tela avisa que as despesas também estarão na fatura do cartão e contariam duas vezes.
- O arquivo recebido sai da Inbox e é apagado quando a importação termina ou é cancelada. Arquivos esquecidos são limpos ao abrir o app.

## Outras regras
- **Excluir por swipe** pode ser desfeito por 5 s (20 s com o VoiceOver). A exclusão pelo formulário pede confirmação. O desfazer guarda até 10 passos.
- **Busca:** ignora maiúsculas e acentos, com uma pausa de 300 ms na digitação. Despesas têm filtros por status, forma de pagamento e categoria.
- **Local da despesa:** opcional. No iPhone, vem do GPS, que só aceita posição com erro de até 100 m, em até 15 s. Também pode ser escolhido no mapa.
- **Mapa das despesas** (Ajustes): mostra as despesas com local do mês escolhido (abre no mês atual, com o mesmo seletor de mês das outras abas), com o ícone da categoria. Tocar num pin mostra a descrição e o valor.
- **Siri, "Adicionar despesa":** descrição, valor, forma de pagamento (padrão PIX), conta, categoria, data (padrão hoje) e se já foi paga. Arredonda o valor para centavos e grava o lembrete padrão, que só avisa enquanto a despesa estiver a pagar.
- **Widget "Saldo do mês":** saldo previsto, com o que falta pagar e receber. Conta também as despesas de recorrências que ainda não foram geradas no mês. Atualiza a cada gravação e à meia-noite.
- **Banco danificado:** o app mostra uma tela de erro, com as opções de tentar de novo (para falhas passageiras), exportar os arquivos do banco (para investigar) e apagar e recomeçar. Os dados voltam importando o último backup em Ajustes › Dados, ou pela sincronização, depois de recomeçar.

## App do Mac

- Uma janela só, para que duas não editem o mesmo item ao mesmo tempo. Barra lateral com as telas do mês (Resumo, Despesas, Receitas, Transferências), os cadastros (Contas, Categorias, Despesas recorrentes, Mapa) e as telas do app (Sincronização, Dados).
- Menus: Nova despesa (⌘N), Nova receita (⇧⌘N), Nova transferência (⌥⌘N), Sincronizar agora (⌘R), telas do mês (⌘1 a ⌘4), mês anterior e próximo (⌥⌘← e ⌥⌘→) e mês atual (⌘T).
- Com um formulário aberto, os menus não trocam de tela, para não perder o que foi digitado.
- Não tem widget, GPS, lembretes nem importação de viagem. Os dados chegam do iPhone pela sincronização.

## Limitações

- **Os dados ficam no aparelho:** apagar o app apaga o banco. O backup em JSON guardado fora do aparelho, ou a sincronização pelo Dropbox, é a forma de recuperar.
- **Sem App Store:** o app é instalado pelo Xcode. Com conta gratuita, a assinatura vence em 7 dias.
- **Conta fixa só avisa depois que o app abre no mês.** Sem abrir, o vencimento passa sem aviso.
- **Virada do dia com o app aberto:** "Hoje", "Ontem", o sino e o mês só se atualizam ao sair e voltar para o app.
- **Importações:** não mesclam dados e gravam no main thread, o que pode pesar com volumes muito grandes.
- **O CSV não leva** lembretes, recorrências, orçamentos, transferências, saldos iniciais nem horários. Para isso existe o backup.
- **O Resumo** carrega 6 meses de lançamentos para o gráfico de evolução.
- **Sincronização entre dois aparelhos:** foi pensada para o iPhone e o Mac de uma mesma pessoa, com o mesmo código.
