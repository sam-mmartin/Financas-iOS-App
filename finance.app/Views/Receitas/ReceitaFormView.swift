//
//  ReceitaFormView.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import SwiftUI
import SwiftData

struct ReceitaFormView: View {
    private let receita: Receita?
    private let aoExcluir: ((Receita) -> Void)?
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Conta.nome) private var contas: [Conta]
    
    @State private var rascunho: RascunhoReceita
    
    init(receita: Receita? = nil, aoExcluir: ((Receita) -> Void)? = nil, dataInicial: Date = .now) {
        self.receita = receita
        self.aoExcluir = aoExcluir
        _rascunho = State(initialValue: RascunhoReceita(receita: receita,
                                                        dataInicial: dataInicial))
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Descrição", text: $rascunho.descricao)
                    TextField("Valor", value: $rascunho.valor, format: .reais)
                        .keyboardType(.decimalPad)
                    DatePicker("Data", selection: $rascunho.data, displayedComponents: .date)
                        .onChange(of: rascunho.data) {
                            rascunho.acompanharData()
                        }
                } footer: {
                    if rascunho.valorComCasasDemais {
                        AvisoCasasDecimais()
                    }
                }
                
                Section {
                    Picker("Origem", selection: $rascunho.origem) {
                        ForEach(OrigemReceita.allCases) { origem in
                            Label(origem).tag(origem)
                        }
                    }
                }
                
                Section("Recebimento") {
                    PickerConta(conta: $rascunho.conta, contas: contas)
                    
                    Toggle("Já foi recebida",
                           isOn: Binding(get: { rascunho.recebida },
                                         set: { rascunho.definirRecebida($0) }))
                    
                    if rascunho.recebida {
                        DatePicker("Recebida em",
                                   selection: $rascunho.dataRecebimento,
                                   displayedComponents: .date)
                    }
                }
                
                if receita != nil {
                    Section {
                        BotaoConfirmado("Excluir receita",
                                        pergunta: "Excluir esta receita?",
                                        acao: excluir)
                    }
                }
            }
            .formularioEdicao(receita == nil ? "Nova receita" : "Editar receita",
                              podeSalvar: rascunho.podeSalvar,
                              salvar: salvar,
                              altura: 460)
        }
    }
    
    private func salvar() {
        guard rascunho.salvar(editando: receita, em: context) != nil else {
            return
        }
        
        context.salvarAgora()
        
        dismiss()
    }
    
    private func excluir() {
        if let receita {
            if let aoExcluir {
                aoExcluir(receita)
            } else {
                context.delete(receita)
                context.salvarAgora()                
            }
        }
        
        dismiss()
    }
}
