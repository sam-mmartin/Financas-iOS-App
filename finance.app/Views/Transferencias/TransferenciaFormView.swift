//
//  TransferenciaFormView.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import SwiftUI
import SwiftData
import OSLog

struct TransferenciaFormView: View {
    private let transferencia: Transferencia?
    /// Quem abriu o formulário pode cuidar da exclusão (a lista mostra o "Desfazer").
    private let aoExcluir: ((Transferencia) -> Void)?
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\Conta.nome), SortDescriptor(\Conta.tipoRaw)]) private var contas: [Conta]
    
    @State private var rascunho: RascunhoTransferencia
    
    init(transferencia: Transferencia? = nil, dataInicial: Date = .now, aoExcluir: ((Transferencia) -> Void)? = nil) {
        self.transferencia = transferencia
        self.aoExcluir = aoExcluir
        _rascunho = State(initialValue: transferencia.map { RascunhoTransferencia(editando: $0, contas: []) }
                          ?? RascunhoTransferencia(agora: dataInicial))
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Valor", value: $rascunho.valor, format: .reais)
                        .keyboardType(.decimalPad)
                    DatePicker("Data", selection: $rascunho.data, in: ...Date.now, displayedComponents: .date)
                } footer: {
                    if Validacao.casasDemais(rascunho.valor) {
                        AvisoCasasDecimais()
                    }
                }
                
                Section {
                    seletor("De", conta: $rascunho.origem)
                    seletor("Para", conta: $rascunho.destino)
                    
                    Button("Inverter", systemImage: "arrow.up.arrow.down") {
                        rascunho.inverter()
                    }
                    .disabled(rascunho.origem == nil && rascunho.destino == nil)
                } header: {
                    Text("Contas")
                } footer: {
                    if rascunho.origem != nil, rascunho.destino != nil, let problema = rascunho.problema() {
                        Text(problema)
                    }
                }
                
                Section {
                    TextField("Observação (opcional)", text: $rascunho.observacao)
                }
                
                if transferencia != nil {
                    Section {
                        BotaoConfirmado("Excluir transferência",
                                        pergunta: "Excluir esta transferência?",
                                        mensagem: "O saldo das duas contas volta a ser o de antes dela.",
                                        acao: excluir)
                    }
                }
            }
            .formularioEdicao(transferencia == nil ? "Nova transferência" : "Editar transferência",
                              podeSalvar: rascunho.podeSalvar(),
                              salvar: salvar,
                              altura: 440)
            .onAppear {
                rascunho.acharContas(contas)
            }
        }
    }
    
    private func seletor(_ titulo: String, conta: Binding<Conta?>) -> some View {
        Picker(titulo, selection: conta) {
            Text("Escolha").tag(Conta?.none)
            
            ForEach(contas) { opcao in
                Label(PickerConta.rotulo(opcao, em: contas), systemImage: opcao.tipo.icone)
                    .tag(Optional(opcao))
            }
        }
    }
    
    // MARK: - Ações
    
    private func salvar() {
        do {
            try rascunho.salvar(em: context)
            context.salvarAgora()
            dismiss()
        } catch {
            Logger.dados.error("Transferência não foi salva: \(error, privacy: .public)")
        }
    }
    
    private func excluir() {
        if let transferencia {
            if let aoExcluir {
                aoExcluir(transferencia)
            } else {
                context.delete(transferencia)
                context.salvarAgora()
            }
        }
        
        dismiss()
    }
}
