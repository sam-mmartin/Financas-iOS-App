//
//  RecorrenciaFormView.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import SwiftUI
import SwiftData
import OSLog

struct RecorrenciaFormView: View {
    private let recorrencia: Recorrencia?
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Conta.nome) private var contas: [Conta]
    
    @State private var rascunho: RascunhoRecorrencia
    @State private var falhaNaGeracao: String?
    
    init(recorrencia: Recorrencia? = nil) {
        self.recorrencia = recorrencia
        _rascunho = State(initialValue: RascunhoRecorrencia(recorrencia: recorrencia))
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Descrição", text: $rascunho.descricao)
                    TextField("Valor", value: $rascunho.valor, format: .reais)
                        .keyboardType(.decimalPad)
                    
                    PickerFormaPagamento(forma: $rascunho.forma)
                    PickerConta(conta: $rascunho.conta, contas: contas)
                    PickerCategoria(categoria: $rascunho.categoria)
                } footer: {
                    if rascunho.valorComCasasDemais {
                        AvisoCasasDecimais()
                    }
                }
                
                Section {
                    DatePicker("Primeiro lançamento",
                               selection: $rascunho.inicio,
                               in: rascunho.inicioMinimo...,
                               displayedComponents: .date)
                    .disabled(rascunho.encerrada)
                } footer: {
                    Text(rascunho.rodapeDoInicio())
                }
                
                if rascunho.temMesesAnteriores() {
                    Section {
                        Toggle("Meses anteriores já pagos", isOn: $rascunho.pagarMesesAnteriores)
                    } footer: {
                        if let rodape = rascunho.rodapeMesesAnteriores() {
                            Text(rodape)
                        }
                    }
                }
                
                Section {
                    if rascunho.encerrada {
                        Text("Encerrada: nenhum lançamento novo será criado.")
                            .foregroundStyle(.secondary)
                    } else {
                        Toggle("Tem prazo final", isOn: $rascunho.temPrazo)
                        
                        if rascunho.temPrazo {
                            Stepper(rascunho.rotuloDoTotal(), value: $rascunho.total, in: 1...360)
                            LabeledContent("Último lançamento",
                                           value: rascunho.ultimoLancamento().formatted(.dateTime.month(.wide).year()))
                        }
                    }
                } header: {
                    Text("Prazo")
                } footer: {
                    if rascunho.temPrazo && !rascunho.encerrada {
                        Text("Por exemplo, as parcelas de um empréstimo: depois da última, nada mais é lançado.")
                    }
                }
                
                if recorrencia != nil {
                    Section {
                        if !rascunho.encerrada {
                            BotaoConfirmado("Encerrar agora",
                                            pergunta: "Encerrar esta recorrência?",
                                            confirmar: "Encerrar",
                                            mensagem: "Nenhum lançamento novo será criado. Os já criados continuam nas despesas.",
                                            acao: encerrar)
                        }
                        
                        BotaoConfirmado("Excluir recorrência",
                                        pergunta: "Excluir esta recorrência?",
                                        mensagem: "Os lançamentos já criados continuam nas despesas.",
                                        acao: excluir)
                    } footer: {
                        Text("Os lançamentos já criados continuam nas despesas, tanto ao encerrar quanto ao excluir.")
                    }
                }
            }
            .formularioEdicao(recorrencia == nil ? "Nova recorrência" : "Editar recorrência",
                              podeSalvar: rascunho.podeSalvar,
                              salvar: salvar)
            .alert("Lançamentos não criados",
                   isPresented: Binding(get: { falhaNaGeracao != nil },
                                        set: { if !$0 { falhaNaGeracao = nil } }),
                   presenting: falhaNaGeracao) { _ in
                Button("OK") {
                    dismiss()
                }
            } message: { detalhe in
                Text("A recorrência foi salva, mas os lançamentos até este mês não foram criados. O app tenta de novo na próxima vez que for aberto.\n\n\(detalhe)")
            }
        }
    }
    
    // MARK: - Ações
    
    private func salvar() {
        let pagarAnteriores = rascunho.pagaMesesAnteriores()
        
        guard let salva = rascunho.salvar(editando: recorrencia, em: context) else {
            return
        }
        
        var falhou = false
        
        do {
            _ = try GeracaoRecorrente.gerarPendentes(em: context,
                                                     pagasAntesDoMesAtual: pagarAnteriores ? salva : nil)
        } catch {
            Logger.recorrencias.error("Geração ao salvar a recorrência falhou: \(error, privacy: .public)")
            falhaNaGeracao = error.localizedDescription
            falhou = true
        }
        
        // Os lançamentos nascem com o lembrete padrão. Se a primeira conta com aviso
        // vier de uma recorrência, é aqui que a permissão é pedida; sem isso, o
        // lembrete ficaria salvo e nunca avisaria.
        let contexto = context
        Task {
            await Sincronizador.compartilhado.agendarPedindoPermissao(contexto: contexto)
        }
        
        if !falhou {
            dismiss()
        }
    }
    
    private func encerrar() {
        recorrencia?.encerrar()
        context.salvarAgora()
        dismiss()
    }
    
    private func excluir() {
        if let recorrencia {
            context.delete(recorrencia)
            context.salvarAgora()
        }
        
        dismiss()
    }
}
