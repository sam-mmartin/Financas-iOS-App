//
//  ContasView.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import SwiftUI
import SwiftData
import OSLog

struct ContasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Conta.nome) private var contas: [Conta]
    
    @State private var criandoNova = false
    @State private var emEdicao: Conta?
    @State private var saldos: [UUID: SaldoMensalDaConta] = [:]
    @State private var ajustando: Conta?
    @State private var recalculo = RecalculoSobDemanda()
    
    var body: some View {
        ListaAgrupada {
            Section {
                ForEach(contas) { conta in
                    Button {
                        emEdicao = conta
                    } label: {
                        ContaRowView(conta: conta, saldo: saldos[conta.id])
                    }
                    .foregroundStyle(.primary)
                    .linhaClicavel()
                    .menuDaLinha {
                        Button("Editar...", systemImage: "pencil") {
                            emEdicao = conta
                        }
                        
                        Button("Ajustar saldo...", systemImage: "slider.horizontal.3") {
                            ajustando = conta
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button("Ajustar saldo", systemImage: "slider.horizontal.3") {
                            ajustando = conta
                        }
                        .tint(.blue)
                    }
                }
            } footer: {
                if !contas.isEmpty {
                    Text("Valores de \(Mes().inicio.formatted(.dateTime.month(.wide).year())). O saldo conta o que já entrou e saiu, com o que sobrou do mês anterior; o previsto soma também o que está a receber e a pagar.")
                }
            }
        }
        .overlay {
            if contas.isEmpty {
                ContentUnavailableView {
                    Label("Nenhuma conta", systemImage: "building.columns")
                } description: {
                    Text("Cadastre suas contas e cartões para acompanhar o saldo de cada um.")
                } actions: {
                    Button("Nova conta") {
                        criandoNova = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Contas")
        .toolbar {
            Button("Nova conta", systemImage: "plus") {
                criandoNova = true
            }
        }
        .sheet(isPresented: $criandoNova) {
            ContaFormView()
        }
        .sheet(item: $emEdicao) {
            ContaFormView(conta: $0)
        }
        .sheet(item: $ajustando) {
            AjustarSaldoView(conta: $0)
        }
        .onAppear {
            if recalculo.apareceu() {
                atualizarSaldos()
            }
        }
        .onDisappear {
            recalculo.sumiu()
        }
        .aoGravarOBanco {
            if recalculo.mudou() {
                atualizarSaldos()
            }
        }
    }
    
    /// Lê os saldos de todas as contas de uma vez: ao abrir e a cada gravação do
    /// banco, não a cada desenho.
    private func atualizarSaldos() {
        do {
            let resumo = try ResumoDasContas.ler(mes: Mes(), em: context)
            saldos = Dictionary(resumo.linhas.map { ($0.id, $0.saldo) },
                                uniquingKeysWith: { primeiro, _ in primeiro })
        } catch {
            Logger.dados.error("Saldos das contas não foram lidos: \(error, privacy: .public)")
        }
    }
}

#Preview {
    let container = try! Banco.emMemoria()
    let contexto = container.mainContext
    let banco = Conta(nome: "Nubank", tipo: .corrente, saldoInicial: 1500)
    let reserva = Conta(nome: "Nubank", tipo: .poupanca, saldoInicial: 3000)
    contexto.insert(banco)
    contexto.insert(reserva)
    Despesa.registrar(descricao: "Mercado", valor: 230, data: .now, forma: .debito,
                      dataPagamento: .now, conta: banco, em: contexto)
    try? contexto.save()
    
    return NavigationStack {
        ContasView()
    }
    .modelContainer(container)
}
