//
//  ResumoView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI
import SwiftData
import OSLog

struct ResumoView: View {
    private static let quantidadeDeMeses = 6
    
    private let mes: Mes
    
    @Query private var despesasDoPeriodo: [Despesa]
    @Query private var receitasDoPeriodo: [Receita]
    @Query(sort: \Categoria.nome) private var categorias: [Categoria]
    @Query(sort: \Conta.nome) private var contas: [Conta]
    @Environment(\.modelContext) private var context
    
    /// O saldo das contas no mês, guardado: ele lê o histórico inteiro, então não
    /// é recalculado a cada desenho (`RecalculoSobDemanda` diz quando).
    @State private var resumoContas: ResumoDasContas?
    @State private var recalculo = RecalculoSobDemanda()
    
    init(mes: Mes) {
        self.mes = mes
        
        let inicio = EvolucaoMensal.meses(terminandoEm: mes,
                                          quantidade: Self.quantidadeDeMeses)[0].inicio
        
        // Uma consulta por tipo para os 6 meses; o mês da tela é tirado delas em memória.
        // Despesas pelo descritor: a categoria pré-carregada serve ao orçamento.
        _despesasDoPeriodo = Query(Despesa.descritor(Despesa.noPeriodo(de: inicio, ate: mes.fim)))
        _receitasDoPeriodo = Query(filter: Receita.noPeriodo(de: inicio, ate: mes.fim))
    }
    
    var body: some View {
        let despesas = despesasDoPeriodo.filter {
            mes.contem($0.data)
        }
        let receitas = receitasDoPeriodo.filter {
            mes.contem($0.data)
        }
        let resumo = ResumoDoPeriodo(
            mes: mes,
            quantidade: Self.quantidadeDeMeses,
            receitas: receitasDoPeriodo.map {
                ResumoDoPeriodo.Lancamento($0)
            },
            despesas: despesasDoPeriodo.map {
                ResumoDoPeriodo.Lancamento($0)
            })
        let saldo = SaldoDoResumo(semConta: .semConta(receitas: receitas, despesas: despesas),
                                  contas: resumoContas)
        
        Group {
            if resumo.periodoVazio && contas.isEmpty {
                ContentUnavailableView("Nada para resumir",
                                       systemImage: "chart.pie",
                                       description: Text("Cadastre despesas ou receitas para ver o resumo. Para trazer dados de um backup, vá na tela Dados."))
            } else {
                lista(resumo,
                      saldo: saldo,
                      contas: resumoContas,
                      despesas: despesas,
                      receitas: receitas)
            }
        }
        .navigationTitle("Resumo")
        .onAppear {
            if recalculo.apareceu() {
                atualizarContas()
            }
        }
        .onDisappear {
            recalculo.sumiu()
        }
        .onChange(of: mes) {
            atualizarContas()
        }
        .aoGravarOBanco {
            if recalculo.mudou() {
                atualizarContas()
            }
        }
    }
    
    private func atualizarContas() {
        guard !contas.isEmpty else {
            resumoContas = nil
            return
        }
        
        do {
            resumoContas = try ResumoDasContas.ler(mes: mes, em: context)
        } catch {
            Logger.dados.error("Saldos das contas não foram lidos no Resumo: \(error, privacy: .public)")
        }
    }
    
    @ViewBuilder
    private func lista(_ resumo: ResumoDoPeriodo, saldo: SaldoDoResumo, contas resumoContas: ResumoDasContas?, despesas: [Despesa], receitas: [Receita]) -> some View {
        let apuracao = resumo.apuracao
        let pontos = resumo.pontos
        let porForma = Distribuicao(despesas: despesas)
        let porOrigem = Distribuicao(receitas: receitas)
        let porCategoria = GastosPorCategoria(categorias: categorias,
                                              despesas: despesas)
        let temContas = resumoContas?.temContas == true
        
        ListaAgrupada {
            if !resumo.mesVazio || temContas {
                Section {
                    linhaSaldo("Saldo previsto", saldo.previsto)
                    linhaSaldo("Saldo realizado", saldo.realizado)
                } header: {
                    Text("Saldo")
                } footer: {
                    if temContas {
                        Text("Soma o saldo das contas, com o que sobrou do mês anterior, e os lançamentos sem conta do mês. O realizado considera só o que já foi recebido e pago.")
                    } else {
                        Text("O saldo realizado considera só o que já foi recebido e pago.")
                    }
                }
            }
            
            if resumo.mesVazio {
                Section {
                    Text("Nenhum lançamento neste mês.")
                        .foregroundStyle(.secondary)
                }
            }
            
            if let resumoContas, !resumoContas.linhas.isEmpty {
                secaoContas(resumoContas)
            }
            
            Section {
                GraficoEvolucaoView(pontos: pontos)
                    .padding(.vertical, 8)
                
                DisclosureGroup("Valores por mês") {
                    ForEach(pontos.reversed()) { ponto in
                        LabeledContent {
                            Text(ponto.saldo, format: .reais)
                                .monospacedDigit()
                                .foregroundStyle(ponto.saldo < 0 ? .red : .secondary)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ponto.mes, format: .dateTime.month(.wide).year())
                                Text("Receitas \(ponto.receitas.formatted(.reais)) • Despesas \(ponto.despesas.formatted(.reais))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            } header: {
                Text("Últimos 6 meses")
            } footer: {
                Text("Em reais, pelos totais previstos. \(Palavra.toque) no gráfico para ver os valores de um mês.")
            }
            
            if !resumo.mesVazio {
                Section("Receitas") {
                    LabeledContent("Total",
                                   value: apuracao.totalReceitas,
                                   format: .reais)
                    LabeledContent("Recebido",
                                   value: apuracao.totalRecebido,
                                   format: .reais)
                    LabeledContent("A receber",
                                   value: apuracao.totalAReceber,
                                   format: .reais)
                }
                
                Section("Despesas") {
                    LabeledContent("Total",
                                   value: apuracao.totalDespesas,
                                   format: .reais)
                    LabeledContent("Pago",
                                   value: apuracao.totalPago,
                                   format: .reais)
                    LabeledContent("A pagar",
                                   value: apuracao.totalAPagar,
                                   format: .reais)
                }
                
                if let comparacao = resumo.comparacao,
                   let mesAnterior = resumo.mesAnterior {
                    Section {
                        LinhaVariacaoView(titulo: "Receitas",
                                          variacao: comparacao.receitas,
                                          subirEhBom: true)
                        LinhaVariacaoView(titulo: "Despesas",
                                          variacao: comparacao.despesas,
                                          subirEhBom: false)
                        LinhaVariacaoView(titulo: "Resultado do mês",
                                          variacao: comparacao.saldoPrevisto,
                                          subirEhBom: true)
                    } header: {
                        Text("Comparado a \(mesAnterior.inicio.formatted(.dateTime.month(.wide)))")
                    } footer: {
                        Text("Totais previstos dos dois meses, contando o que ainda vai ser pago ou recebido.")
                    }
                }
            }
            
            if !categorias.isEmpty && !porCategoria.linhas.isEmpty {
                Section {
                    ForEach(porCategoria.linhas) { linha in
                        LinhaOrcamentoView(linha: linha)
                    }
                } header: {
                    Text("Despesas por categoria")
                } footer: {
                    if porCategoria.totalOrcado > 0 {
                        Text("Orçamento total: \(porCategoria.totalOrcado.formatted(.reais))")
                    }
                }
            }
            
            if !porForma.itens.isEmpty {
                Section("Despesas por forma de pagamento") {
                    ForEach(porForma.itens) {
                        LinhaDistribuicaoView(item: $0)
                    }
                }
            }
            
            if !porOrigem.itens.isEmpty {
                Section("Receitas por origem") {
                    ForEach(porOrigem.itens) {
                        LinhaDistribuicaoView(item: $0)
                    }
                }
            }
        }
    }
    
    private func secaoContas(_ resumoContas: ResumoDasContas) -> some View {
        Section {
            ForEach(resumoContas.linhas) { linha in
                LabeledContent {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(linha.saldo.atual, format: .reais)
                            .monospacedDigit()
                            .foregroundStyle(linha.saldo.atual < 0 ? .red : .primary)
                        Text("Abertura \(linha.saldo.abertura.formatted(.reais)) • Previsto \(linha.saldo.previsto.formatted(.reais))")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                } label: {
                    Label(linha.nome, systemImage: linha.tipo.icone)
                }
                .accessibilityElement(children: .combine)
            }
            
            LabeledContent("Disponível nas contas") {
                Text(resumoContas.disponivel, format: .reais)
                    .monospacedDigit()
                    .foregroundStyle(resumoContas.disponivel < 0 ? .red : .primary)
                    .bold()
            }
        } header: {
            Text("Contas")
        } footer: {
            Text("Saldo no fim de \(mes.inicio.formatted(.dateTime.month(.wide))), com o que sobrou do mês anterior. O previsto soma o que está a receber e a pagar.")
        }
    }
    
    private func linhaSaldo(_ titulo: LocalizedStringKey, _ valor: Decimal) -> some View {
        LabeledContent(titulo) {
            Text(valor, format: .reais)
                .foregroundStyle(valor < 0 ? .red : .secondary)
        }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        ResumoView(mes: Mes())
    }
}
