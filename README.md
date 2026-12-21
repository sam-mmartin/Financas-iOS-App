# Minhas Finanças

App iOS de finanças do dia a dia: registra despesas e receitas, mostra o saldo do mês e avisa antes dos vencimentos. Os dados ficam só no aparelho.

## Escopo

**Faz**
- Despesas: descrição, valor, data (competência), forma de pagamento, categoria, local e lembrete. Uma despesa está paga quando tem data de pagamento.
- Receitas: descrição, valor, data, origem e data de recebimento (paga ou "a receber").
- Despesas recorrentes, com prazo final opcional (por exemplo, as parcelas de um empréstimo).
- Resumo do mês, com filtro por mês nas três abas.
- Lembretes de vencimento por notificação local.
- Siri e Atalhos ("Adicionar despesa") e um widget com o saldo do mês.
- Exportação e importação em CSV (planilhas) e backup completo em JSON.
- Mapa com os locais das despesas.

**Não faz**
- Sincronização entre aparelhos. O schema é compatível com o iCloud, mas a sincronização está desligada.
- Cartões, faturas e parcelamentos. A fatura entra como uma despesa comum, no mês em que é paga.
- Contas bancárias, metas ou investimentos.

## Tecnologia

- SwiftUI + SwiftData, Swift Charts, MapKit, WidgetKit e App Intents.
- iOS 27 e Xcode 27.
- Sem dependências externas.

**Rodar:** abra o projeto no Xcode e rode o target `finance.app` (⌘R).

**Testes:** ⌘U, com Swift Testing. A cobertura mínima combinada é de 70% no target do app. O widget lê o mesmo banco pelo App Group `group.com.sam.finance-app`.

## Arquitetura

Camadas técnicas em inglês e tipos do domínio em português. Cada camada só usa as que estão abaixo dela.

```mermaid
flowchart TD
    App["App<br/>raiz, Intents da Siri, tela de erro do banco"]
    Views["Views/&lt;feature&gt;<br/>Resumo · Despesas · Receitas · Ajustes"]
    Components["Views/Components<br/>interface genérica, sem @Query"]
    Infra["Infrastructure<br/>CSV, backup, localização, notificações, Sincronizador"]
    Persistence["Persistence<br/>modelos SwiftData, consultas, gravação em lote"]
    Domain["Domain<br/>regras puras, só Foundation"]
    Widget["SaldoWidget<br/>só lê o banco"]

    App --> Views --> Components
    Views --> Infra
    App --> Infra --> Persistence --> Domain
    Components --> Domain
    Widget --> Persistence
```

- **Uma fonte da verdade:** o `@Query` das views. Não há view models nem repositórios.
- **Cálculos fora das views:** `Apuracao`, `Distribuicao`, `GastosPorCategoria`, `AgendaRecorrencia` e outros recebem valores e devolvem valores, por isso são testáveis sem banco.
- **Formulários:** cada um edita um *rascunho* (`RascunhoDespesa`, `RascunhoReceita`, `RascunhoRecorrencia`, `RascunhoCategoria`). A validação e o salvar ficam no rascunho, e "Cancelar" não altera nada.
- **Autosave:** as telas não chamam `save()`. Só as operações em lote (importação, backup, geração de recorrências) e o intent da Siri salvam.

## Regras de negócio

### Valores e mês
- Descrição com texto e valor maior que zero, em reais, com no máximo duas casas decimais.
- O mês é filtrado pela **data do lançamento** (competência), e não pela data de pagamento. O app sempre abre no mês atual.
- **Saldo previsto** = receitas − despesas do mês. **Saldo realizado** = recebido − pago.
- Uma receita nova nasce recebida quando a data é hoje ou antes, comparando por dia. No futuro, nasce "a receber".

### Categorias e orçamento
- O nome é único, sem distinguir maiúsculas nem espaços nas pontas.
- O orçamento mensal é opcional e, quando existe, maior que zero. A barra fica vermelha acima dele.
- Excluir uma categoria mantém as despesas e recorrências, que ficam sem categoria. O aviso de exclusão mostra quantas são.

### Despesas recorrentes
- Os lançamentos são criados **só até o mês atual**, nunca para meses futuros. Um mês em que o app não foi aberto é criado na próxima abertura.
- `ultimoMesGerado` marca o que já foi criado: um lançamento excluído não volta.
- O lançamento nasce a pagar e copia descrição, valor, forma e categoria. O dia 31 vira o último dia em meses mais curtos.
- Editar a recorrência vale para os próximos lançamentos. Excluir ou encerrar mantém os já criados.

```mermaid
flowchart TD
    A([App fica ativo]) --> B{Primeira ativação<br/>ou mês novo?}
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

A geração também roda ao salvar uma recorrência e depois de importar um backup. A Siri **não** gera recorrências. Uma falha é registrada no log e tentada de novo na próxima ativação.

### Lembretes
- O padrão é **1 dia antes, às 9h**. Se esse horário já passou, vale **no dia, às 9h**. Se também já passou, a despesa fica sem lembrete. Também há a opção personalizada.
- Só despesas **a pagar** avisam. Pagar uma despesa cancela o aviso dela.
- O iOS aceita no máximo 64 avisos agendados, e o app agenda os 64 mais próximos.
- Só avisa o lançamento que já existe. Uma conta fixa ganha lembrete quando o app abre no mês e gera o lançamento.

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

### Exportar e importar
| | CSV (planilhas) | Backup (JSON) |
|---|---|---|
| Conteúdo | despesas e receitas, em dois arquivos | tudo: categorias, orçamentos, recorrências, lembretes, locais e horários |
| Formato | RFC 4180, ponto decimal, datas `yyyy-MM-dd`, colunas lidas pelo nome | ids preservados, valores como texto (exatos) |
| Importar | só num banco sem lançamentos nem recorrências | idem |

- A importação valida tudo antes de gravar: ou entra tudo, ou nada. O erro aponta o arquivo e a linha.
- Uma categoria que já existe com o mesmo nome é reaproveitada.

### Outras regras
- **Excluir por swipe** pode ser desfeito por 5 s (20 s com o VoiceOver). A exclusão pelo formulário pede confirmação.
- **Busca:** ignora maiúsculas e acentos, com uma pausa de 300 ms na digitação. Despesas têm filtros por status, forma de pagamento e categoria.
- **Local da despesa:** opcional. Vem do GPS, que só aceita posição com erro de até 100 m dentro de 15 s, ou é escolhido no mapa.
- **Mapa das despesas** (Ajustes): mostra todas as despesas com local, de qualquer mês, com o ícone da categoria. Tocar num pin mostra a descrição e o valor.
- **Siri, "Adicionar despesa":** arredonda o valor para centavos, usa hoje como data padrão e grava o lembrete padrão, que só avisa enquanto a despesa estiver a pagar.
- **Banco danificado:** o app mostra uma tela de erro, com as opções de tentar de novo (para falhas passageiras), exportar os arquivos do banco (para investigar) e apagar e recomeçar. Os dados voltam importando o último backup em Ajustes › Dados, depois de recomeçar.


## Enviar despesas para o Finanças

Na tela da viagem, seção Gastos: **Enviar para o Finanças**. O app gera um arquivo `.tmdespesas`
(formato no pacote `ContratoViagemFinancas`) e abre a folha de compartilhamento. Dali dá para
abrir o arquivo direto no finance-app, salvar em Arquivos ou mandar por AirDrop.

- Cada despesa tem um `id` estável, criado junto com ela. O backup preserva esse id, então
  restaurar um backup não gera duplicatas no finance-app.
- O valor da despesa aceita no máximo 2 casas decimais, como no finance-app.
- O arquivo é gerado na pasta temporária e apagado depois de uma hora (`ArquivosTemporarios`).
- O tipo de arquivo é declarado como exportado no Info.plist (Exported Type Identifiers).

## Limitações

- **Os dados ficam só no aparelho:** apagar o app apaga o banco. O backup em JSON, guardado fora do aparelho, é a forma de recuperar.
- **Sem App Store:** o app é instalado pelo Xcode. Com conta gratuita, a assinatura vence em 7 dias.
- **Schema sem migrações:** até a versão final, os dados são de teste. Mudar o schema exige apagar o app.
- **Conta fixa só avisa depois que o app abre no mês.** Sem abrir, o vencimento passa sem aviso.
- **Virada do dia com o app aberto:** "Hoje", "Ontem", o sino e o mês só se atualizam ao sair e voltar para o app.
- **Importações:** não mesclam dados e gravam no main thread, o que pode pesar com volumes muito grandes.
- **O CSV não leva** lembretes, recorrências, orçamentos nem horários. Para isso existe o backup.
- **O Resumo** carrega 6 meses de lançamentos para o gráfico de evolução.
