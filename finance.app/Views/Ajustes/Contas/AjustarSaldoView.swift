//
//  AjustarSaldoView.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import SwiftUI
import SwiftData
import OSLog

/// Acerta o saldo de hoje com o real: o extrato do banco ou o dinheiro na carteira.
struct AjustarSaldoView: View {
    let conta: Conta
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    /// O saldo registrado até agora.
    @State private var registrado: Decimal?
    /// O valor digitado, sem sinal: o teclado numérico não tem o menos.
    @State private var real: Decimal?
    @State private var negativo = false
    @State private var erro: String?
    
    private var realComSinal: Decimal? {
        AjusteDeSaldo.comSinal(real, negativo: negativo)
    }
    
    private var lancamento: AjusteDeSaldo.Lancamento? {
        guard let registrado, let realComSinal, !Validacao.casasDemais(realComSinal) else {
            return nil
        }
        
        return AjusteDeSaldo.lancamento(registrado: registrado, real: realComSinal)
    }
    
    private var podeAjustar: Bool {
        guard let lancamento else {
            return false
        }
        
        return lancamento != .nenhum
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Saldo no app") {
                        if let registrado {
                            Text(registrado, format: .reais)
                                .monospacedDigit()
                        } else {
                            ProgressView()
                        }
                    }
                    
                    TextField("Saldo real", value: $real, format: .reais)
                        .keyboardType(.decimalPad)
                    
                    Toggle("Saldo negativo", isOn: $negativo)
                } header: {
                    Text(conta.nome)
                } footer: {
                    rodape
                }
            }
            .navigationTitle("Ajustar saldo")
            .impedeSincronizar()
            .estiloDeFormulario()
            .tamanhoDaFolha(largura: 460, altura: 340)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajustar", action: ajustar)
                        .disabled(!podeAjustar)
                }
            }
            .alert("Não foi possível ajustar",
                   isPresented: Binding(get: { erro != nil },
                                        set: { if !$0 { erro = nil } })) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(erro ?? "")
            }
            .task {
                carregar()
            }
        }
    }
    
    @ViewBuilder
    private var rodape: some View {
        if Validacao.casasDemais(real) {
            AvisoCasasDecimais()
        } else if let lancamento {
            Text(AjusteDeSaldo.resumo(lancamento))
        } else {
            Text("Informe o saldo do extrato do banco ou o dinheiro que está na carteira; no cheque especial, ligue “Saldo negativo”. A diferença vira uma receita ou despesa “\(AjusteDeSaldo.descricao)”.")
        }
    }
    
    private func carregar() {
        do {
            let saldo = try SaldoMensalDaConta.saldoAgora(conta, em: context)
            registrado = saldo
            negativo = saldo < 0          // o mais provável é o real ter o mesmo sinal
        } catch {
            Logger.dados.error("Saldo da conta não foi lido para o ajuste: \(error, privacy: .public)")
            erro = error.localizedDescription
        }
    }
    
    private func ajustar() {
        guard let realComSinal else {
            return
        }
        
        do {
            try AjusteDeSaldo.ajustar(conta, para: realComSinal, em: context)
            context.salvarAgora()
            dismiss()
        } catch {
            erro = error.localizedDescription
        }
    }
}
