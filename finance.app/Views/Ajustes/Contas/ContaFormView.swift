//
//  ContaFormView.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import SwiftUI
import SwiftData
import OSLog

struct ContaFormView: View {
    private let conta: Conta?
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Conta.nome) private var existentes: [Conta]
    
    @State private var rascunho: RascunhoConta
    @State private var avisoExclusao = UsosConta(despesas: 0, receitas: 0, recorrencias: 0).aviso
    @State private var ajustando = false
    
    init(conta: Conta? = nil) {
        self.conta = conta
        _rascunho = State(initialValue: RascunhoConta(conta: conta))
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nome (ex.: Nubank, Carteira)", text: $rascunho.nome)
                    
                    Picker("Tipo", selection: $rascunho.tipo) {
                        ForEach(TipoConta.allCases) { tipo in
                            Label(tipo).tag(tipo)
                        }
                    }
                } footer: {
                    if rascunho.nomeRepetido(em: existentes) {
                        Text("Já existe uma conta desse tipo com esse nome.")
                    }
                }
                
                Section {
                    TextField("Saldo inicial", value: $rascunho.saldoDigitado, format: .reais)
                        .keyboardType(.decimalPad)
                    
                    Toggle("Saldo negativo", isOn: $rascunho.saldoNegativo)
                } header: {
                    Text("Saldo inicial")
                } footer: {
                    rodapeDoSaldo
                }
                
                if conta != nil {
                    Section {
                        Button("Ajustar saldo", systemImage: "slider.horizontal.3") {
                            ajustando = true
                        }
                        .disabled(rascunho.mudouSaldoInicial)
                    } footer: {
                        if rascunho.mudouSaldoInicial {
                            Text("Salve a mudança do saldo inicial antes de ajustar o saldo.")
                        } else {
                            Text("Acerta o saldo de hoje com o do banco. A diferença vira uma receita ou despesa “\(AjusteDeSaldo.descricao)”.")
                        }
                    }
                }
                
                if conta != nil {
                    Section {
                        BotaoConfirmado("Excluir conta",
                                        pergunta: "Excluir esta conta?",
                                        mensagem: avisoExclusao,
                                        aoPedir: contarUsos,
                                        acao: excluir)
                    }
                }
            }
            .formularioEdicao(conta == nil ? "Nova conta" : "Editar conta",
                              podeSalvar: rascunho.podeSalvar(existentes: existentes),
                              salvar: salvar,
                              altura: 420)
            .sheet(isPresented: $ajustando) {
                if let conta {
                    AjustarSaldoView(conta: conta)
                }
            }
        }
    }
    
    @ViewBuilder
    private var rodapeDoSaldo: some View {
        if rascunho.saldoComCasasDemais {
            AvisoCasasDecimais()
        } else if rascunho.mudouSaldoInicial {
            Text("Mudar o saldo inicial muda o saldo de todos os meses. Para acertar só o saldo de hoje com o do banco, use Ajustar saldo.")
        } else {
            Text("O saldo antes dos lançamentos registrados no app. Vazio vale zero; no cheque especial, ligue “Saldo negativo”.")
        }
    }
    
    // MARK: - Ações
    
    private func salvar() {
        guard rascunho.salvar(editando: conta, existentes: existentes, em: context) != nil else {
            return
        }
        
        context.salvarAgora()
        dismiss()
    }
    
    private func excluir() {
        if let conta {
            do {
                try conta.excluir(em: context)
                context.salvarAgora()
            } catch {
                Logger.dados.error("Exclusão da conta falhou: \(error, privacy: .public)")
            }
        }
        
        dismiss()
    }
    
    /// Antes da confirmação: o aviso diz o que fica sem conta e quantas
    /// transferências saem junto. Se a contagem falhar, o aviso diz isso.
    private func contarUsos() {
        guard let conta else {
            return
        }
        
        do {
            let transferencias = try conta.transferencias(em: context).count
            avisoExclusao = try conta.usos(em: context).aviso(comTransferencias: transferencias)
        } catch {
            Logger.dados.error("Contagem de usos da conta falhou: \(error, privacy: .public)")
            avisoExclusao = UsosConta.avisoSemContagem
        }
    }
}
