//
//  ReceitasListView.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import SwiftUI
import SwiftData

struct ReceitasListView: View {
    let busca: String
    
    @Environment(\.modelContext) private var context
    @Query private var receitas: [Receita]
    
    @State private var receitaEmEdicao: Receita?
    @State private var aviso: AvisoDesfazer?
    
    init(mes: Mes, busca: String) {
        self.busca = busca
        _receitas = Query(filter: Receita.doMes(mes, busca: busca),
                          sort: Receita.maisRecentesPrimeiro)
    }
    
    var body: some View {
        List {
            ForEach(SecoesPorDia.agrupar(receitas) { $0.data }) { secao in
                Section {
                    ForEach(secao.itens) { receita in
                        linha(receita)
                    }
                } header: {
                    CabecalhoDoDia(dia: secao.dia,
                                   total: secao.itens.reduce(Decimal.zero) { $0 + $1.valor })
                }
            }
        }
        .overlay {
            if receitas.isEmpty {
                if let termo = Busca.termo(busca) {
                    ContentUnavailableView.search(text: termo)
                } else {
                    ContentUnavailableView("Nenhuma receita",
                                           systemImage: "tray",
                                           description: Text("\(Palavra.toque) em + para registrar."))
                }
            }
        }
        .sheet(item: $receitaEmEdicao) {
            ReceitaFormView(receita: $0, aoExcluir: excluir)
        }
        .avisoDesfazer($aviso)
        .onChange(of: aviso) { _, novo in
            if novo == nil {
                context.salvarAgora()      // fim da janela do desfazer: grava a exclusão (ou o que voltou)
            }
        }
    }
    
    private func linha(_ receita: Receita) -> some View {
        Button {
            receitaEmEdicao = receita
        } label: {
            ReceitaRowView(receita: receita)
        }
        .foregroundStyle(.primary)
        .linhaClicavel()
        .menuDaLinha {
            Button("Editar...", systemImage: "pencil") {
                receitaEmEdicao = receita
            }
            
            Button(receita.recebida ? "Marcar como a receber" : "Marcar como recebida",
                   systemImage: receita.recebida ? "arrow.uturn.backward" : "checkmark") {
                alternarRecebimento(receita)
            }
            
            Divider()
            
            Button("Excluir", systemImage: "trash", role: .destructive) {
                excluir(receita)
            }
        }
        .swipeActions(edge: .leading) {
            Button {
                alternarRecebimento(receita)
            } label: {
                Label(receita.recebida ? "A receber" : "Recebida",
                      systemImage: receita.recebida ? "arrow.uturn.backward" : "checkmark")
            }
            .tint(receita.recebida ? .orange : .green)
        }
        .swipeActions(edge: .trailing) {
            Button("Excluir", systemImage: "trash", role: .destructive) {
                excluir(receita)
            }
        }
    }
    
    private func alternarRecebimento(_ receita: Receita) {
        withAnimation {
            receita.alternarRecebimento()
        }
        
        context.salvarAgora()
    }
    
    private func excluir(_ receita: Receita) {
        let contexto = context
        let exclusao = contexto.excluirDesfazivel(receita, descricao: "Excluir receita")
        
        aviso = AvisoDesfazer(mensagem: "Receita excluída") {
            contexto.desfazer(exclusao)
        }
    }
}
