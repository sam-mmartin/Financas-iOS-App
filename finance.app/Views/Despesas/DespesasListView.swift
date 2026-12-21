//
//  DespesasListView.swift
//  finance.app
//
//  Created by Samuel on 30/10/26.
//
import SwiftUI
import SwiftData

struct DespesasListView: View {
    let filtro: FiltroDespesas
    
    @Environment(\.modelContext) private var context
    @Query private var despesas: [Despesa]
    
    @State private var despesaEmEdicao: Despesa?
    @State private var aviso: AvisoDesfazer?
    
    init(mes: Mes, filtro: FiltroDespesas) {
        self.filtro = filtro
        _despesas = Query(Despesa.descritor(filtro.predicado(mes: mes),
                                            ordem: Despesa.maisRecentesPrimeiro))
    }
    
    var body: some View {
        List {
            ForEach(SecoesPorDia.agrupar(despesas) { $0.data }) { secao in
                Section {
                    ForEach(secao.itens) { despesa in
                        linha(despesa)
                    }
                } header: {
                    CabecalhoDoDia(dia: secao.dia,
                                   total: secao.itens.reduce(Decimal.zero) { $0 + $1.valor })
                }
            }
        }
        .overlay {
            if despesas.isEmpty {
                if let termo = Busca.termo(filtro.texto) {
                    ContentUnavailableView.search(text: termo)
                } else if filtro.temFiltros {
                    ContentUnavailableView("Nenhuma despesa com esses filtros",
                                           systemImage: "line.3.horizontal.decrease.circle",
                                           description: Text("Mude ou limpe os filtros."))
                } else {
                    ContentUnavailableView(
                        "Nenhuma despesa",
                        systemImage: "tray",
                        description: Text("\(Palavra.toque) em + para registrar.")
                    )
                }
            }
        }
        .sheet(item: $despesaEmEdicao) { despesa in
            DespesaFormView(despesa: despesa, aoExcluir: excluir)
        }
        .avisoDesfazer($aviso)
        .onChange(of: aviso) { _, novo in
            if novo == nil {
                context.salvarAgora()
            }
        }
    }
    
    private func linha(_ despesa: Despesa) -> some View {
        Button {
            despesaEmEdicao = despesa
        } label: {
            DespesaRowView(despesa: despesa)
        }
        .foregroundStyle(.primary)
        .linhaClicavel()
        .menuDaLinha {
            Button("Editar...", systemImage: "pencil") {
                despesaEmEdicao = despesa
            }
            
            Button(despesa.paga ? "Marcar como a pagar" : "Marcar como paga",
                   systemImage: despesa.paga ? "arrow.uturn.backward" : "checkmark") {
                alternarPagamento(despesa)
            }
            
            Divider()
            
            Button("Excluir", systemImage: "trash", role: .destructive) {
                excluir(despesa)
            }
        }
        .swipeActions(edge: .leading) {
            Button {
                alternarPagamento(despesa)
            } label: {
                Label(despesa.paga ? "A pagar" : "Paga",
                      systemImage: despesa.paga ? "arrow.uturn.backward" : "checkmark")
            }
            .tint(despesa.paga ? .orange : .green)
        }
        .swipeActions(edge: .trailing) {
            Button("Excluir",
                   systemImage: "trash",
                   role: .destructive) {
                excluir(despesa)
            }
        }
    }
    
    private func alternarPagamento(_ despesa: Despesa) {
        withAnimation {
            despesa.alternarPagamento()
        }
        
        context.salvarAgora()
    }
    
    private func excluir(_ despesa: Despesa) {
        let contexto = context
        let exclusao = contexto.excluirDesfazivel(despesa, descricao: "Excluir despesa")
        
        aviso = AvisoDesfazer(mensagem: "Despesa excluída") {
            contexto.desfazer(exclusao)
        }
    }
}
