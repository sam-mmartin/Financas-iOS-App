//
//  CategoriaFormView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI
import SwiftData
import OSLog

struct CategoriaFormView: View {
    private let categoria: Categoria?
    
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Categoria.nome) private var existentes: [Categoria]
    
    @State private var rascunho: RascunhoCategoria
    @State private var avisoExclusao = UsosCategoria(despesas: 0, recorrencias: 0).aviso
    @State private var escolhendoIcone = false
    
    init(categoria: Categoria? = nil) {
        self.categoria = categoria
        _rascunho = State(initialValue: RascunhoCategoria(categoria: categoria))
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nome", text: $rascunho.nome)
                    TextField("Orçamento mensal (opcional)",
                              value: $rascunho.orcamento,
                              format: .reais)
                    .keyboardType(.decimalPad)
                } footer: {
                    if rascunho.nomeRepetido(em: existentes) {
                        Text("Já existe uma categoria com esse nome.")
                    } else if rascunho.orcamentoComCasasDemais {
                        AvisoCasasDecimais()
                    } else if rascunho.orcamentoInvalido {
                        Text("O orçamento precisa ser maior que zero. Para ficar sem orçamento, deixe o campo vazio.")
                    }
                }
                
                Section {
                    Button {
                        escolhendoIcone = true
                    } label: {
                        LabeledContent("Ícone") {
                            Image(simbolo: rascunho.icone)
                                .font(.title3)
                                .foregroundStyle(.tint)
                        }
                    }
                    .foregroundStyle(.primary)
                    .linhaClicavel()
                }
                
                if categoria != nil {
                    Section {
                        BotaoConfirmado("Excluir categoria",
                                        pergunta: "Excluir esta categoria?",
                                        mensagem: avisoExclusao,
                                        aoPedir: contarUsos,
                                        acao: excluir)
                    }
                }
            }
            .formularioEdicao(categoria == nil ? "Nova categoria" : "Editar categoria",
                              podeSalvar: rascunho.podeSalvar(existentes: existentes),
                              salvar: salvar,
                              altura: 240)
            .sheet(isPresented: $escolhendoIcone) {
                SeletorIconeView(selecionado: $rascunho.icone)
            }
        }
    }
    
    // MARK: - Ações
    
    private func salvar() {
        guard rascunho.salvar(editando: categoria, existentes: existentes, em: context) != nil else {
            return
        }
        
        context.salvarAgora()
        
        dismiss()
    }
    
    private func excluir() {
        if let categoria {
            context.delete(categoria)
            context.salvarAgora()
        }
        
        dismiss()
    }
    
    /// Antes da confirmação: o aviso diz o que fica sem categoria. Se a contagem
    /// falhar, o aviso diz isso, em vez de afirmar que nada usa a categoria.
    private func contarUsos() {
        guard let categoria else {
            return
        }
        
        do {
            avisoExclusao = try categoria.usos(em: context).aviso
        } catch {
            Logger.categorias.error("Contagem de usos da categoria falhou: \(error, privacy: .public)")
            avisoExclusao = UsosCategoria.avisoSemContagem
        }
    }
}
